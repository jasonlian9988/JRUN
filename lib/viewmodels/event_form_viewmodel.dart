import 'dart:async';

import 'package:flutter/foundation.dart';
import '../domain/event_rules.dart';
import '../models/running_event.dart';
import '../repositories/event_admin_repository.dart';

/// What happened when the admin tapped "Save event".
enum EventSaveOutcome {
  /// Written to Firestore.
  saved,

  /// Not written; [EventFormViewModel.saveError] says why.
  failed,

  /// Not written because the Firestore rules refused it.
  permissionDenied,
}

/// State of the add / edit event form: the values, their errors and saving.
///
/// The rules are the pure functions in domain/event_rules.dart. A new event
/// gets the id `eventSlug(name, date)`; an edited event keeps its id.
class EventFormViewModel extends ChangeNotifier {
  EventFormViewModel({
    required EventAdminSource repository,
    this.editing,
    this.existing = const [],
    this.saveTimeout = const Duration(seconds: 10),
  }) : _repo = repository {
    final e = editing;
    _initial = e == null ? const EventFormInput() : _inputOf(e);
    _input = _initial;
    _categoryIds = [for (var i = 0; i < _input.categories.length; i++) i];
    _nextCategoryId = _categoryIds.length;
  }

  static const offlineMessage = 'No connection, event was not saved';
  static const duplicateMessage =
      'An event with the same name and date already exists';
  static const permissionMessage =
      'This account is not allowed to change events.';
  static const notFoundMessage = 'This event no longer exists.';
  static const unknownMessage = 'Could not save the event. Try again.';

  final EventAdminSource _repo;

  /// The event being edited; null when a new event is added.
  final RunningEvent? editing;

  /// The events already loaded in the list, to find a duplicate name + date.
  final List<RunningEvent> existing;

  /// Last resort if Firestore never answers. Longer than the transaction's
  /// own timeout (EventAdminRepository.saveTimeout), which normally ends a
  /// save without a connection first.
  final Duration saveTimeout;

  late EventFormInput _initial;
  late EventFormInput _input;
  late List<int> _categoryIds;
  late int _nextCategoryId;
  EventFormErrors? _errors;
  bool _touched = false;
  bool _saving = false;
  String? _saveError;
  bool _disposed = false;

  bool get isEditing => editing != null;
  String get title => isEditing ? 'Edit event' : 'Add event';

  EventFormInput get input => _input;

  /// Stable ids of the category rows, in order (keys for the widgets).
  List<int> get categoryIds => List.unmodifiable(_categoryIds);

  /// Every problem of the current values.
  EventFormErrors get errors => _errors ??= validateEventForm(_input);

  /// Errors are shown once the admin has changed something, and at once when
  /// an existing event is edited. A new, untouched form shows none.
  bool get showErrors => isEditing || _touched;

  /// The errors the form shows (empty while [showErrors] is false).
  EventFormErrors get visibleErrors =>
      showErrors ? errors : const EventFormErrors();

  bool get saving => _saving;
  String? get saveError => _saveError;

  bool get canSave => errors.isValid && !_saving;

  /// The values differ from the ones the form started with.
  bool get isDirty => _input != _initial;

  /// Saving now would turn the event into a cancelled one.
  bool get needsCancelConfirmation =>
      _input.status == EventStatus.cancelled &&
      _initial.status != EventStatus.cancelled;

  // --- Changes ------------------------------------------------------------

  void setName(String v) => _change(_input.copyWith(name: v));
  void setDescription(String v) => _change(_input.copyWith(description: v));
  void setDate(String key) => _change(_input.copyWith(date: key));

  /// Null removes the deadline.
  void setRegistrationDeadline(String? key) => _change(key == null
      ? _input.copyWith(clearDeadline: true)
      : _input.copyWith(registrationDeadline: key));

  void setStateCode(String? code) =>
      _change(_input.copyWith(stateCode: code));
  void setCity(String v) => _change(_input.copyWith(city: v));
  void setVenue(String v) => _change(_input.copyWith(venue: v));
  void setOrganiserName(String v) =>
      _change(_input.copyWith(organiserName: v));
  void setOfficialUrl(String v) => _change(_input.copyWith(officialUrl: v));
  void setImageUrl(String v) => _change(_input.copyWith(imageUrl: v));
  void setStatus(EventStatus s) => _change(_input.copyWith(status: s));

  /// The image link to preview, or null while it is empty or not a valid
  /// https link (nothing is loaded for half-typed text).
  String? get previewImageUrl {
    final url = _input.imageUrl.trim();
    return url.isNotEmpty && isHttpsUrl(url) ? url : null;
  }

  void setCategoryName(int id, String v) =>
      _changeCategory(id, (c) => c.copyWith(name: v));
  void setCategoryDistance(int id, String v) =>
      _changeCategory(id, (c) => c.copyWith(distance: v));
  void setCategoryUrl(int id, String v) =>
      _changeCategory(id, (c) => c.copyWith(registrationUrl: v));

  /// Adds an empty category at the end and returns its id.
  int addCategory() {
    final id = _nextCategoryId++;
    _categoryIds = [..._categoryIds, id];
    _change(_input.copyWith(
        categories: [..._input.categories, const EventCategoryInput()]));
    return id;
  }

  void removeCategory(int id) {
    final i = _categoryIds.indexOf(id);
    if (i < 0) return;
    _categoryIds = [..._categoryIds]..removeAt(i);
    _change(_input.copyWith(
        categories: [..._input.categories]..removeAt(i)));
  }

  void _changeCategory(
      int id, EventCategoryInput Function(EventCategoryInput) update) {
    final i = _categoryIds.indexOf(id);
    if (i < 0) return;
    final categories = [..._input.categories];
    categories[i] = update(categories[i]);
    _change(_input.copyWith(categories: categories));
  }

  void _change(EventFormInput next) {
    if (_saving) return;
    _input = next;
    _errors = null;
    _touched = true;
    _saveError = null;
    _notify();
  }

  // --- Saving -------------------------------------------------------------

  /// The event as it will be written (trimmed texts, parsed distances).
  /// Only meaningful while the form is valid.
  RunningEvent buildEvent() {
    final i = _input;
    final date = i.date ?? '';
    return RunningEvent(
      id: editing?.id ?? eventSlug(i.name.trim(), date),
      name: i.name.trim(),
      description: i.description.trim(),
      date: date,
      registrationDeadline: i.registrationDeadline,
      stateCode: i.stateCode ?? '',
      city: i.city.trim(),
      venue: i.venue.trim(),
      organiserName: i.organiserName.trim(),
      officialUrl: i.officialUrl.trim(),
      status: i.status,
      imageUrl: i.imageUrl.trim().isEmpty ? null : i.imageUrl.trim(),
      categories: [
        for (final c in i.categories)
          EventCategory(
            name: c.name.trim(),
            distanceKm: parseCategoryDistance(c.distance).km,
            registrationUrl:
                c.registrationUrl.trim().isEmpty ? null : c.registrationUrl.trim(),
          ),
      ],
    );
  }

  /// Writes the event. Does nothing (returns [EventSaveOutcome.failed]) while
  /// the form is invalid or a save is running. The caller asks for the
  /// "Mark as cancelled" confirmation first ([needsCancelConfirmation]).
  Future<EventSaveOutcome> save() async {
    if (!canSave) return EventSaveOutcome.failed;
    final event = buildEvent();

    final duplicate = existing.any((e) =>
        e.id != editing?.id && isSameEvent(e.name, e.date, event.name, event.date));
    if (duplicate) {
      _saveError = duplicateMessage;
      _notify();
      return EventSaveOutcome.failed;
    }

    _saving = true;
    _saveError = null;
    _notify();

    var outcome = EventSaveOutcome.failed;
    try {
      final write = isEditing ? _repo.update(event) : _repo.create(event);
      await write.timeout(saveTimeout);
      _initial = _input; // saved: nothing is unsaved any more
      outcome = EventSaveOutcome.saved;
    } on TimeoutException {
      _saveError = offlineMessage;
    } on EventSaveException catch (e) {
      _saveError = switch (e.failure) {
        EventSaveFailure.offline => offlineMessage,
        EventSaveFailure.alreadyExists => duplicateMessage,
        EventSaveFailure.permissionDenied => permissionMessage,
        EventSaveFailure.notFound => notFoundMessage,
        EventSaveFailure.unknown => unknownMessage,
      };
      if (e.failure == EventSaveFailure.permissionDenied) {
        outcome = EventSaveOutcome.permissionDenied;
      }
    } catch (_) {
      _saveError = unknownMessage;
    }
    _saving = false;
    _notify();
    return outcome;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// The form values of an existing event.
EventFormInput _inputOf(RunningEvent e) => EventFormInput(
      name: e.name,
      description: e.description,
      date: e.date.isEmpty ? null : e.date,
      registrationDeadline: e.registrationDeadline,
      stateCode: e.stateCode.isEmpty ? null : e.stateCode,
      city: e.city,
      venue: e.venue,
      organiserName: e.organiserName,
      officialUrl: e.officialUrl,
      imageUrl: e.imageUrl ?? '',
      status: e.status,
      categories: [
        for (final c in e.categories)
          EventCategoryInput(
            name: c.name,
            distance: _distanceText(c.distanceKm),
            registrationUrl: c.registrationUrl ?? '',
          ),
      ],
    );

/// 10.0 -> "10", 21.0975 -> "21.0975", null -> "".
String _distanceText(double? km) {
  if (km == null) return '';
  return km == km.roundToDouble() ? km.toInt().toString() : km.toString();
}
