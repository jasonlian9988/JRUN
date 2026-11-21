import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../domain/event_rules.dart';
import '../../domain/malaysia_states.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/event_format.dart';
import '../../viewmodels/event_form_viewmodel.dart';
import '../../widgets/auth_widgets.dart';
import '../events/event_widgets.dart';
import 'admin_widgets.dart';

/// Add / edit one event. Pops `true` after a successful save.
///
/// The values, the rules and saving live in [EventFormViewModel]; this widget
/// only owns the text controllers and the dialogs.
class EventFormScreen extends StatefulWidget {
  const EventFormScreen({super.key});

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _CategoryControllers {
  _CategoryControllers(EventCategoryInput c)
      : name = TextEditingController(text: c.name),
        distance = TextEditingController(text: c.distance),
        url = TextEditingController(text: c.registrationUrl);

  final TextEditingController name;
  final TextEditingController distance;
  final TextEditingController url;

  void dispose() {
    name.dispose();
    distance.dispose();
    url.dispose();
  }
}

class _EventFormScreenState extends State<EventFormScreen> {
  late final EventFormViewModel _vm;
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _city;
  late final TextEditingController _venue;
  late final TextEditingController _organiser;
  late final TextEditingController _officialUrl;
  late final TextEditingController _imageUrl;
  final Map<int, _CategoryControllers> _categories = {};

  @override
  void initState() {
    super.initState();
    _vm = context.read<EventFormViewModel>();
    final i = _vm.input;
    _name = TextEditingController(text: i.name);
    _description = TextEditingController(text: i.description);
    _city = TextEditingController(text: i.city);
    _venue = TextEditingController(text: i.venue);
    _organiser = TextEditingController(text: i.organiserName);
    _officialUrl = TextEditingController(text: i.officialUrl);
    _imageUrl = TextEditingController(text: i.imageUrl);
    final ids = _vm.categoryIds;
    for (var k = 0; k < ids.length; k++) {
      _categories[ids[k]] = _CategoryControllers(i.categories[k]);
    }
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _description,
      _city,
      _venue,
      _organiser,
      _officialUrl,
      _imageUrl,
    ]) {
      c.dispose();
    }
    for (final c in _categories.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _addCategory() {
    final id = _vm.addCategory();
    _categories[id] = _CategoryControllers(const EventCategoryInput());
  }

  void _removeCategory(int id) {
    _vm.removeCategory(id);
    final removed = _categories.remove(id);
    // The row's text fields still use these until the next frame removes them.
    if (removed != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
    }
  }

  Future<void> _pickDate({required bool deadline}) async {
    final current = parseDateKey(
        deadline ? _vm.input.registrationDeadline : _vm.input.date);
    final first = DateTime(2020);
    final last = DateTime(2035, 12, 31);
    var initial = current == null
        ? DateTime.now()
        : DateTime(current.year, current.month, current.day);
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      helpText: deadline ? 'Registration deadline' : 'Event date',
    );
    if (picked == null) return;
    final key = dateKeyOfDay(picked);
    deadline ? _vm.setRegistrationDeadline(key) : _vm.setDate(key);
  }

  /// Back button / gesture: leave at once without changes, else ask.
  Future<void> _leave() async {
    if (_vm.saving) return;
    if (!_vm.isDirty) {
      Navigator.of(context).pop(false);
      return;
    }
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('Your changes to this event will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.of(context).pop(false);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (_vm.needsCancelConfirmation) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Mark this event as Cancelled?'),
          content: const Text('Runners will still see it, marked as cancelled.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Keep event'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Mark as cancelled'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    final outcome = await _vm.save();
    if (!mounted) return;
    switch (outcome) {
      case EventSaveOutcome.saved:
        Navigator.of(context).pop(true);
      case EventSaveOutcome.permissionDenied:
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text(EventFormViewModel.permissionMessage,
                style: AppText.bodyMd.copyWith(color: AppColors.surface)),
          ));
      case EventSaveOutcome.failed:
        break; // the message is shown above the Save button
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EventFormViewModel>();
    final input = vm.input;
    final errors = vm.visibleErrors;
    final f = errors.fields;
    final editable = !vm.saving;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  Row(
                    children: [
                      CircleIconButton(
                        icon: Icons.arrow_back,
                        tooltip: 'Back',
                        onPressed: _leave,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(vm.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.headlineLg),
                      ),
                    ],
                  ),
                  if (errors.count > 0) ...[
                    const SizedBox(height: 16),
                    AttentionBanner(count: errors.count),
                  ],
                  _Section(title: 'Basic info', children: [
                    AdminTextField(
                      label: 'Event name',
                      required: true,
                      controller: _name,
                      onChanged: vm.setName,
                      errorText: f[EventField.name],
                      hint: 'e.g. PJ Half Marathon',
                      enabled: editable,
                    ),
                    AdminTextField(
                      label: 'Description',
                      required: true,
                      controller: _description,
                      onChanged: vm.setDescription,
                      errorText: f[EventField.description],
                      maxLines: 6,
                      maxLength: maxEventDescriptionLength,
                      enabled: editable,
                    ),
                    AdminTextField(
                      label: 'Image link (optional)',
                      controller: _imageUrl,
                      onChanged: vm.setImageUrl,
                      errorText: f[EventField.imageUrl],
                      hint: 'https://',
                      keyboardType: TextInputType.url,
                      enabled: editable,
                    ),
                    Text(
                      'Paste the address of an image on the organiser\'s page '
                      '(long-press the image, "Copy image address"). Images '
                      'are not uploaded; without a link runners see a '
                      'placeholder.',
                      style: AppText.bodySm,
                    ),
                    if (vm.previewImageUrl != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: EventImageBanner(
                          key: ValueKey(vm.previewImageUrl),
                          url: vm.previewImageUrl,
                        ),
                      ),
                  ]),
                  _Section(title: 'Date', children: [
                    AdminTapField(
                      label: 'Event date',
                      required: true,
                      text: input.date == null ? null : formatEventDate(input.date!),
                      placeholder: 'Choose a date',
                      icon: Icons.calendar_today_outlined,
                      errorText: f[EventField.date],
                      onTap: editable ? () => _pickDate(deadline: false) : null,
                    ),
                    AdminTapField(
                      label: 'Registration deadline (optional)',
                      text: input.registrationDeadline == null
                          ? null
                          : formatEventDate(input.registrationDeadline!),
                      placeholder: 'No deadline',
                      icon: Icons.event_outlined,
                      errorText: f[EventField.registrationDeadline],
                      onTap: editable ? () => _pickDate(deadline: true) : null,
                      onClear: editable
                          ? () => vm.setRegistrationDeadline(null)
                          : null,
                      clearTooltip: 'Remove deadline',
                    ),
                  ]),
                  _Section(title: 'Location', children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const AdminFieldLabel('State', required: true),
                        DropdownButtonFormField<String>(
                          initialValue: input.stateCode,
                          isExpanded: true,
                          hint: Text('Choose a state',
                              style: AppText.bodyMd
                                  .copyWith(color: AppColors.mutedSoft)),
                          style: AppText.bodyMd,
                          borderRadius: BorderRadius.circular(16),
                          decoration: adminFieldDecoration(
                              errorText: f[EventField.stateCode]),
                          items: [
                            for (final s in malaysiaStates)
                              DropdownMenuItem(
                                  value: s.code,
                                  child: Text(s.name, style: AppText.bodyMd)),
                          ],
                          onChanged: editable ? vm.setStateCode : null,
                        ),
                      ],
                    ),
                    AdminTextField(
                      label: 'City',
                      required: true,
                      controller: _city,
                      onChanged: vm.setCity,
                      errorText: f[EventField.city],
                      enabled: editable,
                    ),
                    AdminTextField(
                      label: 'Venue',
                      required: true,
                      controller: _venue,
                      onChanged: vm.setVenue,
                      errorText: f[EventField.venue],
                      enabled: editable,
                    ),
                  ]),
                  _Section(title: 'Organiser', children: [
                    AdminTextField(
                      label: 'Organiser name',
                      required: true,
                      controller: _organiser,
                      onChanged: vm.setOrganiserName,
                      errorText: f[EventField.organiserName],
                      enabled: editable,
                    ),
                    AdminTextField(
                      label: 'Official website',
                      required: true,
                      controller: _officialUrl,
                      onChanged: vm.setOfficialUrl,
                      errorText: f[EventField.officialUrl],
                      hint: 'https://',
                      keyboardType: TextInputType.url,
                      enabled: editable,
                    ),
                  ]),
                  _Section(title: 'Status', children: [
                    StatusSegments(
                      value: input.status,
                      onChanged: vm.setStatus,
                      enabled: editable,
                    ),
                  ]),
                  _Section(title: 'Categories', children: [
                    for (var k = 0; k < vm.categoryIds.length; k++)
                      _CategoryCard(
                        key: ValueKey('category-${vm.categoryIds[k]}'),
                        number: k + 1,
                        controllers: _categories[vm.categoryIds[k]]!,
                        errors: k < errors.categories.length
                            ? errors.categories[k]
                            : const EventCategoryErrors(),
                        enabled: editable,
                        onName: (v) => vm.setCategoryName(vm.categoryIds[k], v),
                        onDistance: (v) =>
                            vm.setCategoryDistance(vm.categoryIds[k], v),
                        onUrl: (v) => vm.setCategoryUrl(vm.categoryIds[k], v),
                        onRemove: () => _removeCategory(vm.categoryIds[k]),
                      ),
                    if (f[EventField.categories] != null)
                      AuthErrorText(f[EventField.categories]),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: editable ? _addCategory : null,
                        icon: const Icon(Icons.add,
                            size: 20, color: AppColors.primaryDark),
                        label: Text('Add category', style: AppText.link),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: _SaveBar(onSave: _save),
      ),
    );
  }
}

/// "N items need attention" above the form.
class AttentionBanner extends StatelessWidget {
  const AttentionBanner({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final title =
        count == 1 ? '1 item needs attention' : '$count items need attention';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.errorTint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.errorSoft),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: AppText.bodyMd.copyWith(
                        color: AppColors.error, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('Fix the highlighted fields to save the event.',
                    style: AppText.bodySm),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        const Divider(height: 1, thickness: 1, color: AppColors.hairline),
        const SizedBox(height: 16),
        Text(title, style: AppText.headlineSm),
        for (final child in children) ...[
          const SizedBox(height: 14),
          child,
        ],
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    super.key,
    required this.number,
    required this.controllers,
    required this.errors,
    required this.enabled,
    required this.onName,
    required this.onDistance,
    required this.onUrl,
    required this.onRemove,
  });

  final int number;
  final _CategoryControllers controllers;
  final EventCategoryErrors errors;
  final bool enabled;
  final ValueChanged<String> onName;
  final ValueChanged<String> onDistance;
  final ValueChanged<String> onUrl;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 14),
      decoration: BoxDecoration(
        color: AppColors.tint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Category $number',
                    style: AppText.labelUnit.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700)),
              ),
              IconButton(
                tooltip: 'Remove category $number',
                onPressed: enabled ? onRemove : null,
                icon: const Icon(Icons.delete_outline,
                    size: 22, color: AppColors.onSurfaceVariant),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminTextField(
                  label: 'Category name',
                  required: true,
                  controller: controllers.name,
                  onChanged: onName,
                  errorText: errors.name,
                  hint: 'e.g. Half Marathon',
                  enabled: enabled,
                ),
                const SizedBox(height: 12),
                AdminTextField(
                  label: 'Distance (km)',
                  controller: controllers.distance,
                  onChanged: onDistance,
                  errorText: errors.distance,
                  hint: 'Leave empty for a time-based race',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  enabled: enabled,
                ),
                const SizedBox(height: 12),
                AdminTextField(
                  label: 'Registration link (optional)',
                  controller: controllers.url,
                  onChanged: onUrl,
                  errorText: errors.registrationUrl,
                  hint: 'https://',
                  keyboardType: TextInputType.url,
                  enabled: enabled,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.onSave});

  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EventFormViewModel>();
    final hint = !vm.showErrors && !vm.errors.isValid
        ? 'Fill in every field marked * to save.'
        : null;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hint != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(hint,
                          textAlign: TextAlign.center, style: AppText.bodySm),
                    ),
                  AuthErrorText(vm.saveError),
                  const SizedBox(height: 12),
                  Opacity(
                    opacity: vm.canSave || vm.saving ? 1 : 0.45,
                    child: PillButton(
                      label: 'Save event',
                      loading: vm.saving,
                      onPressed: vm.canSave ? onSave : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
