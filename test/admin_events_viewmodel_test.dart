import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/event_rules.dart';
import 'package:JRun/viewmodels/admin_events_viewmodel.dart';
import 'package:JRun/viewmodels/admin_viewmodel.dart';

import 'admin_fakes.dart';

/// Friday 20 Nov 2026, 10:00 in Malaysia.
DateTime _now() => DateTime.utc(2026, 11, 20, 2);

void main() {
  group('AdminEventsViewModel', () {
    final open = sampleEvent(id: 'a', name: 'Open race', date: '2027-01-10');
    final closed = sampleEvent(
        id: 'b', name: 'Closed race', date: '2026-12-20', status: EventStatus.closed);
    final cancelled = sampleEvent(
        id: 'c', name: 'Cancelled race', date: '2026-12-05',
        status: EventStatus.cancelled);
    final past = sampleEvent(id: 'd', name: 'Past race', date: '2026-09-20',
        deadline: '2026-09-19');

    test('loads every event, past ones included, in the repository order',
        () async {
      final repo = FakeEventAdmin(events: [open, closed, cancelled, past]);
      final vm = AdminEventsViewModel(repository: repo, clock: _now);
      expect(vm.state, AdminEventsState.loading);
      await vm.load();
      expect(vm.state, AdminEventsState.loaded);
      expect(vm.events.map((e) => e.id), ['a', 'b', 'c', 'd']);
    });

    test('filters by the stored status', () async {
      final vm = AdminEventsViewModel(
          repository: FakeEventAdmin(events: [open, closed, cancelled, past]),
          clock: _now);
      await vm.load();
      vm.selectFilter(AdminEventFilter.open);
      expect(vm.events.map((e) => e.id), ['a', 'd']);
      vm.selectFilter(AdminEventFilter.closed);
      expect(vm.events.map((e) => e.id), ['b']);
      vm.selectFilter(AdminEventFilter.cancelled);
      expect(vm.events.map((e) => e.id), ['c']);
      vm.selectFilter(AdminEventFilter.all);
      expect(vm.events, hasLength(4));
      expect(vm.all, hasLength(4));
    });

    test('marks past events and open events whose deadline has passed', () {
      final vm = AdminEventsViewModel(repository: FakeEventAdmin(), clock: _now);
      expect(vm.todayKey, '2026-11-20');
      expect(vm.isPast(past), isTrue);
      expect(vm.isPast(open), isFalse);
      expect(vm.deadlinePassed(past), isTrue);
      expect(vm.deadlinePassed(open), isFalse, reason: 'deadline 1 Dec');
      expect(
        vm.deadlinePassed(sampleEvent(
            status: EventStatus.closed, deadline: '2026-01-01')),
        isFalse,
        reason: 'only stored-open events',
      );
    });

    test('a failed load shows the error, "Try again" loads again', () async {
      final repo = FakeEventAdmin(events: [open])
        ..listFailure = Exception('offline');
      final vm = AdminEventsViewModel(repository: repo, clock: _now);
      await vm.load();
      expect(vm.state, AdminEventsState.error);

      repo.listFailure = null;
      await vm.load();
      expect(vm.state, AdminEventsState.loaded);
      expect(vm.events.single.id, 'a');
    });

    test('refresh keeps the list when it fails', () async {
      final repo = FakeEventAdmin(events: [open]);
      final vm = AdminEventsViewModel(repository: repo, clock: _now);
      await vm.load();

      repo.events = [open, closed];
      expect(await vm.refresh(), isTrue);
      expect(vm.events, hasLength(2));

      repo.listFailure = Exception('offline');
      expect(await vm.refresh(), isFalse);
      expect(vm.state, AdminEventsState.loaded);
      expect(vm.events, hasLength(2));
    });
  });

  group('AdminViewModel', () {
    test('reads admins/{uid} once and keeps the answer', () async {
      final source = FakeAdminSource(true);
      final vm = AdminViewModel(uid: 'me', source: source);
      expect(vm.isAdmin, isFalse);
      expect(vm.checked, isFalse);
      await vm.check();
      expect(vm.isAdmin, isTrue);
      expect(vm.checked, isTrue);
      await vm.check();
      expect(source.calls, 1);
    });

    test('calls made during the read share it', () async {
      final source = FakeAdminSource(false)..gate = Completer<void>();
      final vm = AdminViewModel(uid: 'me', source: source);
      final a = vm.check();
      final b = vm.check();
      source.gate!.complete();
      await Future.wait([a, b]);
      expect(source.calls, 1);
      expect(vm.isAdmin, isFalse);
    });

    test('tells its listeners when the answer is known', () async {
      final vm = AdminViewModel(uid: 'me', source: FakeAdminSource(true));
      var notified = 0;
      vm.addListener(() => notified++);
      await vm.check();
      expect(notified, 1);
    });
  });
}
