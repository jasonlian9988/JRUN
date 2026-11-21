import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/event_rules.dart';
import 'package:JRun/repositories/event_admin_repository.dart';
import 'package:JRun/viewmodels/event_form_viewmodel.dart';

import 'admin_fakes.dart';

/// Fills every required field of a new form with valid values.
void fillValid(EventFormViewModel vm) {
  vm
    ..setName('  PJ Half Marathon ')
    ..setDescription('A flat loop through Petaling Jaya.')
    ..setDate('2026-12-13')
    ..setStateCode('SGR')
    ..setCity('Petaling Jaya')
    ..setVenue('Dataran PJ')
    ..setOrganiserName('Selangor Athletics')
    ..setOfficialUrl('https://pjhalf.my')
    ..setCategoryName(vm.categoryIds.first, 'Half Marathon')
    ..setCategoryDistance(vm.categoryIds.first, '21.1');
}

void main() {
  group('a new form', () {
    test('shows no errors before the first change, and cannot save', () async {
      final repo = FakeEventAdmin();
      final vm = EventFormViewModel(repository: repo);
      expect(vm.title, 'Add event');
      expect(vm.showErrors, isFalse);
      expect(vm.visibleErrors.count, 0);
      expect(vm.errors.isValid, isFalse);
      expect(vm.canSave, isFalse);
      expect(vm.isDirty, isFalse);

      expect(await vm.save(), EventSaveOutcome.failed);
      expect(repo.created, isEmpty);
    });

    test('shows every error after the first change', () {
      final vm = EventFormViewModel(repository: FakeEventAdmin())
        ..setName('PJ Half Marathon');
      expect(vm.showErrors, isTrue);
      expect(vm.visibleErrors.fields[EventField.city], 'City is required');
      expect(vm.visibleErrors.count, vm.errors.count);
      expect(vm.isDirty, isTrue);
    });

    test('an invalid form cannot save', () async {
      final repo = FakeEventAdmin();
      final vm = EventFormViewModel(repository: repo);
      fillValid(vm);
      vm.setCity('');
      expect(vm.canSave, isFalse);
      expect(await vm.save(), EventSaveOutcome.failed);
      expect(repo.created, isEmpty);

      vm
        ..setCity('Petaling Jaya')
        ..setRegistrationDeadline('2026-12-20'); // after the race day
      expect(vm.canSave, isFalse);
      expect(await vm.save(), EventSaveOutcome.failed);
      expect(repo.created, isEmpty);
    });

    test('a valid form creates the event under the slug of name and date',
        () async {
      final repo = FakeEventAdmin();
      final vm = EventFormViewModel(repository: repo);
      fillValid(vm);
      vm.setCategoryUrl(vm.categoryIds.first, '  ');
      final id2 = vm.addCategory();
      vm.setCategoryName(id2, '6 Hour'); // empty distance: time-based

      expect(vm.canSave, isTrue);
      expect(await vm.save(), EventSaveOutcome.saved);
      expect(repo.updated, isEmpty);
      final e = repo.created.single;
      expect(e.id, 'pj-half-marathon-2026-12-13');
      expect(e.name, 'PJ Half Marathon', reason: 'trimmed');
      expect(e.status, EventStatus.open);
      expect(e.registrationDeadline, isNull);
      expect(e.categories[0].distanceKm, 21.1);
      expect(e.categories[0].registrationUrl, isNull, reason: 'blank link');
      expect(e.categories[1].name, '6 Hour');
      expect(e.categories[1].distanceKm, isNull);
      expect(vm.isDirty, isFalse, reason: 'nothing is unsaved after a save');
      expect(vm.saveError, isNull);
    });

    test('a duplicate id is rejected by the repository, the form stays',
        () async {
      final repo = FakeEventAdmin()
        ..failWith = const EventSaveException(EventSaveFailure.alreadyExists);
      final vm = EventFormViewModel(repository: repo);
      fillValid(vm);
      expect(await vm.save(), EventSaveOutcome.failed);
      expect(vm.saveError, EventFormViewModel.duplicateMessage);
      expect(vm.isDirty, isTrue);
      expect(vm.saving, isFalse);
    });

    test('the same name and date as a loaded event is a duplicate, even with '
        'another id (seeded events have no date in their id)', () async {
      final repo = FakeEventAdmin();
      final vm = EventFormViewModel(
        repository: repo,
        existing: [
          sampleEvent(
              id: 'pj-half-marathon', name: 'pj half marathon', date: '2026-12-13'),
        ],
      );
      fillValid(vm);
      expect(await vm.save(), EventSaveOutcome.failed);
      expect(vm.saveError, EventFormViewModel.duplicateMessage);
      expect(repo.created, isEmpty, reason: 'nothing was sent');

      vm.setDate('2026-12-14'); // another day is another event
      expect(vm.saveError, isNull, reason: 'a change clears the message');
      expect(await vm.save(), EventSaveOutcome.saved);
      expect(repo.created.single.id, 'pj-half-marathon-2026-12-14');
    });
  });

  group('saving fails', () {
    test('a save that never finishes becomes "not saved"', () async {
      final repo = FakeEventAdmin()..hang = true;
      final vm = EventFormViewModel(
          repository: repo, saveTimeout: const Duration(milliseconds: 50));
      fillValid(vm);
      expect(await vm.save(), EventSaveOutcome.failed);
      expect(vm.saveError, 'No connection, event was not saved');
      expect(vm.saving, isFalse);
      expect(vm.canSave, isTrue, reason: 'the admin can try again');
      expect(vm.isDirty, isTrue);
    });

    test('each failure has its message', () async {
      final cases = {
        EventSaveFailure.offline: EventFormViewModel.offlineMessage,
        EventSaveFailure.notFound: EventFormViewModel.notFoundMessage,
        EventSaveFailure.unknown: EventFormViewModel.unknownMessage,
      };
      for (final MapEntry(key: failure, value: message) in cases.entries) {
        final vm = EventFormViewModel(
            repository: FakeEventAdmin()..failWith = EventSaveException(failure));
        fillValid(vm);
        expect(await vm.save(), EventSaveOutcome.failed, reason: '$failure');
        expect(vm.saveError, message, reason: '$failure');
      }

      final other = EventFormViewModel(
          repository: FakeEventAdmin()..failWith = StateError('boom'));
      fillValid(other);
      expect(await other.save(), EventSaveOutcome.failed);
      expect(other.saveError, EventFormViewModel.unknownMessage);
    });

    test('permission denied is reported as its own outcome', () async {
      final vm = EventFormViewModel(
        repository: FakeEventAdmin()
          ..failWith =
              const EventSaveException(EventSaveFailure.permissionDenied),
      );
      fillValid(vm);
      expect(await vm.save(), EventSaveOutcome.permissionDenied);
      expect(vm.saveError, EventFormViewModel.permissionMessage);
    });

    test('while saving: no second save and no changes', () async {
      final gate = Completer<void>();
      final repo = FakeEventAdmin()..gate = gate;
      final vm = EventFormViewModel(repository: repo);
      fillValid(vm);

      final first = vm.save();
      expect(vm.saving, isTrue);
      expect(vm.canSave, isFalse);
      expect(await vm.save(), EventSaveOutcome.failed);
      vm.setName('Changed while saving');
      expect(vm.input.name, '  PJ Half Marathon ');

      gate.complete();
      expect(await first, EventSaveOutcome.saved);
      expect(repo.created, hasLength(1));
    });
  });

  group('editing an event', () {
    test('starts with its values, keeps its id and calls update', () async {
      final repo = FakeEventAdmin();
      final event = sampleEvent();
      final vm =
          EventFormViewModel(repository: repo, editing: event, existing: [event]);
      expect(vm.title, 'Edit event');
      expect(vm.showErrors, isTrue);
      expect(vm.errors.isValid, isTrue);
      expect(vm.isDirty, isFalse);
      expect(vm.input.categories[0].distance, '42.195');
      expect(vm.input.categories[1].distance, '', reason: 'time-based');

      vm.setName('KL Marathon 2026'); // its own entry is not a duplicate
      expect(await vm.save(), EventSaveOutcome.saved);
      expect(repo.created, isEmpty);
      final saved = repo.updated.single;
      expect(saved.id, 'kl-marathon', reason: 'the slug is kept');
      expect(saved.name, 'KL Marathon 2026');
      expect(saved.categories[1].distanceKm, isNull);
    });

    test('clearing the deadline saves the event without one', () async {
      final repo = FakeEventAdmin();
      final vm = EventFormViewModel(repository: repo, editing: sampleEvent());
      vm.setRegistrationDeadline(null);
      expect(vm.isDirty, isTrue);
      expect(await vm.save(), EventSaveOutcome.saved);
      expect(repo.updated.single.registrationDeadline, isNull);
    });

    test('renaming into another loaded event of the same day is a duplicate',
        () async {
      final repo = FakeEventAdmin();
      final other = sampleEvent(id: 'penang-run', name: 'Penang Run');
      final vm = EventFormViewModel(
          repository: repo, editing: sampleEvent(), existing: [other]);
      vm.setName('PENANG RUN');
      expect(await vm.save(), EventSaveOutcome.failed);
      expect(vm.saveError, EventFormViewModel.duplicateMessage);
      expect(repo.updated, isEmpty);
    });

    test('stored values that break a rule show their errors at once', () {
      final vm = EventFormViewModel(
        repository: FakeEventAdmin(),
        editing: sampleEvent(officialUrl: 'http://old.example.com'),
      );
      expect(vm.isDirty, isFalse);
      expect(vm.visibleErrors.fields[EventField.officialUrl],
          'Enter a valid https:// link');
      expect(vm.canSave, isFalse);
    });
  });

  group('image link', () {
    const seededImage = 'https://cdn.example.com/banner/kl.jfif';

    test('a new event saves the trimmed link, or none when it is blank',
        () async {
      final repo = FakeEventAdmin();
      final vm = EventFormViewModel(repository: repo);
      fillValid(vm);
      expect(vm.previewImageUrl, isNull);
      vm.setImageUrl('  https://img.example.com/pj.jpg ');
      expect(vm.previewImageUrl, 'https://img.example.com/pj.jpg');
      expect(await vm.save(), EventSaveOutcome.saved);
      expect(repo.created.single.imageUrl, 'https://img.example.com/pj.jpg');

      final blank = EventFormViewModel(repository: repo);
      fillValid(blank);
      blank
        ..setDate('2026-12-20')
        ..setImageUrl('   ');
      expect(await blank.save(), EventSaveOutcome.saved);
      expect(repo.created.last.imageUrl, isNull);
    });

    test('editing keeps the stored link, and clearing it removes it',
        () async {
      final repo = FakeEventAdmin();
      final vm = EventFormViewModel(
          repository: repo, editing: sampleEvent(imageUrl: seededImage));
      expect(vm.input.imageUrl, seededImage);
      expect(vm.previewImageUrl, seededImage);
      expect(vm.isDirty, isFalse);

      vm.setCity('Shah Alam');
      expect(await vm.save(), EventSaveOutcome.saved);
      expect(repo.updated.last.imageUrl, seededImage, reason: 'kept');

      vm.setImageUrl('');
      expect(vm.isDirty, isTrue);
      expect(await vm.save(), EventSaveOutcome.saved);
      expect(repo.updated.last.imageUrl, isNull, reason: 'removed');
    });

    test('a link that is not https blocks saving and is not previewed', () {
      final vm = EventFormViewModel(repository: FakeEventAdmin());
      fillValid(vm);
      vm.setImageUrl('http://img.example.com/pj.jpg');
      expect(vm.errors.fields[EventField.imageUrl],
          'Enter a valid https:// link');
      expect(vm.canSave, isFalse);
      expect(vm.previewImageUrl, isNull);

      vm.setImageUrl('https://'); // half typed
      expect(vm.previewImageUrl, isNull);
    });
  });

  group('cancel confirmation', () {
    test('is needed only when the status changes to Cancelled', () {
      final add = EventFormViewModel(repository: FakeEventAdmin());
      expect(add.needsCancelConfirmation, isFalse);
      add.setStatus(EventStatus.cancelled);
      expect(add.needsCancelConfirmation, isTrue);

      final open = EventFormViewModel(
          repository: FakeEventAdmin(), editing: sampleEvent());
      expect(open.needsCancelConfirmation, isFalse);
      open.setStatus(EventStatus.closed);
      expect(open.needsCancelConfirmation, isFalse);
      open.setStatus(EventStatus.cancelled);
      expect(open.needsCancelConfirmation, isTrue);

      final cancelled = EventFormViewModel(
        repository: FakeEventAdmin(),
        editing: sampleEvent(status: EventStatus.cancelled),
      );
      expect(cancelled.needsCancelConfirmation, isFalse,
          reason: 'already cancelled');
      cancelled.setName('Renamed');
      expect(cancelled.needsCancelConfirmation, isFalse);
    });
  });

  group('categories', () {
    test('rows keep their ids when one is removed', () {
      final vm = EventFormViewModel(repository: FakeEventAdmin());
      final first = vm.categoryIds.single;
      final second = vm.addCategory();
      final third = vm.addCategory();
      vm
        ..setCategoryName(first, 'A')
        ..setCategoryName(second, 'B')
        ..setCategoryName(third, 'C')
        ..removeCategory(second);
      expect(vm.categoryIds, [first, third]);
      expect(vm.input.categories.map((c) => c.name), ['A', 'C']);
      vm.setCategoryName(third, 'C2');
      expect(vm.input.categories.map((c) => c.name), ['A', 'C2']);
    });

    test('removing the last one asks for one', () {
      final vm = EventFormViewModel(repository: FakeEventAdmin());
      fillValid(vm);
      vm.removeCategory(vm.categoryIds.single);
      expect(vm.errors.fields[EventField.categories],
          'Add at least one category');
      expect(vm.canSave, isFalse);
    });
  });
}
