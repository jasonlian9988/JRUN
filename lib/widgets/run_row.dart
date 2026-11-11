import 'package:flutter/material.dart';

import '../models/running_activity.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../utils/format.dart';
import 'pressable_scale.dart';
import 'route_thumbnail.dart';

/// One run in a flat list (Home "Recent runs" and Run history): route
/// preview, title, date, distance and pace. Rows are separated by hairlines.
class RunRow extends StatelessWidget {
  const RunRow({
    super.key,
    required this.activity,
    required this.showDivider,
    required this.onTap,
  });

  final RunningActivity activity;
  final bool showDivider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final a = activity;
    return PressableScale(
      onTap: onTap,
      builder: (context, tap) => InkWell(
        onTap: tap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            border: showDivider
                ? const Border(bottom: BorderSide(color: AppColors.hairline))
                : null,
          ),
          child: Row(
            children: [
              RouteThumbnail(route: a.route, size: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activityTitle(a.startedAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.rowTitle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      a.isPending
                          ? '${formatHeaderDate(a.startedAt)} · Waiting to sync'
                          : formatHeaderDate(a.startedAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bodySm,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        formatDistanceKm(a.distanceKm),
                        style: AppText.number(24),
                      ),
                      const SizedBox(width: 3),
                      Text('km', style: AppText.bodySm),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatPace(a.averagePaceSecPerKm)} /km',
                    style: AppText.bodySm,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
