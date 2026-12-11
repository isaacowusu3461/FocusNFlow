import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/models/study_resource.dart';
import 'package:focusnflow/services/resource_service.dart';

StudyResource createResource({
  String id = 'resource1',
  String fileName = 'Lecture Notes.pdf',
  String contentType = 'application/pdf',
  int sizeBytes = 1024,
  String uploaderId = 'student1',
  String uploaderName = 'Isaac',
}) {
  return StudyResource(
    id: id,
    fileName: fileName,
    storagePath: 'study_groups/group1/resources/$id',
    contentType: contentType,
    sizeBytes: sizeBytes,
    uploaderId: uploaderId,
    uploaderName: uploaderName,
  );
}

void main() {
  group('File type validation', () {
    test('T1: PDF files are supported', () {
      expect(StudyResource.contentTypeFor('notes.pdf'), 'application/pdf');
    });

    test('T2: PNG files are supported', () {
      expect(StudyResource.contentTypeFor('diagram.png'), 'image/png');
    });

    test('T3: JPG files are supported', () {
      expect(StudyResource.contentTypeFor('photo.jpg'), 'image/jpeg');
    });

    test('T4: JPEG files are supported', () {
      expect(StudyResource.contentTypeFor('photo.jpeg'), 'image/jpeg');
    });

    test('T5: TXT files are supported', () {
      expect(StudyResource.contentTypeFor('revision.txt'), 'text/plain');
    });

    test('T6: Uppercase extensions are supported', () {
      expect(StudyResource.contentTypeFor('NOTES.PDF'), 'application/pdf');
    });

    test('T7: Executable files are rejected', () {
      expect(StudyResource.contentTypeFor('program.exe'), isNull);
    });

    test('T8: Files without extensions are rejected', () {
      expect(StudyResource.contentTypeFor('notes'), isNull);
    });

    test('T9: Empty filenames are rejected', () {
      expect(StudyResource.isValidFileName(''), isFalse);
    });

    test('T10: Path traversal filenames are rejected', () {
      expect(StudyResource.isValidFileName('../notes.pdf'), isFalse);
    });

    test('T11: Backslash paths are rejected', () {
      expect(StudyResource.isValidFileName(r'folder\notes.pdf'), isFalse);
    });

    test('T12: Excessively long filenames are rejected', () {
      final name = '${List.filled(151, 'a').join()}.pdf';

      expect(StudyResource.isValidFileName(name), isFalse);
    });

    test('T13: Valid filenames with spaces are accepted', () {
      expect(StudyResource.isValidFileName('Final Exam Notes.pdf'), isTrue);
    });
  });

  group('File size validation', () {
    test('T14: Empty files are rejected', () {
      expect(StudyResource.isValidSize(0), isFalse);
    });

    test('T15: Negative sizes are rejected', () {
      expect(StudyResource.isValidSize(-1), isFalse);
    });

    test('T16: Small files are accepted', () {
      expect(StudyResource.isValidSize(1024), isTrue);
    });

    test('T17: Exactly 10 MB is accepted', () {
      expect(StudyResource.isValidSize(10 * 1024 * 1024), isTrue);
    });

    test('T18: Files exceeding 10 MB are rejected', () {
      expect(StudyResource.isValidSize(10 * 1024 * 1024 + 1), isFalse);
    });

    test('T19: Valid file returns no validation error', () {
      expect(StudyResource.validateFile('notes.pdf', 1024), isNull);
    });

    test('T20: Invalid extension returns an error', () {
      expect(StudyResource.validateFile('notes.exe', 1024), isNotNull);
    });
  });

  group('Resource permissions', () {
    final resource = createResource();

    test('T21: Uploader can delete their own resource', () {
      expect(
        resource.canDelete(
          userId: 'student1',
          ownerId: 'owner1',
          isMember: true,
        ),
        isTrue,
      );
    });

    test('T22: Group owner can delete a resource', () {
      expect(
        resource.canDelete(userId: 'owner1', ownerId: 'owner1', isMember: true),
        isTrue,
      );
    });

    test('T23: Other members cannot delete a resource', () {
      expect(
        resource.canDelete(
          userId: 'student2',
          ownerId: 'owner1',
          isMember: true,
        ),
        isFalse,
      );
    });

    test('T24: Removed uploader cannot delete a resource', () {
      expect(
        resource.canDelete(
          userId: 'student1',
          ownerId: 'owner1',
          isMember: false,
        ),
        isFalse,
      );
    });

    test('T25: Empty user ID cannot delete a resource', () {
      expect(
        resource.canDelete(userId: '', ownerId: '', isMember: true),
        isFalse,
      );
    });
  });

  group('Resource size formatting', () {
    test('T26: Bytes are formatted correctly', () {
      expect(createResource(sizeBytes: 500).formattedSize, '500 B');
    });

    test('T27: Kilobytes are formatted correctly', () {
      expect(createResource(sizeBytes: 2048).formattedSize, '2.0 KB');
    });

    test('T28: Megabytes are formatted correctly', () {
      expect(
        createResource(sizeBytes: 2 * 1024 * 1024).formattedSize,
        '2.0 MB',
      );
    });
  });

  group('Resource filtering', () {
    final resources = [
      createResource(
        id: 'r1',
        fileName: 'Flutter Notes.pdf',
        uploaderName: 'Isaac',
      ),
      createResource(
        id: 'r2',
        fileName: 'Firebase Diagram.png',
        contentType: 'image/png',
        uploaderName: 'Alex',
      ),
      createResource(
        id: 'r3',
        fileName: 'Revision Guide.txt',
        contentType: 'text/plain',
        uploaderName: 'Isaac',
      ),
    ];

    test('T29: Empty filters return all resources', () {
      expect(ResourceService.filterResources(resources).length, 3);
    });

    test('T30: Search matches filenames', () {
      expect(
        ResourceService.filterResources(resources, search: 'Flutter').single.id,
        'r1',
      );
    });

    test('T31: Search is case insensitive', () {
      expect(
        ResourceService.filterResources(
          resources,
          search: 'FIREBASE',
        ).single.id,
        'r2',
      );
    });

    test('T32: Search matches uploader names', () {
      expect(
        ResourceService.filterResources(resources, search: 'Isaac').length,
        2,
      );
    });

    test('T33: PDF filter returns PDF documents', () {
      expect(
        ResourceService.filterResources(resources, fileType: 'pdf').single.id,
        'r1',
      );
    });

    test('T34: Image filter returns images', () {
      expect(
        ResourceService.filterResources(resources, fileType: 'image').single.id,
        'r2',
      );
    });

    test('T35: Text filter returns text files', () {
      expect(
        ResourceService.filterResources(resources, fileType: 'text').single.id,
        'r3',
      );
    });

    test('T36: Combined filters are applied', () {
      expect(
        ResourceService.filterResources(
          resources,
          search: 'Isaac',
          fileType: 'text',
        ).single.id,
        'r3',
      );
    });

    test('T37: Unmatched search returns an empty list', () {
      expect(
        ResourceService.filterResources(resources, search: 'nonexistent'),
        isEmpty,
      );
    });

    test('T38: Incompatible combined filters return empty', () {
      expect(
        ResourceService.filterResources(
          resources,
          search: 'Isaac',
          fileType: 'image',
        ),
        isEmpty,
      );
    });
  });

  group('Resource model', () {
    test('T39: Resource metadata is parsed correctly', () {
      final resource = StudyResource.fromMap('resource1', {
        'fileName': 'notes.pdf',
        'storagePath': 'study_groups/group1/resources/resource1',
        'contentType': 'application/pdf',
        'sizeBytes': 2048,
        'uploaderId': 'student1',
        'uploaderName': 'Isaac',
      });

      expect(resource.id, 'resource1');
      expect(resource.fileName, 'notes.pdf');
      expect(resource.sizeBytes, 2048);
      expect(resource.uploaderName, 'Isaac');
      expect(resource.isPdf, isTrue);
    });

    test('T40: Metadata does not contain a public URL', () {
      final data = createResource().toMap();

      expect(data.containsKey('downloadUrl'), isFalse);
      expect(data.containsKey('storagePath'), isTrue);
      expect(data.containsKey('createdAt'), isTrue);
    });
  });
}
