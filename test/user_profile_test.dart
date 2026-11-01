import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/models/user_profile.dart';
import 'package:JRun/viewmodels/profile_store.dart';

UserProfile parse(Map<String, dynamic> extra) =>
    UserProfile.fromMap('u1', {'displayName': 'Jason', ...extra});

void main() {
  group('UserProfile.weeklyGoalKm from Firestore', () {
    test('missing field means no goal', () {
      expect(parse({}).weeklyGoalKm, isNull);
    });

    test('int becomes double', () {
      final g = parse({'weeklyGoalKm': 20}).weeklyGoalKm;
      expect(g, 20.0);
      expect(g, isA<double>());
    });

    test('double is kept', () {
      expect(parse({'weeklyGoalKm': 12.5}).weeklyGoalKm, 12.5);
    });

    test('a string is ignored', () {
      expect(parse({'weeklyGoalKm': '20'}).weeklyGoalKm, isNull);
    });

    test('0, negative and above 200 are ignored', () {
      expect(parse({'weeklyGoalKm': 0}).weeklyGoalKm, isNull);
      expect(parse({'weeklyGoalKm': -3}).weeklyGoalKm, isNull);
      expect(parse({'weeklyGoalKm': 500}).weeklyGoalKm, isNull);
    });

    test('200 is the largest accepted value', () {
      expect(parse({'weeklyGoalKm': 200}).weeklyGoalKm, 200.0);
    });
  });

  group('UserProfile.toMap', () {
    test('writes the goal when set', () {
      const p = UserProfile(uid: 'u1', displayName: 'J', weeklyGoalKm: 15.5);
      expect(p.toMap()['weeklyGoalKm'], 15.5);
    });

    test('clearing the goal deletes the field instead of writing null', () {
      const p = UserProfile(uid: 'u1', displayName: 'J');
      final map = p.toMap();
      expect(map.containsKey('weeklyGoalKm'), isTrue);
      expect(map['weeklyGoalKm'], isA<FieldValue>());
    });
  });

  test('ProfileStore.addRun keeps the weekly goal', () {
    final store = ProfileStore(
        const UserProfile(uid: 'u1', displayName: 'J', weeklyGoalKm: 20));
    store.addRun(5);
    expect(store.profile.weeklyGoalKm, 20);
    expect(store.profile.runCount, 1);
    expect(store.profile.totalDistanceKm, 5);
  });
}
