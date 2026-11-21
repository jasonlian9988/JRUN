import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:JRun/domain/event_rules.dart';
import 'package:JRun/repositories/event_admin_repository.dart';
import 'package:JRun/viewmodels/admin_events_viewmodel.dart';
import 'package:JRun/viewmodels/event_form_viewmodel.dart';
import 'package:JRun/views/admin/admin_widgets.dart';
import 'package:JRun/views/admin/event_form_screen.dart';
import 'package:JRun/views/admin/manage_events_screen.dart';
import 'package:JRun/views/events/event_widgets.dart';
import 'package:JRun/views/profile/profile_page.dart';

import 'admin_fakes.dart';

/// Friday 20 Nov 2026, 10:00 in Malaysia.
DateTime _now() => DateTime.utc(2026, 11, 20, 2);

/// A tall screen, so every part of the long form is built.
void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// Route transitions: pump past them without pumpAndSettle.
Future<void> _settleRoute(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// A home page with an "open" button that pushes the form, so the form has a
/// route to pop back to.
Future<void> _openForm(WidgetTester tester, EventFormViewModel vm) async {
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => ChangeNotifierProvider<EventFormViewModel>.value(
                value: vm,
                child: const EventFormScreen(),
              ),
            )),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await _settleRoute(tester);
}

ElevatedButton _saveButton(WidgetTester tester) => tester.widget<ElevatedButton>(
    find.ancestor(of: find.text('Save event'), matching: find.byType(ElevatedButton)));

void main() {
  group('Profile action list', () {
    Widget list({VoidCallback? onManageEvents}) => MaterialApp(
          home: Scaffold(
            body: ProfileActionList(
              onHistory: () {},
              onEdit: () {},
              onReset: () {},
              onManageEvents: onManageEvents,
            ),
          ),
        );

    testWidgets('a runner sees no admin row', (tester) async {
      await tester.pumpWidget(list());
      expect(find.text('Run history'), findsOne);
      expect(find.text('Manage events'), findsNothing);
      expect(find.text('Admin'), findsNothing);
    });

    testWidgets('an admin sees "Manage events" with an Admin chip',
        (tester) async {
      var opened = 0;
      await tester.pumpWidget(list(onManageEvents: () => opened++));
      expect(find.text('Manage events'), findsOne);
      expect(find.text('Admin'), findsOne);
      await tester.tap(find.text('Manage events'));
      expect(opened, 1);
    });
  });

  group('Manage events screen', () {
    Future<AdminEventsViewModel> pumpList(
        WidgetTester tester, FakeEventAdmin repo) async {
      final vm = AdminEventsViewModel(repository: repo, clock: _now);
      addTearDown(vm.dispose);
      await tester.pumpWidget(MaterialApp(
        home: ChangeNotifierProvider<AdminEventsViewModel>.value(
          value: vm,
          child: const ManageEventsScreen(),
        ),
      ));
      await vm.load();
      await tester.pump();
      return vm;
    }

    testWidgets('lists every event with status, Past label and categories',
        (tester) async {
      _tallScreen(tester);
      await pumpList(
        tester,
        FakeEventAdmin(events: [
          sampleEvent(id: 'a', name: 'KL Marathon'),
          sampleEvent(
              id: 'b',
              name: 'Old Trail Run',
              date: '2026-09-20',
              deadline: null,
              status: EventStatus.cancelled),
        ]),
      );
      expect(find.text('Manage events'), findsOne);
      expect(find.text('Add event'), findsOne);
      expect(find.text('KL Marathon'), findsOne);
      expect(find.text('Old Trail Run'), findsOne);
      expect(find.text('Past'), findsOne);
      expect(find.text('Categories: 42.2 km + timed'), findsNWidgets(2));
      expect(find.byTooltip('Edit event'), findsNWidgets(2));
      // No delete anywhere.
      expect(find.byIcon(Icons.delete_outline), findsNothing);
    });

    testWidgets('on a phone the title is drawn at full size', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await pumpList(tester, FakeEventAdmin(events: [sampleEvent()]));

      final title = find.text('Manage events');
      // On screen (any scaling applied) the same height as laid out.
      expect(tester.getRect(title).height, tester.getSize(title).height);
      expect(find.text('Add event'), findsOne);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a filter chip shows one status only', (tester) async {
      _tallScreen(tester);
      await pumpList(
        tester,
        FakeEventAdmin(events: [
          sampleEvent(id: 'a', name: 'KL Marathon'),
          sampleEvent(id: 'b', name: 'Cancelled Run', status: EventStatus.cancelled),
        ]),
      );
      await tester.tap(find.widgetWithText(GestureDetector, 'Cancelled').first);
      await tester.pump();
      expect(find.text('KL Marathon'), findsNothing);
      expect(find.text('Cancelled Run'), findsOne);
    });

    testWidgets('empty state', (tester) async {
      await pumpList(tester, FakeEventAdmin());
      expect(find.text('No events yet'), findsOne);
      expect(find.text('Create your first event'), findsOne);
    });

    testWidgets('error state with "Try again"', (tester) async {
      final repo = FakeEventAdmin(events: [sampleEvent()])
        ..listFailure = Exception('offline');
      await pumpList(tester, repo);
      expect(find.text("Couldn't load events"), findsOne);

      repo.listFailure = null;
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump();
      expect(find.text('KL Marathon'), findsOne);
    });
  });

  group('Event form screen', () {
    testWidgets('a new form: no banner and Save disabled until it is valid',
        (tester) async {
      _tallScreen(tester);
      final vm = EventFormViewModel(repository: FakeEventAdmin());
      await _openForm(tester, vm);

      expect(find.text('Add event'), findsOne);
      expect(find.textContaining('need attention'), findsNothing);
      expect(find.text('Fill in every field marked * to save.'), findsOne);
      expect(_saveButton(tester).onPressed, isNull);

      await tester.enterText(
          find.widgetWithText(TextField, 'e.g. PJ Half Marathon'), 'PJ Run');
      await tester.pump();
      expect(find.text('${vm.errors.count} items need attention'), findsOne);
      expect(find.text('City is required'), findsOne);
      expect(find.text('Event name is required'), findsNothing);
      expect(_saveButton(tester).onPressed, isNull);
    });

    testWidgets('back with unsaved changes asks first', (tester) async {
      _tallScreen(tester);
      final vm = EventFormViewModel(
          repository: FakeEventAdmin(), editing: sampleEvent());
      await _openForm(tester, vm);
      expect(find.text('Edit event'), findsOne);

      // No changes: back leaves at once.
      await tester.tap(find.byTooltip('Back'));
      await _settleRoute(tester);
      expect(find.text('Edit event'), findsNothing);

      await tester.tap(find.text('open'));
      await _settleRoute(tester);
      vm.setCity('Shah Alam');
      await tester.pump();
      await tester.tap(find.byTooltip('Back'));
      await _settleRoute(tester);
      expect(find.text('Discard changes?'), findsOne);

      await tester.tap(find.text('Keep editing'));
      await _settleRoute(tester);
      expect(find.text('Edit event'), findsOne);

      await tester.tap(find.byTooltip('Back'));
      await _settleRoute(tester);
      await tester.tap(find.text('Discard'));
      await _settleRoute(tester);
      expect(find.text('Edit event'), findsNothing);
    });

    testWidgets('switching to Cancelled asks before saving', (tester) async {
      _tallScreen(tester);
      final repo = FakeEventAdmin();
      final vm = EventFormViewModel(repository: repo, editing: sampleEvent());
      await _openForm(tester, vm);

      await tester.tap(find.text('Cancelled'));
      await tester.pump();
      await tester.tap(find.text('Save event'));
      await _settleRoute(tester);
      expect(find.text('Mark this event as Cancelled?'), findsOne);
      expect(find.text('Runners will still see it, marked as cancelled.'),
          findsOne);

      await tester.tap(find.text('Keep event'));
      await _settleRoute(tester);
      expect(repo.updated, isEmpty);
      expect(find.text('Edit event'), findsOne);

      await tester.tap(find.text('Save event'));
      await _settleRoute(tester);
      await tester.tap(find.text('Mark as cancelled'));
      await _settleRoute(tester);
      expect(repo.updated.single.status, EventStatus.cancelled);
      expect(find.text('Edit event'), findsNothing, reason: 'popped after save');
    });

    testWidgets('no connection: the message is shown and the form stays',
        (tester) async {
      _tallScreen(tester);
      final repo = FakeEventAdmin()
        ..failWith = const EventSaveException(EventSaveFailure.offline);
      final vm = EventFormViewModel(repository: repo, editing: sampleEvent());
      await _openForm(tester, vm);

      vm.setCity('Shah Alam');
      await tester.pump();
      await tester.tap(find.text('Save event'));
      await tester.pump();
      await tester.pump();
      expect(find.text('No connection, event was not saved'), findsOne);
      expect(find.text('Edit event'), findsOne);
    });

    testWidgets('a removed category row disappears and keeps the others',
        (tester) async {
      _tallScreen(tester);
      final vm = EventFormViewModel(
          repository: FakeEventAdmin(), editing: sampleEvent());
      await _openForm(tester, vm);
      expect(find.text('Category 2'), findsOne);

      await tester.tap(find.byTooltip('Remove category 1'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Category 2'), findsNothing);
      expect(vm.input.categories.single.name, '6 Hour');
      expect(find.widgetWithText(TextField, '6 Hour'), findsOne);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an image link shows a preview once it is a valid https link',
        (tester) async {
      _tallScreen(tester);
      final vm = EventFormViewModel(
          repository: FakeEventAdmin(), editing: sampleEvent());
      await _openForm(tester, vm);
      expect(find.text('Image link (optional)'), findsOne);
      expect(find.byType(EventImageBanner), findsNothing);

      final field = find.ancestor(
        of: find.text('Image link (optional)'),
        matching: find.byType(AdminTextField),
      );
      final input = find.descendant(of: field, matching: find.byType(TextField));

      await tester.enterText(input, 'https://');
      await tester.pump();
      expect(find.byType(EventImageBanner), findsNothing, reason: 'half typed');
      expect(find.text('Enter a valid https:// link'), findsOne);

      await tester.enterText(input, 'https://img.example.com/pj.jpg');
      await tester.pump();
      await tester.pump();
      expect(find.byType(EventImageBanner), findsOne);
      expect(find.text('Enter a valid https:// link'), findsNothing);
      // The test environment cannot load the image: the banner shows its
      // placeholder instead of throwing.
      expect(tester.takeException(), isNull);
    });
  });
}
