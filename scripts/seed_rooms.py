
import argparse

import firebase_admin
from firebase_admin import credentials, firestore


PROJECT_ID = "focusnflow-ccb7a"


ROOMS = [
    {
        "id": "library_room_a",
        "name": "Library Study Room A",
        "building": "University Library",
        "floor": "Floor 2",
        "capacity": 12,
        "occupancy": 4,
        "amenities": [
            "Wi-Fi",
            "Whiteboard",
            "Power Outlets",
        ],
        "isOpen": True,
        "mapX": 0.15,
        "mapY": 0.15,
    },
    {
        "id": "library_room_b",
        "name": "Library Study Room B",
        "building": "University Library",
        "floor": "Floor 3",
        "capacity": 10,
        "occupancy": 9,
        "amenities": [
            "Wi-Fi",
            "Monitor",
            "Accessible",
        ],
        "isOpen": True,
        "mapX": 0.38,
        "mapY": 0.15,
    },
    {
        "id": "student_center_a",
        "name": "Student Center Room A",
        "building": "Student Center",
        "floor": "Floor 1",
        "capacity": 8,
        "occupancy": 8,
        "amenities": [
            "Wi-Fi",
            "Power Outlets",
        ],
        "isOpen": True,
        "mapX": 0.78,
        "mapY": 0.18,
    },
    {
        "id": "learning_center_a",
        "name": "Learning Center Room A",
        "building": "Learning Center",
        "floor": "Floor 2",
        "capacity": 20,
        "occupancy": 3,
        "amenities": [
            "Wi-Fi",
            "Whiteboard",
            "Monitor",
            "Accessible",
        ],
        "isOpen": True,
        "mapX": 0.18,
        "mapY": 0.76,
    },
    {
        "id": "classroom_space",
        "name": "Classroom Study Space",
        "building": "Classroom Building",
        "floor": "Floor 1",
        "capacity": 16,
        "occupancy": 0,
        "amenities": [
            "Whiteboard",
            "Power Outlets",
        ],
        "isOpen": False,
        "mapX": 0.78,
        "mapY": 0.76,
    },
    {
        "id": "quiet_study_room",
        "name": "Quiet Study Room",
        "building": "University Library",
        "floor": "Floor 4",
        "capacity": 6,
        "occupancy": None,
        "amenities": [
            "Wi-Fi",
            "Quiet Space",
        ],
        "isOpen": True,
        "mapX": 0.32,
        "mapY": 0.36,
    },
]


def main():
    parser = argparse.ArgumentParser(
        description="Seed simulated FocusNFlow study rooms."
    )

    parser.add_argument(
        "--apply",
        action="store_true",
        help="Write the simulated rooms to Firestore.",
    )

    parser.add_argument(
        "--confirm-project",
        default="",
        help="Confirm the target Firebase project.",
    )

    args = parser.parse_args()

    print(f"Target project: {PROJECT_ID}")
    print(f"Rooms: {len(ROOMS)}")

    # Preview the changes before writing to the database.
    if not args.apply:
        for room in ROOMS:
            print(
                f"WOULD WRITE: {room['id']} "
                f"({room['name']})"
            )

        print("Dry run complete. No data was modified.")
        return

    if args.confirm_project != PROJECT_ID:
        parser.error("Project confirmation does not match.")

    credential = credentials.ApplicationDefault()

    firebase_admin.initialize_app(
        credential,
        {"projectId": PROJECT_ID},
    )

    db = firestore.client()
    batch = db.batch()

    for room in ROOMS:
        data = dict(room)
        room_id = data.pop("id")

        # Use a server timestamp for each simulated update.
        data["updatedAt"] = firestore.SERVER_TIMESTAMP
        data["dataSource"] = "simulated"

        reference = db.collection(
            "study_rooms"
        ).document(room_id)

        batch.set(reference, data)

        print(f"PREPARED: {room_id}")

    batch.commit()

    print("All six simulated rooms saved successfully.")


if __name__ == "__main__":
    main()
