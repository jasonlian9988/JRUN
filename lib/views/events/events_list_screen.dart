import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../domain/event_regions.dart';
import '../../domain/event_rules.dart';
import '../../domain/malaysia_states.dart';
import '../../models/running_event.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/event_format.dart';
import '../../utils/link_opener.dart';
import '../../viewmodels/events_viewmodel.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/pressable_scale.dart';
import 'event_detail_screen.dart' show openEventDetail;
import 'event_widgets.dart';

/// Events of the selected region (or all events), reached from the map.
class EventsListScreen extends StatelessWidget {
  const EventsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EventsViewModel>();
    final region = vm.selectedRegion;
    final count = vm.events.length;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          region == null
                              ? 'All events'
                              : 'Events in ${region.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.headlineLg,
                        ),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined,
                                size: 13, color: AppColors.primaryDark),
                            const SizedBox(width: 3),
                            Text(
                              vm.loading
                                  ? 'Malaysia'
                                  : 'Malaysia  •  $count '
                                      '${count == 1 ? 'event' : 'events'}',
                              style: AppText.bodySm,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  CircleIconButton(
                    icon: Icons.tune,
                    tooltip: 'Choose a state',
                    onPressed: () => showRegionSheet(context, vm),
                  ),
                ],
              ),
            ),
            RangeChips(selected: vm.range, onSelected: vm.selectRange),
            const SizedBox(height: 8),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: vm.refresh,
                child: _Body(vm: vm),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.vm});

  final EventsViewModel vm;

  @override
  Widget build(BuildContext context) {
    if (vm.loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (vm.error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(32, 64, 32, 32),
        children: [
          Text(
            vm.error!,
            textAlign: TextAlign.center,
            style: AppText.bodyMuted,
          ),
        ],
      );
    }
    final events = vm.events;
    if (events.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [EmptyEventsState(vm: vm)],
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: events.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, i) => EventListCard(
        event: events[i],
        todayKey: vm.todayKey,
      ),
    );
  }
}

/// One event card in a list: image banner, registration badge, date/place
/// and a Register/Details action. Reused by the map screen's sheet.
class EventListCard extends StatelessWidget {
  const EventListCard({super.key, required this.event, required this.todayKey});

  final RunningEvent event;
  final String todayKey;

  @override
  Widget build(BuildContext context) {
    final e = event;
    final reg = e.registrationOn(todayKey);
    final isOpen = reg == RegistrationState.open;
    final summary = categorySummary(e.categories.map((c) => c.distanceKm));
    final place = eventPlace(e.venue, e.city, stateNameFor(e.stateCode));
    final registerUrl = e.mainRegistrationUrl;
    void openDetail() => openEventDetail(context, e, todayKey);

    return EventCard(
      padding: const EdgeInsets.all(16),
      onTap: openDetail,
      showBanner: true,
      imageUrl: e.imageUrl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              RegistrationBadge(state: reg),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  summary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: AppText.bodySm.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(e.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.headlineSm),
          const SizedBox(height: 8),
          _IconLine(icon: Icons.calendar_today_outlined, text: formatEventDate(e.date)),
          if (place.isNotEmpty) ...[
            const SizedBox(height: 4),
            _IconLine(icon: Icons.location_on_outlined, text: place),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.dividerSoft)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Registration', style: AppText.labelCaption),
                      const SizedBox(height: 2),
                      Text(
                        registrationSummary(reg, e.registrationDeadline),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodySm.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                if (isOpen && registerUrl.isNotEmpty)
                  PressableScale(
                    onTap: () => openExternalLink(context, registerUrl),
                    builder: (context, tap) => ElevatedButton(
                      onPressed: tap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        shape: const StadiumBorder(),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Register',
                              style: AppText.labelAction.copyWith(fontSize: 13)),
                          const SizedBox(width: 6),
                          const Icon(Icons.arrow_forward, size: 16),
                        ],
                      ),
                    ),
                  )
                else
                  PressableScale(
                    onTap: openDetail,
                    builder: (context, tap) => OutlinedButton(
                      onPressed: tap,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryDark,
                        backgroundColor: AppColors.surfaceLow,
                        side: const BorderSide(color: AppColors.avatarBorder),
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        shape: const StadiumBorder(),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Details',
                              style: AppText.labelAction.copyWith(
                                  fontSize: 13, color: AppColors.primaryDark)),
                          const SizedBox(width: 4),
                          const Icon(Icons.chevron_right, size: 18),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IconLine extends StatelessWidget {
  const _IconLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.bodySm.copyWith(color: AppColors.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

/// "No events found" with the two escape hatches from the design: clear
/// the filters, or pick another state. Shared by the full list screen and
/// the map screen's event sheet.
class EmptyEventsState extends StatelessWidget {
  const EmptyEventsState({super.key, required this.vm});

  final EventsViewModel vm;

  @override
  Widget build(BuildContext context) {
    final region = vm.selectedRegion;
    final where = region == null ? 'in Malaysia' : 'in ${region.name}';
    final reminder = [
      region?.name ?? 'All states',
      vm.range.label,
    ].join('  ·  ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
        Center(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: AppColors.tint,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.avatarBorder),
                  boxShadow: AppShadows.card,
                ),
                child: const Icon(Icons.calendar_month,
                    size: 40, color: AppColors.primaryDark),
              ),
              Positioned(
                right: -4,
                bottom: -2,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(Icons.search, size: 16, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          region == null ? 'No events found' : 'No events found for this state',
          textAlign: TextAlign.center,
          style: AppText.headlineMd,
        ),
        const SizedBox(height: 10),
        Text(
          'There are currently no upcoming running events matching your '
          'filters $where.',
          textAlign: TextAlign.center,
          style: AppText.bodyMuted,
        ),
        const SizedBox(height: 28),
        if (vm.hasActiveFilters) ...[
          PillButton(label: 'Clear filters', onPressed: vm.clearFilters),
          const SizedBox(height: 12),
        ],
        PressableScale(
          onTap: () => showRegionSheet(context, vm),
          builder: (context, tap) => OutlinedButton.icon(
            onPressed: tap,
            icon: const Icon(Icons.explore_outlined, size: 20),
            label: Text('Browse other states',
                style: AppText.labelAction
                    .copyWith(color: AppColors.primaryDark)),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryDark,
              backgroundColor: AppColors.tint,
              side: const BorderSide(color: AppColors.avatarBorder),
              minimumSize: const Size.fromHeight(56),
              shape: const StadiumBorder(),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.hairline,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text('Filter: $reminder', style: AppText.labelCaption),
              ],
            ),
          ),
        ),
        ],
      ),
    );
  }
}

/// Bottom sheet with every region and how many events it has right now.
/// The view model is passed in because a sheet is not under the screen's
/// Provider.
Future<void> showRegionSheet(BuildContext context, EventsViewModel vm) {
  final counts = vm.counts;
  final selectedId = vm.selectedRegion?.id;
  final total = vm.upcoming.length;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) {
      final maxHeight = MediaQuery.of(sheetContext).size.height * 0.7;

      Widget tile({
        required IconData icon,
        required String label,
        required int count,
        required bool selected,
        required VoidCallback onTap,
      }) {
        return ListTile(
          leading: Icon(icon, color: AppColors.primaryDark),
          title: Text(
            label,
            style: AppText.bodyMd.copyWith(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$count', style: AppText.bodyMuted),
              if (selected) ...[
                const SizedBox(width: 8),
                const Icon(Icons.check, color: AppColors.primary),
              ],
            ],
          ),
          onTap: () {
            Navigator.of(sheetContext).pop();
            onTap();
          },
        );
      }

      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.outlineVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text('Choose a state', style: AppText.headlineMd),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    tile(
                      icon: Icons.public,
                      label: 'All states',
                      count: total,
                      selected: selectedId == null,
                      onTap: () => vm.selectRegion(null),
                    ),
                    for (final r in eventRegions)
                      tile(
                        icon: Icons.place_outlined,
                        label: r.name,
                        count: counts[r.id] ?? 0,
                        selected: selectedId == r.id,
                        onTap: () => vm.selectRegion(r.id),
                      ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
