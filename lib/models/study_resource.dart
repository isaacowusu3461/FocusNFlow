import 'package:cloud_firestore/cloud_firestore.dart';

class StudyResource {
  final String id;
  final String fileName;
  final String storagePath;
  final String contentType;
  final int sizeBytes;
  final String uploaderId;
  final String uploaderName;
  final DateTime? createdAt;

  static const int maxFileSize = 10 * 1024 * 1024;

  static const Map<String, String> supportedTypes = {
    'pdf': 'application/pdf',
    'png': 'image/png',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'txt': 'text/plain',
  };

  const StudyResource({
    required this.id,
    required this.fileName,
    required this.storagePath,
    required this.contentType,
    required this.sizeBytes,
    required this.uploaderId,
    required this.uploaderName,
    this.createdAt,
  });

  factory StudyResource.fromMap(String id, Map<String, dynamic> data) {
    return StudyResource(
      id: id,
      fileName: data['fileName'] as String? ?? '',
      storagePath: data['storagePath'] as String? ?? '',
      contentType: data['contentType'] as String? ?? '',
      sizeBytes: (data['sizeBytes'] as num?)?.toInt() ?? 0,
      uploaderId: data['uploaderId'] as String? ?? '',
      uploaderName: data['uploaderName'] as String? ?? 'Student',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fileName': fileName,
      'storagePath': storagePath,
      'contentType': contentType,
      'sizeBytes': sizeBytes,
      'uploaderId': uploaderId,
      'uploaderName': uploaderName,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  static String extensionOf(String fileName) {
    final index = fileName.lastIndexOf('.');

    if (index <= 0 || index == fileName.length - 1) {
      return '';
    }

    return fileName.substring(index + 1).toLowerCase();
  }

  static String? contentTypeFor(String fileName) {
    return supportedTypes[extensionOf(fileName)];
  }

  static bool isValidFileName(String fileName) {
    final name = fileName.trim();

    return name.isNotEmpty &&
        name.length <= 150 &&
        name != '.' &&
        name != '..' &&
        !name.contains('/') &&
        !name.contains('\\') &&
        !RegExp(r'[\x00-\x1F\x7F]').hasMatch(name) &&
        contentTypeFor(name) != null;
  }

  static bool isValidSize(int size) {
    return size > 0 && size <= maxFileSize;
  }

  static String? validateFile(String fileName, int size) {
    if (!isValidFileName(fileName)) {
      return 'Select a valid PDF, PNG, JPG, JPEG or TXT file.';
    }

    if (size <= 0) {
      return 'Empty files cannot be uploaded.';
    }

    if (size > maxFileSize) {
      return 'Files cannot exceed 10 MB.';
    }

    return null;
  }

  String get extension => extensionOf(fileName);

  bool get isImage => contentType == 'image/png' || contentType == 'image/jpeg';

  bool get isPdf => contentType == 'application/pdf';

  bool get isText => contentType == 'text/plain';

  bool canDelete({
    required String userId,
    required String ownerId,
    required bool isMember,
  }) {
    return isMember &&
        userId.isNotEmpty &&
        (userId == uploaderId || userId == ownerId);
  }

  String get formattedSize {
    if (sizeBytes < 1024) {
      return '$sizeBytes B';
    }

    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }

    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
