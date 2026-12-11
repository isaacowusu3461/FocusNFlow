import 'package:flutter/material.dart';

import '../models/study_resource.dart';

class StudyResourceCard extends StatelessWidget {
  final StudyResource resource;
  final bool canDelete;
  final bool isBusy;
  final VoidCallback onDownload;
  final VoidCallback onDelete;

  const StudyResourceCard({
    super.key,
    required this.resource,
    required this.canDelete,
    required this.isBusy,
    required this.onDownload,
    required this.onDelete,
  });

  IconData get _fileIcon {
    if (resource.isPdf) {
      return Icons.picture_as_pdf_outlined;
    }

    if (resource.isImage) {
      return Icons.image_outlined;
    }

    return Icons.description_outlined;
  }

  Color get _fileColor {
    if (resource.isPdf) {
      return Colors.red.shade700;
    }

    if (resource.isImage) {
      return Colors.green.shade700;
    }

    return const Color(0xFF2563EB);
  }

  String _formatDate(BuildContext context) {
    final date = resource.createdAt;

    if (date == null) {
      return 'Recently uploaded';
    }

    return MaterialLocalizations.of(context).formatMediumDate(date.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _fileColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_fileIcon, color: _fileColor, size: 28),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        resource.fileName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${resource.extension.toUpperCase()}'
                        ' • ${resource.formattedSize}',
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Uploaded by ${resource.uploaderName}',
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatDate(context),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (canDelete)
                  PopupMenuButton<String>(
                    enabled: !isBusy,
                    tooltip: 'Resource options',
                    onSelected: (value) {
                      if (value == 'delete') {
                        onDelete();
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline, color: Colors.red),
                            SizedBox(width: 10),
                            Text('Delete Resource'),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: isBusy ? null : onDownload,
                icon: const Icon(Icons.download_outlined),
                label: const Text('Download'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
