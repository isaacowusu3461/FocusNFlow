
import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/models/study_group.dart';
import 'package:focusnflow/services/group_service.dart';

void main() {
  StudyGroup makeGroup({
    String id = 'group-a',
    String name = 'Mobile Development Group',
    String courseCode = 'CSC 6360',
    int maxMembers = 6,
    List<String> memberIds = const [
      'owner',
      'member-a',
    ],
  }) {
    return StudyGroup(
      id: id,
      name: name,
      description: 'Preparing for the final project.',
      courseCode: courseCode,
      ownerId: 'owner',
      ownerName: 'Group Owner',
      maxMembers: maxMembers,
      memberIds: memberIds,
      memberNames: {
        for (final id in memberIds)
          id: id == 'owner' ? 'Group Owner' : 'Student',
      },
      memberCount: memberIds.length,
    );
  }

  group('Group validation', () {
    test('Valid group name is accepted', () {
      expect(
        GroupService.validateName('Study Group'),
        isNull,
      );
    });

    test('Empty group name is rejected', () {
      expect(
        GroupService.validateName(''),
        isNotNull,
      );
    });

    test('Short group name is rejected', () {
      expect(
        GroupService.validateName('AB'),
        isNotNull,
      );
    });

    test('Long group name is rejected', () {
      expect(
        GroupService.validateName(
          List.filled(61, 'a').join(),
        ),
        isNotNull,
      );
    });

    test('Valid description is accepted', () {
      expect(
        GroupService.validateDescription(
          'Preparing for our final examination.',
        ),
        isNull,
      );
    });

    test('Short description is rejected', () {
      expect(
        GroupService.validateDescription('Study'),
        isNotNull,
      );
    });

    test('Long description is rejected', () {
      expect(
        GroupService.validateDescription(
          List.filled(501, 'a').join(),
        ),
        isNotNull,
      );
    });

    test('Valid course code is accepted', () {
      expect(
        GroupService.validateCourse('CSC 6360'),
        isNull,
      );
    });

    test('Invalid course code is rejected', () {
      expect(
        GroupService.validateCourse('Invalid'),
        isNotNull,
      );
    });

    test('Course normalization works', () {
      expect(
        GroupService.normalizeCourse(' csc6360 '),
        'CSC 6360',
      );
    });

    test('Minimum and maximum capacities are accepted', () {
      expect(GroupService.isValidCapacity(2), isTrue);
      expect(GroupService.isValidCapacity(20), isTrue);
    });

    test('Capacity below minimum is rejected', () {
      expect(GroupService.isValidCapacity(1), isFalse);
    });

    test('Capacity above maximum is rejected', () {
      expect(GroupService.isValidCapacity(21), isFalse);
    });
  });

  group('Membership logic', () {
    test('Owner is identified correctly', () {
      final group = makeGroup();

      expect(group.isOwner('owner'), isTrue);
      expect(group.isOwner('member-a'), isFalse);
    });

    test('Existing member is identified correctly', () {
      final group = makeGroup();

      expect(group.isMember('member-a'), isTrue);
      expect(group.isMember('outsider'), isFalse);
    });

    test('Available slots are calculated correctly', () {
      expect(makeGroup().availableSlots, 4);
    });

    test('Membership ratio is calculated correctly', () {
      expect(
        makeGroup(maxMembers: 4).membershipRatio,
        0.5,
      );
    });

    test('Full group is detected', () {
      expect(
        makeGroup(maxMembers: 2).isFull,
        isTrue,
      );
    });

    test('New student can join an open group', () {
      expect(
        makeGroup().canJoin('outsider'),
        isTrue,
      );
    });

    test('Duplicate membership is prevented', () {
      expect(
        makeGroup().canJoin('member-a'),
        isFalse,
      );
    });

    test('Full group cannot accept another member', () {
      expect(
        makeGroup(maxMembers: 2).canJoin('outsider'),
        isFalse,
      );
    });

    test('Existing member can leave', () {
      expect(
        makeGroup().canLeave('member-a'),
        isTrue,
      );
    });

    test('Owner cannot leave', () {
      expect(
        makeGroup().canLeave('owner'),
        isFalse,
      );
    });

    test('Non-member cannot leave', () {
      expect(
        makeGroup().canLeave('outsider'),
        isFalse,
      );
    });

    test('Owner can remove another member', () {
      expect(
        makeGroup().canRemoveMember(
          'owner',
          'member-a',
        ),
        isTrue,
      );
    });

    test('Unauthorized member removal is rejected', () {
      final group = makeGroup();

      expect(
        group.canRemoveMember(
          'member-a',
          'owner',
        ),
        isFalse,
      );

      expect(
        group.canRemoveMember(
          'owner',
          'owner',
        ),
        isFalse,
      );

      expect(
        group.canRemoveMember(
          'owner',
          'outsider',
        ),
        isFalse,
      );
    });
  });

  group('Group filtering', () {
    late List<StudyGroup> groups;

    setUp(() {
      groups = [
        makeGroup(),
        makeGroup(
          id: 'group-b',
          name: 'Web Programming Group',
          courseCode: 'CSC 6370',
          maxMembers: 2,
        ),
        makeGroup(
          id: 'group-c',
          name: 'Flutter Practice',
          memberIds: ['owner'],
        ),
      ];
    });

    test('Search is case-insensitive', () {
      final result = GroupService.filterGroups(
        groups,
        userId: 'outsider',
        search: 'WEB PROGRAMMING',
      );

      expect(result.length, 1);
      expect(result.first.id, 'group-b');
    });

    test('Course filtering works', () {
      final result = GroupService.filterGroups(
        groups,
        userId: 'outsider',
        courseCode: 'csc6360',
      );

      expect(
        result.map((group) => group.id).toList(),
        ['group-a', 'group-c'],
      );
    });

    test('My Groups returns existing memberships', () {
      final result = GroupService.filterGroups(
        groups,
        userId: 'member-a',
        myGroupsOnly: true,
      );

      expect(
        result.map((group) => group.id).toList(),
        ['group-a', 'group-b'],
      );
    });

    test('Combined filters exclude full and joined groups', () {
      final result = GroupService.filterGroups(
        groups,
        userId: 'member-a',
        courseCode: 'CSC 6360',
        availableOnly: true,
      );

      expect(result.length, 1);
      expect(result.first.id, 'group-c');
    });
  });
}
