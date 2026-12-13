import 'analytics_service.dart';

import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../models/study_group.dart';
import '../models/study_resource.dart';

class ResourceException implements Exception {
  final String message;

  const ResourceException(this.message);

  @override
  String toString() => message;
}

class ResourceService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FirebaseStorage _storage;

  ResourceService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirebaseStorage? storage,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _storage = storage ?? FirebaseStorage.instance;

  CollectionReference<Map<String, dynamic>> _resources(String groupId) {
    return _firestore
        .collection('study_groups')
        .doc(groupId)
        .collection('resources');
  }

  String _requireUserId() {
    final user = _auth.currentUser;

    if (user == null) {
      throw const ResourceException('You must be signed in.');
    }

    return user.uid;
  }

  Future<StudyGroup> _requireMembership(String groupId) async {
    final userId = _requireUserId();

    final snapshot = await _firestore
        .collection('study_groups')
        .doc(groupId)
        .get(const GetOptions(source: Source.server));

    final data = snapshot.data();

    if (data == null) {
      throw const ResourceException('This study group no longer exists.');
    }

    final group = StudyGroup.fromMap(snapshot.id, data);

    if (!group.isMember(userId)) {
      throw const ResourceException(
        'Only current group members can access resources.',
      );
    }

    return group;
  }

  Stream<List<StudyResource>> watchResources(String groupId) {
    return _resources(groupId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => StudyResource.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  // Open the device file picker and allow only supported
  // academic resource file types.
  Future<PlatformFile?> pickResource() async {
    final List<PlatformFile> result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'txt'],
    );

    // An empty list means no file was selected.
    if (result.isEmpty) {
      return null;
    }

    if (result.length > 1) {
      throw const ResourceException('Please select only one file at a time.');
    }

    return result.first;
  }

  Future<void> uploadResource({
    required String groupId,
    required PlatformFile selectedFile,
    required void Function(double) onProgress,
    required void Function(UploadTask) onTaskCreated,
  }) async {
    final userId = _requireUserId();

    final fileName = selectedFile.name.trim();

    final path = selectedFile.path;

    if (path == null) {
      throw const ResourceException('The selected file could not be accessed.');
    }

    final file = File(path);

    if (!await file.exists()) {
      throw const ResourceException(
        'The selected file is no longer available.',
      );
    }

    // Read the actual file size from the device instead
    // of relying on the PlatformFile size getter.
    final actualSize = await file.length();

    final actualValidation = StudyResource.validateFile(fileName, actualSize);

    if (actualValidation != null) {
      throw ResourceException(actualValidation);
    }

    final group = await _requireMembership(groupId);

    final uploaderName = group.memberNames[userId];

    if (uploaderName == null || uploaderName.isEmpty) {
      throw const ResourceException(
        'Your group membership information is incomplete.',
      );
    }

    final document = _resources(groupId).doc();

    final storagePath = 'study_groups/$groupId/resources/${document.id}';

    final storageRef = _storage.ref(storagePath);

    final contentType = StudyResource.contentTypeFor(fileName)!;

    final resource = StudyResource(
      id: document.id,
      fileName: fileName,
      storagePath: storagePath,
      contentType: contentType,
      sizeBytes: actualSize,
      uploaderId: userId,
      uploaderName: uploaderName,
    );

    // Create metadata first so Storage rules can verify
    // ownership and the expected file information.
    await document.set(resource.toMap());

    bool uploadCompleted = false;

    try {
      final task = storageRef.putFile(
        file,
        SettableMetadata(
          contentType: contentType,
          customMetadata: {
            'uploaderId': userId,
            'resourceId': document.id,
            'groupId': groupId,
          },
        ),
      );

      final subscription = task.snapshotEvents.listen(
        (snapshot) {
          if (snapshot.totalBytes > 0) {
            onProgress(snapshot.bytesTransferred / snapshot.totalBytes);
          }
        },
        onError: (Object error) {
          // The task itself reports the transfer failure.
        },
      );

      try {
        onTaskCreated(task);

        await task;

        uploadCompleted = true;

        onProgress(1);
      } finally {
        await subscription.cancel();
      }
    } catch (error) {
      // Try to remove incomplete resources after a failure.
      if (!uploadCompleted) {
        try {
          await storageRef.delete();
        } on FirebaseException catch (cleanupError) {
          if (cleanupError.code != 'object-not-found') {
            // Keep metadata available for a later cleanup.
            rethrow;
          }
        }

        await document.delete();
      }

      rethrow;
    }

    unawaited(
      AnalyticsService.firebase().resourceUploaded(
        fileType: fileName.split('.').last.toLowerCase(),
      ),
    );
  }

  Future<File> downloadResource({
    required String groupId,
    required StudyResource resource,
    required void Function(double) onProgress,
    required void Function(DownloadTask) onTaskCreated,
  }) async {
    await _requireMembership(groupId);

    final expectedPath = 'study_groups/$groupId/resources/${resource.id}';

    if (resource.storagePath != expectedPath ||
        !StudyResource.isValidFileName(resource.fileName)) {
      throw const ResourceException('The resource information is invalid.');
    }

    final directory = await getApplicationDocumentsDirectory();

    // Give every resource its own directory to prevent
    // files with identical names from overwriting each other.
    final resourceDirectory = Directory(
      '${directory.path}/study_resources/'
      '$groupId/${resource.id}',
    );

    await resourceDirectory.create(recursive: true);

    final file = File('${resourceDirectory.path}/${resource.fileName}');

    final temporaryFile = File('${file.path}.part');

    if (await temporaryFile.exists()) {
      await temporaryFile.delete();
    }

    final task = _storage.ref(expectedPath).writeToFile(temporaryFile);

    final subscription = task.snapshotEvents.listen(
      (snapshot) {
        if (snapshot.totalBytes > 0) {
          onProgress(snapshot.bytesTransferred / snapshot.totalBytes);
        }
      },
      onError: (Object error) {
        // The awaited download task handles the error.
      },
    );

    try {
      onTaskCreated(task);

      await task;

      // Make sure the entire file was downloaded.
      if (await temporaryFile.length() != resource.sizeBytes) {
        throw const ResourceException(
          'The downloaded file size does not match.',
        );
      }

      final completedFile = await temporaryFile.rename(file.path);

      onProgress(1);

      return completedFile;
    } catch (_) {
      // Remove partially downloaded files after a failure.
      if (await temporaryFile.exists()) {
        await temporaryFile.delete();
      }

      rethrow;
    } finally {
      await subscription.cancel();
    }
  }

  Future<void> deleteResource({
    required String groupId,
    required StudyResource resource,
  }) async {
    final userId = _requireUserId();

    final group = await _requireMembership(groupId);

    final document = _resources(groupId).doc(resource.id);

    final snapshot = await document.get(
      const GetOptions(source: Source.server),
    );

    final data = snapshot.data();

    if (data == null) {
      throw const ResourceException('This resource no longer exists.');
    }

    final currentResource = StudyResource.fromMap(snapshot.id, data);

    if (!currentResource.canDelete(
      userId: userId,
      ownerId: group.ownerId,
      isMember: group.isMember(userId),
    )) {
      throw const ResourceException(
        'You do not have permission to delete this resource.',
      );
    }

    final expectedPath = 'study_groups/$groupId/resources/${resource.id}';

    if (currentResource.storagePath != expectedPath) {
      throw const ResourceException('The resource storage path is invalid.');
    }

    // Delete the actual file before deleting its metadata.
    try {
      await _storage.ref(expectedPath).delete();
    } on FirebaseException catch (error) {
      if (error.code != 'object-not-found') {
        rethrow;
      }
    }

    await document.delete();
  }

  // Filter resources by filename, uploader and file type.
  static List<StudyResource> filterResources(
    List<StudyResource> resources, {
    String search = '',
    String fileType = '',
  }) {
    final query = search.trim().toLowerCase();

    return resources.where((resource) {
      final matchesSearch =
          query.isEmpty ||
          resource.fileName.toLowerCase().contains(query) ||
          resource.uploaderName.toLowerCase().contains(query);

      final matchesType = switch (fileType) {
        'pdf' => resource.isPdf,
        'image' => resource.isImage,
        'text' => resource.isText,
        _ => true,
      };

      return matchesSearch && matchesType;
    }).toList();
  }

  // Convert technical errors into messages that students
  // can understand without seeing Firebase error codes.
  static String errorMessage(Object error) {
    if (error is ResourceException) {
      return error.message;
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'unauthorized':
        case 'permission-denied':
          return 'You do not have permission to access this resource.';

        case 'canceled':
          return 'The file transfer was cancelled.';

        case 'object-not-found':
          return 'The file is not available. Its upload may be incomplete.';

        case 'retry-limit-exceeded':
        case 'unavailable':
        case 'deadline-exceeded':
          return 'Network unavailable. Please try again.';

        case 'quota-exceeded':
          return 'The storage quota has been exceeded.';

        case 'unauthenticated':
          return 'Please sign in again.';

        default:
          return 'The resource operation failed. Please try again.';
      }
    }

    if (error is FileSystemException) {
      return 'The device could not access or save the file.';
    }

    return 'Something went wrong. Please try again.';
  }
}
