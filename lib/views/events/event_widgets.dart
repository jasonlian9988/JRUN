import 'package:flutter/material.dart';
import '../../domain/event_rules.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/event_format.dart';
import '../../widgets/pressable_scale.dart';

// Pre-computed 12% tints (no withOpacity), matching AppColors' convention.
const _sageTint = Color(0x1F4E9F6E); // secondary @ 12%
const _coralTint = Color(0x1FE06D53); // coral @ 12%

/// Small pill showing the registration state of an event.
class RegistrationBadge extends StatelessWidget {
  const RegistrationBadge({super.key, required this.state});

  final RegistrationState state;

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = switch (state) {
      RegistrationState.open => (
          'Registration open',
          AppColors.secondary,
          _sageTint
        ),
      RegistrationState.closed => (
          'Registration closed',
          AppColors.onSurfaceVariant,
          AppColors.hairline
        ),
      RegistrationState.cancelled => (
          'Cancelled',
          AppColors.coral,
          _coralTint
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: AppText.labelCaption.copyWith(color: fg)),
    );
  }
}

/// White rounded card used on the Events screens.
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.showBanner = false,
    this.imageUrl,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  /// Shows a 16:9 photo banner above [child] (a generic placeholder when
  /// [imageUrl] is null or fails to load). Off by default: plain content
  /// cards (info/category boxes) never show one.
  final bool showBanner;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    // Only a card that can be tapped gets press feedback (onTap null: none).
    return PressableScale(
      onTap: onTap,
      builder: (context, tap) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: AppShadows.card,
        ),
        child: Material(
          color: AppColors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: AppColors.amberBorder),
          ),
          child: InkWell(
            onTap: tap,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showBanner) EventImageBanner(url: imageUrl),
                Padding(
                  padding: padding ?? const EdgeInsets.all(14),
                  child: child,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 16:9 photo banner for an event card: the real photo when [url] loads,
/// otherwise a plain tinted placeholder (never a broken-image icon).
class EventImageBanner extends StatelessWidget {
  const EventImageBanner({super.key, this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final imageUrl = url;
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: imageUrl == null
          ? const _ImagePlaceholder()
          : Image.network(
              imageUrl,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : const _ImagePlaceholder(loading: true),
              errorBuilder: (_, __, ___) => const _ImagePlaceholder(),
            ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder({this.loading = false});

  final bool loading;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.tint,
      child: Center(
        child: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.primary),
              )
            : const Icon(Icons.directions_run,
                size: 30, color: AppColors.primaryDark),
      ),
    );
  }
}

/// Horizontal row of date-range chips (Any date / Next 30 days / ...).
class RangeChips extends StatelessWidget {
  const RangeChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final EventDateRange selected;
  final ValueChanged<EventDateRange> onSelected;

  @override
  Widget build(BuildContext context) {
    // Three equal pills that share the width, so no label is ever clipped.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (var i = 0; i < EventDateRange.values.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: _RangePill(
                label: EventDateRange.values[i].label,
                selected: selected == EventDateRange.values[i],
                onTap: () => onSelected(EventDateRange.values[i]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RangePill extends StatelessWidget {
  const _RangePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 40,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.outlineSoft,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: AppText.bodySm.copyWith(
                color: selected ? Colors.white : AppColors.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small calendar tile: month, day number and weekday.
class DateBadge extends StatelessWidget {
  const DateBadge({super.key, required this.dateKey});

  final String dateKey;

  @override
  Widget build(BuildContext context) {
    final (day, month) = eventDayAndMonth(dateKey);
    return Container(
      width: 48,
      height: 58,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.avatarBorder),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            month,
            style: AppText.labelCaption.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(day, style: AppText.headlineMd.copyWith(height: 1.1)),
          Text(eventWeekdayShort(dateKey), style: AppText.labelCaption),
        ],
      ),
    );
  }
}
