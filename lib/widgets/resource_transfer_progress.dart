import 'package:flutter/material.dart';

class ResourceTransferProgress extends StatelessWidget {
  final String fileName;
  final String operation;
  final double progress;
  final VoidCallback? onCancel;

  const ResourceTransferProgress({
    super.key,
    required this.fileName,
    required this.operation,
    required this.progress,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final value = progress.clamp(0.0, 1.0).toDouble();

    final percentage = (value * 100).round();

    return Card(
      elevation: 0,
      color: const Color(0xFFEFF6FF),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  operation == 'Uploading'
                      ? Icons.cloud_upload_outlined
                      : Icons.cloud_download_outlined,
                  color: const Color(0xFF2563EB),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '$operation resource',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Text('$percentage%'),
              ],
            ),
            const SizedBox(height: 12),
            Text(fileName, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 12),
            Semantics(
              label: '$operation progress',
              value: '$percentage percent',
              child: LinearProgressIndicator(
                value: value,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 8),
            if (onCancel != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: onCancel,
                  child: const Text('Cancel Transfer'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
