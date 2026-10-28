import 'package:flutter/material.dart';
import '../../domain/event_rules.dart';
import '../../domain/malaysia_states.dart';
import '../../models/running_event.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/event_format.dart';
import '../../utils/link_opener.dart';
import '../../widgets/auth_widgets.dart';
import 'event_widgets.dart';

/// Opens the detail page of [event] on top of the current screen.
void openEventDetail(BuildContext context, RunningEvent event, String todayKey) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => EventDetailScreen(event: event, todayKey: todayKey),
    ),
  );
}

/// Full details of one event, with links to the official website.
class EventDetailScreen extends StatelessWidget {
  const EventDetailScreen({
    super.key,
    required this.event,
    required this.todayKey,
  });

  final RunningEvent event;
  final String todayKey;

  @override
  Widget build(BuildContext context) {
    final e = event;
    final reg = e.registrationOn(todayKey);
    final isOpen = reg == RegistrationState.open;
    final mainUrl = e.mainRegistrationUrl;
    final place = eventPlace(e.venue, e.city, stateNameFor(e.stateCode));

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
                  Text('Event', style: AppText.headlineMd),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: EventImageBanner(url: e.imageUrl),
                  ),
                  const SizedBox(height: 16),
                  Text(e.name, style: AppText.headlineLg),
                  const SizedBox(height: 10),
                  RegistrationBadge(state: reg),
                  const SizedBox(height: 16),
                  EventCard(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                    child: Column(
                      children: [
                        _InfoRow(
                          icon: Icons.calendar_today_outlined,
                          label: 'Race day',
                          value: formatEventDate(e.date),
                        ),
                        if (place.isNotEmpty)
                          _InfoRow(
                            icon: Icons.place_outlined,
                            label: 'Location',
                            value: place,
                          ),
                        if (e.organiserName.isNotEmpty)
                          _InfoRow(
                            icon: Icons.groups_outlined,
                            label: 'Organiser',
                            value: e.organiserName,
                          ),
                        _InfoRow(
                          icon: Icons.how_to_reg_outlined,
                          label: 'Registration',
                          value: registrationSummary(reg, e.registrationDeadline),
                        ),
                      ],
                    ),
                  ),
                  if (e.description.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text('ABOUT', style: AppText.labelUnit),
                    const SizedBox(height: 6),
                    Text(e.description, style: AppText.bodyMd),
                  ],
                  if (e.categories.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text('CATEGORIES', style: AppText.labelUnit),
                    const SizedBox(height: 8),
                    EventCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      child: Column(
                        children: [
                          for (var i = 0; i < e.categories.length; i++)
                            _CategoryRow(
                              category: e.categories[i],
                              showDivider: i > 0,
                              // Only link a category when it has its own page;
                              // otherwise the main button below covers it.
                              registerUrl: isOpen &&
                                      e.categories[i].registrationUrl != null &&
                                      e.categories[i].registrationUrl != mainUrl
                                  ? e.categories[i].registrationUrl
                                  : null,
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  if (isOpen && mainUrl.isNotEmpty) ...[
                    PillButton(
                      label: 'Register on official site',
                      trailingIcon: Icons.open_in_new,
                      onPressed: () => openExternalLink(context, mainUrl),
                    ),
                    if (e.officialUrl.isNotEmpty && e.officialUrl != mainUrl)
                      Center(
                        child: TextButton(
                          onPressed: () =>
                              openExternalLink(context, e.officialUrl),
                          child: Text('Official website', style: AppText.link),
                        ),
                      ),
                  ] else if (e.officialUrl.isNotEmpty)
                    PillButton(
                      label: 'Official website',
                      trailingIcon: Icons.open_in_new,
                      onPressed: () => openExternalLink(context, e.officialUrl),
                    ),
                  const SizedBox(height: 16),
                  Text(
                    'Event details are entered manually and may change. '
                    'Always confirm dates and registration on the official '
                    'website.',
                    textAlign: TextAlign.center,
                    style: AppText.bodySm,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.tint,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: AppColors.primaryDark),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label.toUpperCase(), style: AppText.labelCaption),
                const SizedBox(height: 2),
                Text(value, style: AppText.bodyMd),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.category,
    required this.showDivider,
    this.registerUrl,
  });

  final EventCategory category;
  final bool showDivider;
  final String? registerUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: showDivider
            ? const Border(top: BorderSide(color: AppColors.dividerSoft))
            : null,
      ),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(category.name.isEmpty ? 'Category' : category.name,
                style: AppText.headlineSm),
          ),
          Text(formatCategoryDistance(category.distanceKm),
              style: AppText.bodyMuted),
          if (registerUrl != null) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: () => openExternalLink(context, registerUrl!),
              child: Text('Register', style: AppText.link),
            ),
          ],
        ],
      ),
    );
  }
}
