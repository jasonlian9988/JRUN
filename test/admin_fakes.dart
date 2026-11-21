import 'dart:async';

import 'package:JRun/domain/event_rules.dart';
import 'package:JRun/models/running_event.dart';
import 'package:JRun/repositories/admin_repository.dart';
import 'package:JRun/repositories/event_admin_repository.dart';

/// Hand-written fake of the admin event repository (no Firebase).
class FakeEventAdmin implements EventAdminSource {
  FakeEventAdmin({List<RunningEvent>? events}) : events = events ?? [];

  List<RunningEvent> events;
  final created = <RunningEvent>[];
  final updated = <RunningEvent>[];
  int listCalls = 0;

  /// Thrown by the next save (and every one after it) when set.
  Object? failWith;

  /// Thrown by allEvents when set.
  Object? listFailure;

  /// A save waits for this when set.
  Completer<void>? gate;

  /// A save never finishes when true.
  bool hang = false;

  @override
  Future<List<RunningEvent>> allEvents({int limit = 200}) async {
    listCalls++;
    if (listFailure != null) throw listFailure!;
    return events;
  }

  Future<void> _save(RunningEvent e, List<RunningEvent> into) async {
    if (hang) return Completer<void>().future;
    if (gate != null) await gate!.future;
    if (failWith != null) throw failWith!;
    into.add(e);
  }

  @override
  Future<void> create(RunningEvent event) => _save(event, created);

  @override
  Future<void> update(RunningEvent event) => _save(event, updated);
}

class FakeAdminSource implements AdminSource {
  FakeAdminSource(this.answer);

  bool answer;
  int calls = 0;
  Completer<void>? gate;

  @override
  Future<bool> isAdmin(String uid) async {
    calls++;
    if (gate != null) await gate!.future;
    return answer;
  }
}

RunningEvent sampleEvent({
  String id = 'kl-marathon',
  String name = 'KL Marathon',
  String date = '2026-12-13',
  String? deadline = '2026-12-01',
  EventStatus status = EventStatus.open,
  String stateCode = 'KUL',
  String officialUrl = 'https://klmarathon.my',
  String? imageUrl,
  List<EventCategory> categories = const [
    EventCategory(
        name: 'Full Marathon',
        distanceKm: 42.195,
        registrationUrl: 'https://klmarathon.my/register'),
    EventCategory(name: '6 Hour'),
  ],
}) =>
    RunningEvent(
      id: id,
      name: name,
      description: 'A big city race.',
      date: date,
      registrationDeadline: deadline,
      stateCode: stateCode,
      city: 'Kuala Lumpur',
      venue: 'Dataran Merdeka',
      organiserName: 'KL Runners',
      officialUrl: officialUrl,
      imageUrl: imageUrl,
      status: status,
      categories: categories,
    );
