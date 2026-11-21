import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../domain/malaysia_states.dart';
import '../../models/running_event.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/event_format.dart';
import '../../viewmodels/admin_events_viewmodel.dart';
import '../../viewmodels/event_form_viewmodel.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/pressable_scale.dart';
import '../events/event_widgets.dart';
import 'admin_widgets.dart';
import 'event_form_screen.dart';

/// Widest the admin screens get on a tablet.
const double adminContentMaxWidth = 640;

/// Opens "Manage events" with its own ViewModel.
Future<void> openManageEvents(BuildContext context) {
  return Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider<AdminEventsViewModel>(
        create: (_) => AdminEventsViewModel()..load(),
        child: const ManageEventsScreen(),
      ),
    ),
  );
}

/// Admin list of every event, past ones included. No delete on purpose.
class ManageEventsScreen extends StatelessWidget {
  const ManageEventsScreen({super.key});

  static Future<void> _openForm(BuildContext context, RunningEvent? event) async {
    final vm = context.read<AdminEventsViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider<EventFormViewModel>(
          create: (_) => EventFormViewModel(
            repository: vm.repository,
            editing: event,
            existing: vm.all,
          ),
          child: const EventFormScreen(),
        ),
      ),
    );
    if (saved != true) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(_snack('Event saved'));
    final refreshed = await vm.refresh();
    if (!refreshed) {
      messenger.showSnackBar(
          _snack("Couldn't refresh the list. Pull down to try again."));
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminEventsViewModel>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: adminContentMaxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The title has a line of its own: next to the back button
                // and "Add event" it had to shrink on a phone.
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Row(
                    children: [
                      CircleIconButton(
                        icon: Icons.arrow_back,
                        tooltip: 'Back',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const Spacer(),
                      _AddEventButton(onTap: () => _openForm(context, null)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Text('Manage events',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.headlineLg),
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      for (final f in AdminEventFilter.values) ...[
                        AdminFilterChip(
                          label: f.label,
                          selected: vm.filter == f,
                          onTap: () => vm.selectFilter(f),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(child: _Body(onOpen: (e) => _openForm(context, e))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

SnackBar _snack(String text) => SnackBar(
      content:
          Text(text, style: AppText.bodyMd.copyWith(color: AppColors.surface)),
    );

class _AddEventButton extends StatelessWidget {
  const _AddEventButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      builder: (context, tap) => ElevatedButton.icon(
        onPressed: tap,
        icon: const Icon(Icons.add, size: 20),
        label: Text('Add event', style: AppText.labelAction),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: const StadiumBorder(),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.onOpen});

  final ValueChanged<RunningEvent?> onOpen;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminEventsViewModel>();
    switch (vm.state) {
      case AdminEventsState.loading:
        return const Center(
            child: CircularProgressIndicator(color: AppColors.primary));
      case AdminEventsState.error:
        return _CenteredMessage(
          icon: Icons.cloud_off_outlined,
          title: "Couldn't load events",
          body: 'Check your internet connection and try again.',
          action: 'Try again',
          onAction: vm.load,
        );
      case AdminEventsState.loaded:
        break;
    }
    if (vm.all.isEmpty) {
      return _CenteredMessage(
        icon: Icons.event_note_outlined,
        title: 'No events yet',
        body: 'Events you add here appear on the Events tab for every runner.',
        action: 'Create your first event',
        onAction: () => onOpen(null),
      );
    }
    final events = vm.events;
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        final ok = await vm.refresh();
        if (!ok && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              _snack("Couldn't refresh. Check your connection."));
        }
      },
      child: events.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 32, 16, 24),
              children: [
                Text('No ${vm.filter.label.toLowerCase()} events.',
                    textAlign: TextAlign.center, style: AppText.bodyMuted),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: events.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final e = events[i];
                return AdminEventCard(
                  key: ValueKey(e.id),
                  event: e,
                  isPast: vm.isPast(e),
                  deadlinePassed: vm.deadlinePassed(e),
                  onEdit: () => onOpen(e),
                );
              },
            ),
    );
  }
}

/// One event of the admin list. Public for widget tests.
class AdminEventCard extends StatelessWidget {
  const AdminEventCard({
    super.key,
    required this.event,
    required this.isPast,
    required this.deadlinePassed,
    required this.onEdit,
  });

  final RunningEvent event;
  final bool isPast;
  final bool deadlinePassed;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final e = event;
    final place = eventPlace('', e.city, stateNameFor(e.stateCode));
    final summary = categorySummary(e.categories.map((c) => c.distanceKm));
    final muted = AppText.bodySm.copyWith(color: AppColors.muted);
    return EventCard(
      onTap: onEdit,
      padding: const EdgeInsets.fromLTRB(16, 14, 6, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    EventStatusChip(status: e.status),
                    if (isPast) const MutedTag('Past'),
                    if (deadlinePassed) const MutedTag('Deadline passed'),
                  ],
                ),
                const SizedBox(height: 8),
                Text(e.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.rowTitle),
                const SizedBox(height: 6),
                _IconLine(
                    icon: Icons.calendar_today_outlined,
                    text: formatShortEventDate(e.date),
                    style: muted),
                if (place.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  _IconLine(icon: Icons.place_outlined, text: place, style: muted),
                ],
                if (summary.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text('Categories: $summary',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.labelCaption
                          .copyWith(color: AppColors.onSurfaceVariant)),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit event',
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined,
                size: 22, color: AppColors.primaryDark),
          ),
        ],
      ),
    );
  }
}

class _IconLine extends StatelessWidget {
  const _IconLine({required this.icon, required this.text, required this.style});

  final IconData icon;
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.muted),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
        ),
      ],
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({
    required this.icon,
    required this.title,
    required this.body,
    required this.action,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(icon, size: 40, color: AppColors.muted),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: AppText.headlineMd),
          const SizedBox(height: 8),
          Text(body, textAlign: TextAlign.center, style: AppText.bodyMuted),
          const SizedBox(height: 24),
          PillButton(label: action, onPressed: onAction),
        ],
      ),
    );
  }
}
