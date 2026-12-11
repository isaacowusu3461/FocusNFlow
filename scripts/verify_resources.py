import argparse
import re
import sys
from pathlib import PurePosixPath

import firebase_admin
from firebase_admin import credentials, firestore, storage


PROJECT_ID = "focusnflow-ccb7a"
MAX_FILE_SIZE = 10 * 1024 * 1024

SUPPORTED_TYPES = {
    ".pdf": "application/pdf",
    ".png": "image/png",
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".txt": "text/plain",
}

REQUIRED_FIELDS = {
    "fileName",
    "storagePath",
    "contentType",
    "sizeBytes",
    "uploaderId",
    "uploaderName",
    "createdAt",
}


def main():
    parser = argparse.ArgumentParser(
        description="Verify FocusNFlow study resources."
    )

    parser.add_argument(
        "--bucket",
        required=True,
        help="Firebase Storage bucket name without gs://",
    )

    args = parser.parse_args()

    bucket_name = args.bucket.removeprefix("gs://").rstrip("/")

    if bucket_name not in {
        f"{PROJECT_ID}.firebasestorage.app",
        f"{PROJECT_ID}.appspot.com",
    }:
        print("ERROR: Unexpected Firebase Storage bucket.")
        sys.exit(1)

    # Use the existing Google Cloud application credentials.
    firebase_admin.initialize_app(
        credentials.ApplicationDefault(),
        {
            "projectId": PROJECT_ID,
            "storageBucket": bucket_name,
        },
    )

    db = firestore.client()
    bucket = storage.bucket()

    print("=" * 65)
    print("FOCUSNFLOW - COMMIT 11 RESOURCE VERIFICATION")
    print("=" * 65)
    print(f"Project: {PROJECT_ID}")
    print(f"Bucket: {bucket.name}")
    print("Mode: READ ONLY")
    print()

    groups = list(db.collection("study_groups").stream())

    resources = []

    for group in groups:
        group_resources = (
            group.reference.collection("resources").stream()
        )

        for resource in group_resources:
            resources.append(
                {
                    "group_id": group.id,
                    "resource_id": resource.id,
                    "data": resource.to_dict(),
                }
            )

    # Read Storage objects without modifying them.
    blobs = {
        blob.name: blob
        for blob in bucket.list_blobs(prefix="study_groups/")
        if re.fullmatch(
            r"study_groups/[^/]+/resources/[^/]+",
            blob.name,
        )
    }

    print(f"Study groups found: {len(groups)}")
    print(f"Resource documents found: {len(resources)}")
    print(f"Resource Storage objects found: {len(blobs)}")
    print()

    if not resources:
        print("ERROR: No resource documents were found.")
        print("Upload at least one resource before verification.")
        sys.exit(1)

    failures = {
        number: []
        for number in range(1, 13)
    }

    expected_paths = set()

    # Inspect every resource document and its Storage object.
    for resource in resources:
        group_id = resource["group_id"]
        resource_id = resource["resource_id"]
        data = resource["data"]

        label = f"{group_id}/{resource_id}"

        file_name = data.get("fileName", "")
        content_type = data.get("contentType", "")
        size_bytes = data.get("sizeBytes")
        storage_path = data.get("storagePath", "")
        uploader_id = data.get("uploaderId", "")
        uploader_name = data.get("uploaderName", "")

        expected_path = (
            f"study_groups/{group_id}/resources/{resource_id}"
        )

        expected_paths.add(expected_path)

        print(f"Checking: {file_name}")
        print(f"  Resource ID: {resource_id}")
        print(f"  Group ID: {group_id}")
        print(f"  Size: {size_bytes} bytes")
        print(f"  Content type: {content_type}")
        print()

        # T1: Required Firestore metadata fields.
        if set(data.keys()) != REQUIRED_FIELDS:
            failures[1].append(label)

        # T2: Valid filename and supported extension.
        extension = ""

        if isinstance(file_name, str):
            extension = PurePosixPath(file_name).suffix.lower()

        valid_name = (
            isinstance(file_name, str)
            and 0 < len(file_name) <= 150
            and file_name == file_name.strip()
            and file_name not in {".", ".."}
            and "/" not in file_name
            and "\\" not in file_name
            and not any(
                ord(character) < 32 or ord(character) == 127
                for character in file_name
            )
            and extension in SUPPORTED_TYPES
        )

        if not valid_name:
            failures[2].append(label)

        # T3: File extension matches declared MIME type.
        if SUPPORTED_TYPES.get(extension) != content_type:
            failures[3].append(label)

        # T4: Valid resource size.
        if (
            type(size_bytes) is not int
            or size_bytes <= 0
            or size_bytes > MAX_FILE_SIZE
        ):
            failures[4].append(label)

        # T5: Correct Storage path.
        if storage_path != expected_path:
            failures[5].append(label)

        # T6: Valid uploader information.
        if (
            not isinstance(uploader_id, str)
            or not uploader_id.strip()
            or not isinstance(uploader_name, str)
            or not uploader_name.strip()
        ):
            failures[6].append(label)

        # T7: Valid creation timestamp.
        created_at = data.get("createdAt")

        if not isinstance(created_at, __import__("datetime").datetime):
            failures[7].append(label)

        # T8: Corresponding Storage object exists.
        blob = blobs.get(expected_path)

        if blob is None:
            failures[8].append(label)
            failures[9].append(f"{label}: object missing")
            failures[10].append(f"{label}: object missing")
            failures[11].append(f"{label}: object missing")
            continue

        # T9: Actual Storage size matches Firestore metadata.
        if blob.size != size_bytes:
            failures[9].append(label)

        # T10: Storage content type matches Firestore metadata.
        if blob.content_type != content_type:
            failures[10].append(label)

        # T11: Storage custom metadata matches resource identity.
        metadata = blob.metadata or {}

        if (
            metadata.get("uploaderId") != uploader_id
            or metadata.get("resourceId") != resource_id
            or metadata.get("groupId") != group_id
        ):
            failures[11].append(label)

    # T12: No orphaned resource Storage objects.
    orphaned_objects = set(blobs.keys()) - expected_paths

    failures[12].extend(sorted(orphaned_objects))

    test_names = {
        1: "Required Firestore metadata fields",
        2: "Valid filenames and supported extensions",
        3: "File extension and MIME type consistency",
        4: "Valid file sizes",
        5: "Correct Storage paths",
        6: "Valid uploader information",
        7: "Valid creation timestamps",
        8: "Corresponding Storage objects exist",
        9: "Firestore and Storage file sizes match",
        10: "Firestore and Storage MIME types match",
        11: "Storage custom metadata consistency",
        12: "No orphaned Storage objects",
    }

    print("=" * 65)
    print("VERIFICATION RESULTS")
    print("=" * 65)

    passed = 0

    for number, name in test_names.items():
        errors = failures[number]

        if not errors:
            print(f"T{number:02d} PASS - {name}")
            passed += 1
        else:
            print(f"T{number:02d} FAIL - {name}")

            for error in errors:
                print(f"    {error}")

    print()
    print("=" * 65)
    print(f"Passed: {passed}/12")
    print(f"Failed: {12 - passed}/12")
    print("=" * 65)

    if passed == 12:
        print("All Firebase resource verification tests passed.")
    else:
        print("Resource inconsistencies require investigation.")
        sys.exit(1)


if __name__ == "__main__":
    main()