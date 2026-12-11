import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/group_message.dart';
import '../../models/study_group.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../providers/message_provider.dart';
import '../../services/message_service.dart';

class GroupChatScreen extends ConsumerStatefulWidget {
  final String groupId;

  const GroupChatScreen({super.key, required this.groupId});

  @override
  ConsumerState<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends ConsumerState<GroupChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  bool _isDeleting = false;
  String? _lastMessageId;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) {
        return;
      }

      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _sendMessage(StudyGroup group) {
    final text = _messageController.text.trim();

    final validationError = MessageService.validateMessage(text);

    if (validationError != null) {
      _showMessage(validationError);
      return;
    }

    _messageController.clear();

    // Do not block the composer while an offline write
    // waits for acknowledgement from the server.
    unawaited(_submitMessage(group, text));

    _scrollToBottom();
  }

  Future<void> _submitMessage(StudyGroup group, String text) async {
    try {
      await ref
          .read(messageServiceProvider)
          .sendMessage(group: group, text: text);
    } catch (error) {
      if (!mounted) return;

      _showMessage(MessageService.errorMessage(error));

      // Restore the failed message if the composer is empty.
      if (_messageController.text.isEmpty) {
        _messageController.text = text;
      }
    }
  }

  Future<void> _deleteMessage(GroupMessage message) async {
    if (_isDeleting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Message'),
          content: const Text(
            'This message will be removed for everyone '
            'in the study group.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    setState(() {
      _isDeleting = true;
    });

    try {
      await ref
          .read(messageServiceProvider)
          .deleteMessage(groupId: widget.groupId, messageId: message.id);

      _showMessage('Message deleted.');
    } catch (error) {
      _showMessage(MessageService.errorMessage(error));
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  String _formatTime(DateTime time) {
    return MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(time.toLocal()));
  }

  String _formatDate(DateTime time) {
    final date = time.toLocal();
    final now = DateTime.now();

    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return 'Today';
    }

    return MaterialLocalizations.of(context).formatMediumDate(date);
  }

  bool _sameDay(DateTime first, DateTime second) {
    final a = first.toLocal();
    final b = second.toLocal();

    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Widget _buildDateDivider(DateTime date) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              _formatDate(date),
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          ),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }

  Widget _buildMessage(GroupMessage message, StudyGroup group, String userId) {
    final isMine = message.isMine(userId);

    final canDelete = message.canDelete(
      userId: userId,
      ownerId: group.ownerId,
      isMember: group.isMember(userId),
    );

    final bubbleColor = message.isDeleted
        ? const Color(0xFFE2E8F0)
        : isMine
        ? const Color(0xFF2563EB)
        : Colors.white;

    final textColor = isMine && !message.isDeleted
        ? Colors.white
        : const Color(0xFF1E293B);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: isMine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          if (!isMine) ...[
            CircleAvatar(
              radius: 17,
              backgroundColor: const Color(0xFFEDE9FE),
              child: Text(
                message.senderName.isEmpty
                    ? '?'
                    : message.senderName.characters.first.toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFF7C3AED),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Column(
                crossAxisAlignment: isMine
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  if (!isMine)
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 4),
                      child: Text(
                        message.senderName,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  GestureDetector(
                    onLongPress: canDelete && !_isDeleting
                        ? () => _deleteMessage(message)
                        : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: bubbleColor,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(16),
                          topRight: const Radius.circular(16),
                          bottomLeft: Radius.circular(isMine ? 16 : 4),
                          bottomRight: Radius.circular(isMine ? 4 : 16),
                        ),
                      ),
                      child: Text(
                        message.displayText,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 15,
                          fontStyle: message.isDeleted
                              ? FontStyle.italic
                              : FontStyle.normal,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    alignment: isMine ? WrapAlignment.end : WrapAlignment.start,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 5,
                    children: [
                      Text(
                        _formatTime(message.displayTime),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      if (message.hasPendingWrites) ...[
                        const Icon(
                          Icons.schedule,
                          size: 13,
                          color: Color(0xFF64748B),
                        ),
                        const Text(
                          'Pending',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ] else if (isMine && !message.isDeleted)
                        const Icon(
                          Icons.check,
                          size: 15,
                          color: Color(0xFF2563EB),
                        ),
                      if (canDelete)
                        IconButton(
                          tooltip: 'Delete message',
                          visualDensity: VisualDensity.compact,
                          onPressed: _isDeleting
                              ? null
                              : () => _deleteMessage(message),
                          icon: const Icon(Icons.delete_outline, size: 17),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageList(
    List<GroupMessage> messages,
    StudyGroup group,
    String userId,
  ) {
    if (messages.isEmpty) {
      _lastMessageId = null;

      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.chat_bubble_outline,
                size: 64,
                color: Color(0xFF64748B),
              ),
              SizedBox(height: 16),
              Text(
                'Start the Conversation',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                'Send the first message and connect '
                'with your study group.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    if (_lastMessageId != messages.last.id) {
      final shouldScroll =
          !_scrollController.hasClients ||
          _scrollController.offset < 120 ||
          messages.last.isMine(userId);

      _lastMessageId = messages.last.id;

      if (shouldScroll) {
        _scrollToBottom();
      }
    }

    return ListView.builder(
      controller: _scrollController,
      reverse: true,
      padding: const EdgeInsets.all(16),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final actualIndex = messages.length - 1 - index;

        final message = messages[actualIndex];

        final showDate =
            actualIndex == 0 ||
            !_sameDay(
              messages[actualIndex - 1].displayTime,
              message.displayTime,
            );

        return Column(
          key: ValueKey(message.id),
          children: [
            if (showDate) _buildDateDivider(message.displayTime),
            _buildMessage(message, group, userId),
          ],
        );
      },
    );
  }

  Widget _buildComposer(StudyGroup group) {
    return Material(
      color: Colors.white,
      elevation: 4,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: MessageService.maxMessageLength,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Type a message...',
                    counterText: '',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _messageController,
                builder: (context, value, child) {
                  final valid =
                      MessageService.validateMessage(value.text) == null;

                  return IconButton.filled(
                    tooltip: 'Send message',
                    onPressed: valid ? () => _sendMessage(group) : null,
                    icon: const Icon(Icons.send),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _accessDenied() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline, size: 64, color: Color(0xFF64748B)),
            SizedBox(height: 16),
            Text(
              'Chat Access Restricted',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Only current study group members '
              'can access this conversation.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChat(StudyGroup group, String userId) {
    final messagesState = ref.watch(groupMessagesProvider(widget.groupId));

    return messagesState.when(
      skipLoadingOnRefresh: false,
      skipLoadingOnReload: false,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_outlined, size: 48),
                const SizedBox(height: 16),
                Text(
                  MessageService.errorMessage(error),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    ref.invalidate(groupMessagesProvider(widget.groupId));
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        );
      },
      data: (messages) {
        return Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              color: const Color(0xFFEFF6FF),
              child: Text(
                '${group.courseCode} • '
                '${group.memberCount} members',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF2563EB),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Expanded(child: _buildMessageList(messages, group, userId)),
            _buildComposer(group),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final groupState = ref.watch(studyGroupProvider(widget.groupId));

    final user = ref.watch(authStateProvider).asData?.value;

    final group = groupState.asData?.value;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          group?.name ?? 'Group Chat',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: user == null
          ? _accessDenied()
          : groupState.when(
              skipLoadingOnRefresh: false,
              skipLoadingOnReload: false,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => _accessDenied(),
              data: (group) {
                if (group == null || !group.isMember(user.uid)) {
                  return _accessDenied();
                }

                return _buildChat(group, user.uid);
              },
            ),
    );
  }
}
