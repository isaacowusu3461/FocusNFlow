import '../../widgets/remote_feature_gate.dart';

import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';

import '../../models/study_group.dart';
import '../../models/study_resource.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../providers/resource_provider.dart';
import '../../services/resource_service.dart';
import '../../widgets/resource_transfer_progress.dart';
import '../../widgets/study_resource_card.dart';

class StudyResourcesScreen extends StatelessWidget {
  final String groupId;

  const StudyResourcesScreen({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) {
    return RemoteFeatureGate(
      feature: RemoteFeature.resourceSharing,
      disabledBuilder: (context, child) => Scaffold(
        appBar: AppBar(title: const Text('Study Resources')),
        body: child,
      ),
      child: _StudyResourcesScreenContent(groupId: groupId),
    );
  }
}

class _StudyResourcesScreenContent extends ConsumerStatefulWidget {
  final String groupId;

  const _StudyResourcesScreenContent({required this.groupId});

  @override
  ConsumerState<_StudyResourcesScreenContent> createState() =>
      _StudyResourcesScreenContentState();
}

class _StudyResourcesScreenContentState
    extends ConsumerState<_StudyResourcesScreenContent> {
  final _searchController = TextEditingController();

  String _search = '';
  String _fileType = '';

  bool _isBusy = false;
  bool _isTransferring = false;
  bool _isCancelling = false;

  String _transferFileName = '';
  String _operation = '';

  double _progress = 0;

  UploadTask? _uploadTask;
  DownloadTask? _downloadTask;

  @override
  void dispose() {
    _searchController.dispose();

    // Stop active transfers when leaving this screen.
    _uploadTask?.cancel();
    _downloadTask?.cancel();

    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _updateProgress(double progress) {
    if (!mounted) return;

    setState(() {
      _progress = progress.clamp(0.0, 1.0).toDouble();
    });
  }

  void _startTransfer(String fileName, String operation) {
    if (!mounted) return;

    setState(() {
      _isTransferring = true;
      _transferFileName = fileName;
      _operation = operation;
      _progress = 0;
    });
  }

  void _finishOperation() {
    _uploadTask = null;
    _downloadTask = null;

    if (!mounted) return;

    setState(() {
      _isBusy = false;
      _isTransferring = false;
      _isCancelling = false;
      _transferFileName = '';
      _operation = '';
      _progress = 0;
    });
  }

  Future<void> _cancelTransfer() async {
    if (_isCancelling) return;

    setState(() {
      _isCancelling = true;
    });

    try {
      if (_uploadTask != null) {
        await _uploadTask!.cancel();
      }

      if (_downloadTask != null) {
        await _downloadTask!.cancel();
      }
    } catch (error) {
      _showMessage(ResourceService.errorMessage(error));
    } finally {
      if (mounted) {
        setState(() {
          _isCancelling = false;
        });
      }
    }
  }

  Future<void> _uploadResource() async {
    if (_isBusy) return;

    setState(() {
      _isBusy = true;
    });

    final service = ref.read(resourceServiceProvider);

    try {
      final file = await service.pickResource();

      if (file == null || !mounted) return;

      final path = file.path;

      if (path == null) {
        _showMessage('The selected file could not be accessed.');
        return;
      }

      final localFile = File(path);

      if (!await localFile.exists()) {
        _showMessage('The selected file is no longer available.');
        return;
      }

      // Get the actual file size directly from the device.
      final fileSize = await localFile.length();

      if (!mounted) return;

      final validation = StudyResource.validateFile(file.name, fileSize);

      if (validation != null) {
        _showMessage(validation);
        return;
      }

      _startTransfer(file.name, 'Uploading');

      await service.uploadResource(
        groupId: widget.groupId,
        selectedFile: file,
        onProgress: _updateProgress,
        onTaskCreated: (task) {
          _uploadTask = task;

          if (!mounted) {
            task.cancel();
            return;
          }

          setState(() {});
        },
      );

      _showMessage('Resource uploaded successfully.');
    } catch (error) {
      _showMessage(ResourceService.errorMessage(error));
    } finally {
      _finishOperation();
    }
  }

  Future<void> _downloadResource(StudyResource resource) async {
    if (_isBusy) return;

    setState(() {
      _isBusy = true;
    });

    _startTransfer(resource.fileName, 'Downloading');

    try {
      final file = await ref
          .read(resourceServiceProvider)
          .downloadResource(
            groupId: widget.groupId,
            resource: resource,
            onProgress: _updateProgress,
            onTaskCreated: (task) {
              _downloadTask = task;

              if (!mounted) {
                task.cancel();
                return;
              }

              setState(() {});
            },
          );

      if (!mounted) return;

      _showMessage('Resource downloaded successfully.');

      final shouldOpen = await showDialog<bool>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Download Complete'),
            content: Text(
              '${resource.fileName} has been saved '
              'to the application storage.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context, false);
                },
                child: const Text('Close'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(context, true);
                },
                child: const Text('Open File'),
              ),
            ],
          );
        },
      );

      if (!mounted || shouldOpen != true) return;

      final result = await OpenFilex.open(
        file.path,
        type: resource.contentType,
      );

      if (result.type != ResultType.done) {
        _showMessage(
          'The file was downloaded, but could not be opened. '
          'Make sure a compatible application is installed.',
        );
      }
    } catch (error) {
      _showMessage(ResourceService.errorMessage(error));
    } finally {
      _finishOperation();
    }
  }

  Future<void> _deleteResource(StudyResource resource) async {
    if (_isBusy) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Resource'),
          content: Text(
            'Are you sure you want to delete '
            '${resource.fileName}?\n\n'
            'This will remove the resource for all '
            'group members.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red.shade700,
              ),
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true || _isBusy) return;

    setState(() {
      _isBusy = true;
    });

    try {
      await ref
          .read(resourceServiceProvider)
          .deleteResource(groupId: widget.groupId, resource: resource);

      _showMessage('Resource deleted successfully.');
    } catch (error) {
      _showMessage(ResourceService.errorMessage(error));
    } finally {
      _finishOperation();
    }
  }

  void _clearFilters() {
    _searchController.clear();

    setState(() {
      _search = '';
      _fileType = '';
    });
  }

  Widget _buildHeader(StudyGroup group) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF2563EB),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.folder_shared_outlined,
            color: Colors.white,
            size: 40,
          ),
          const SizedBox(height: 12),
          Text(
            group.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${group.courseCode} • Shared study materials',
            style: const TextStyle(color: Color(0xFFE0E7FF)),
          ),
          const SizedBox(height: 12),
          const Text(
            'Upload lecture notes, revision guides and '
            'other materials for your study group.',
            style: TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _searchController,
          decoration: const InputDecoration(
            labelText: 'Search resources',
            hintText: 'File name or uploader',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (value) {
            setState(() {
              _search = value;
            });
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          key: ValueKey(_fileType),
          initialValue: _fileType,
          decoration: const InputDecoration(
            labelText: 'File Type',
            prefixIcon: Icon(Icons.filter_alt_outlined),
          ),
          items: const [
            DropdownMenuItem(value: '', child: Text('All File Types')),
            DropdownMenuItem(value: 'pdf', child: Text('PDF Documents')),
            DropdownMenuItem(value: 'image', child: Text('Images')),
            DropdownMenuItem(value: 'text', child: Text('Text Files')),
          ],
          onChanged: (value) {
            setState(() {
              _fileType = value ?? '';
            });
          },
        ),
        if (_search.isNotEmpty || _fileType.isNotEmpty)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _clearFilters,
              icon: const Icon(Icons.clear),
              label: const Text('Clear Filters'),
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyState(bool hasResources) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 12),
      child: Column(
        children: [
          Icon(
            hasResources ? Icons.search_off : Icons.folder_open_outlined,
            size: 64,
            color: Colors.grey.shade500,
          ),
          const SizedBox(height: 16),
          Text(
            hasResources ? 'No Matching Resources' : 'No Resources Yet',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            hasResources
                ? 'Try changing your search or file type.'
                : 'Be the first to share study materials '
                      'with your group.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildResources(StudyGroup group, String userId) {
    final resourcesState = ref.watch(groupResourcesProvider(widget.groupId));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(group),
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const Key('upload_resource_button'),
            onPressed: _isBusy ? null : _uploadResource,
            icon: const Icon(Icons.cloud_upload_outlined),
            label: const Text('Upload Resource'),
          ),
          const SizedBox(height: 8),
          const Text(
            'PDF, PNG, JPG, JPEG and TXT • Maximum 10 MB',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12),
          ),
          if (_isTransferring) ...[
            const SizedBox(height: 16),
            ResourceTransferProgress(
              fileName: _transferFileName,
              operation: _operation,
              progress: _progress,
              onCancel:
                  _isCancelling ||
                      (_uploadTask == null && _downloadTask == null)
                  ? null
                  : _cancelTransfer,
            ),
          ] else if (_isBusy) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
          ],
          const SizedBox(height: 24),
          _buildFilters(),
          const SizedBox(height: 20),
          resourcesState.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stackTrace) => Column(
              children: [
                const Icon(Icons.error_outline, size: 40),
                const SizedBox(height: 12),
                Text(
                  ResourceService.errorMessage(error),
                  textAlign: TextAlign.center,
                ),
                TextButton(
                  onPressed: () {
                    ref.invalidate(groupResourcesProvider(widget.groupId));
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
            data: (resources) {
              final filtered = ResourceService.filterResources(
                resources,
                search: _search,
                fileType: _fileType,
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Shared Resources',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text('${filtered.length} files'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (filtered.isEmpty)
                    _buildEmptyState(resources.isNotEmpty)
                  else
                    ...filtered.map(
                      (resource) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: StudyResourceCard(
                          resource: resource,
                          isBusy: _isBusy,
                          canDelete: resource.canDelete(
                            userId: userId,
                            ownerId: group.ownerId,
                            isMember: group.isMember(userId),
                          ),
                          onDownload: () {
                            _downloadResource(resource);
                          },
                          onDelete: () {
                            _deleteResource(resource);
                          },
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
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
            Icon(Icons.lock_outline, size: 64),
            SizedBox(height: 16),
            Text(
              'Resource Access Restricted',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8),
            Text(
              'Only current members of this study group '
              'can access its shared resources.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).asData?.value;

    final groupState = ref.watch(studyGroupProvider(widget.groupId));

    return Scaffold(
      appBar: AppBar(title: const Text('Study Resources')),
      body: user == null
          ? _accessDenied()
          : groupState.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => _accessDenied(),
              data: (group) {
                if (group == null || !group.isMember(user.uid)) {
                  return _accessDenied();
                }

                return _buildResources(group, user.uid);
              },
            ),
    );
  }
}
