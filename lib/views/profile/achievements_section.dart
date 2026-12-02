import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../domain/achievements.dart';
import '../../domain/personal_bests.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/achievement_format.dart';
import '../../viewmodels/achievements_viewmodel.dart';
import '../../widgets/animated_fill_bar.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/pressable_scale.dart';
import '../../widgets/stat_value.dart';
import '../celebration/celebration_overlay.dart';
import 'medal_image.dart';

BoxDecoration _cardDecoration() => BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      boxShadow: AppShadows.card,
    );

ShapeBorder _cardShape() => RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: AppColors.amberBorder),
    );

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: Text(title, style: AppText.headlineSm)),
          if (trailing != null) Text(trailing!, style: AppText.bodySm),
        ],
      ),
    );
  }
}

/// Loading / error line shared by both sections.
class _StateLine extends StatelessWidget {
  const _StateLine({required this.state, required this.onRetry});

  final AchievementsState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (state == AchievementsState.loading) {
      return const SizedBox(
        height: 96,
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
                strokeWidth: 2.5, color: AppColors.primary),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Row(
        children: [
          Expanded(
            child: Text("Couldn't load your runs. Check your connection.",
                style: AppText.bodySm),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text('Try again', style: AppText.link),
          ),
        ],
      ),
    );
  }
}

// --- Achievements -----------------------------------------------------------------

/// "Achievements" on the Profile tab (reads [AchievementsViewModel]).
class AchievementsSection extends StatelessWidget {
  const AchievementsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AchievementsViewModel>();
    final ready = vm.state == AchievementsState.ready;
    Widget header = _SectionHeader(
      title: 'Achievements',
      trailing: ready
          ? '${vm.unlockedCount} of ${vm.achievements.length} unlocked'
          : null,
    );
    if (kDebugMode) {
      // Debug builds only (kDebugMode is a constant, so release builds do
      // not contain this): long-press the title to play the celebration on
      // a device without a real run.
      header = GestureDetector(
        onLongPress: () =>
            showCelebrations(context, debugSampleCelebrations()),
        child: header,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const SizedBox(height: 12),
        if (ready)
          AchievementGrid(
            achievements: vm.achievements,
            onTap: (a) => showAchievementSheet(context, a),
          )
        else
          _StateLine(state: vm.state, onRetry: vm.retry),
      ],
    );
  }
}

/// The achievement cards: 2 columns on a phone, 3 or 5 on wider screens.
/// Pure data in, so it has widget tests.
class AchievementGrid extends StatelessWidget {
  const AchievementGrid({
    super.key,
    required this.achievements,
    required this.onTap,
  });

  final List<Achievement> achievements;
  final ValueChanged<Achievement> onTap;

  static const double gap = 12;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final columns = w >= 760 ? 5 : (w >= 480 ? 3 : 2);
        final cardWidth = (w - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final a in achievements)
              SizedBox(
                width: cardWidth,
                child: AchievementCard(
                  key: ValueKey(a.id),
                  achievement: a,
                  onTap: () => onTap(a),
                ),
              ),
          ],
        );
      },
    );
  }
}

class AchievementCard extends StatelessWidget {
  const AchievementCard({
    super.key,
    required this.achievement,
    required this.onTap,
  });

  final Achievement achievement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final a = achievement;
    final progress = achievementProgressLabel(a);
    return Semantics(
      button: true,
      label: '${a.title}, ${a.unlocked ? 'unlocked' : 'locked, $progress'}',
      excludeSemantics: true,
      child: PressableScale(
        onTap: onTap,
        builder: (context, tap) => DecoratedBox(
          decoration: _cardDecoration(),
          child: Material(
            color: AppColors.surface,
            clipBehavior: Clip.antiAlias,
            shape: _cardShape(),
            child: InkWell(
              onTap: tap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
                child: Column(
                  children: [
                    MedalImage(
                      asset: achievementMedalAssets[a.id]!,
                      fallbackIcon: achievementFallbackIcons[a.id]!,
                      size: 72,
                      locked: !a.unlocked,
                    ),
                    const SizedBox(height: 8),
                    // Fixed heights keep the cards of one row equally tall.
                    SizedBox(
                      height: 36,
                      child: Center(
                        child: Text(
                          a.title,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.labelUnit.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 34,
                      child: Center(
                        child: a.unlocked
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.check_circle,
                                      size: 16, color: AppColors.secondary),
                                  const SizedBox(width: 4),
                                  Text('Unlocked',
                                      style: AppText.labelCaption.copyWith(
                                          color: AppColors.secondary)),
                                ],
                              )
                            : Text(
                                progress,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.labelCaption
                                    .copyWith(color: AppColors.muted),
                              ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 4,
                      child: a.unlocked
                          ? null
                          : AnimatedFillBar(
                              fraction: a.fraction,
                              color: AppColors.primary,
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet with one achievement and its description.
Future<void> showAchievementSheet(BuildContext context, Achievement a) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MedalImage(
              asset: achievementMedalAssets[a.id]!,
              fallbackIcon: achievementFallbackIcons[a.id]!,
              size: 128,
              locked: !a.unlocked,
            ),
            const SizedBox(height: 12),
            Text(a.title,
                textAlign: TextAlign.center, style: AppText.headlineMd),
            const SizedBox(height: 4),
            Text(
              achievementProgressLabel(a),
              textAlign: TextAlign.center,
              style: AppText.bodySm.copyWith(
                color: a.unlocked ? AppColors.secondary : AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Text(a.description,
                textAlign: TextAlign.center, style: AppText.bodyMd),
            if (!a.unlocked && a.target > 0) ...[
              const SizedBox(height: 16),
              AnimatedFillBar(fraction: a.fraction, color: AppColors.primary),
            ],
            const SizedBox(height: 20),
            PillButton(label: 'Got it', onPressed: () => Navigator.pop(ctx)),
          ],
        ),
      ),
    ),
  );
}

// --- Personal bests -----------------------------------------------------------------

/// "Personal bests" on the Profile tab (reads [AchievementsViewModel]).
class PersonalBestsSection extends StatelessWidget {
  const PersonalBestsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AchievementsViewModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeader(title: 'Personal bests'),
        const SizedBox(height: 12),
        if (vm.state == AchievementsState.ready)
          PersonalBestRow(bests: vm.personalBests)
        else
          _StateLine(state: vm.state, onRetry: vm.retry),
      ],
    );
  }
}

/// Four record cards in a row; scrolls sideways when the screen is too
/// narrow for all four. Pure data in, so it has widget tests.
class PersonalBestRow extends StatelessWidget {
  const PersonalBestRow({super.key, required this.bests});

  final PersonalBests bests;

  static const double cardWidth = 144;
  static const double gap = 12;

  @override
  Widget build(BuildContext context) {
    final cards = [
      for (final kind in PersonalBestKind.values)
        PersonalBestCard(key: ValueKey(kind), kind: kind, best: bests[kind]),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final fitsAll =
            constraints.maxWidth >= cardWidth * cards.length + gap * (cards.length - 1);
        if (fitsAll) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: gap),
                Expanded(child: cards[i]),
              ],
            ],
          );
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: gap),
                SizedBox(width: cardWidth, child: cards[i]),
              ],
            ],
          ),
        );
      },
    );
  }
}

class PersonalBestCard extends StatelessWidget {
  const PersonalBestCard({super.key, required this.kind, required this.best});

  final PersonalBestKind kind;

  /// Null = no record yet ("--").
  final PersonalBest? best;

  @override
  Widget build(BuildContext context) {
    final title = personalBestTitle(kind);
    final record = best;
    final (value, unit) = record == null
        ? ('--', null)
        : personalBestValueParts(kind, record.value);
    return Semantics(
      label: record == null
          ? '$title, not set yet'
          : '$title, ${personalBestValueText(kind, record.value)}',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: _cardDecoration(),
        child: Material(
          color: AppColors.surface,
          shape: _cardShape(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
            child: Column(
              children: [
                MedalImage(
                  asset: personalBestMedalAssets[kind]!,
                  fallbackIcon: personalBestFallbackIcons[kind]!,
                  size: 56,
                  locked: record == null,
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.labelCaption.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 30,
                  child: StatValue(
                    value: value,
                    unit: unit,
                    valueStyle: AppText.number(26,
                        color: record == null ? AppColors.muted : AppColors.ink),
                    unitStyle: AppText.labelCaption,
                    alignment: Alignment.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
