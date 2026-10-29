import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../domain/event_regions.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../viewmodels/events_viewmodel.dart';
import '../../widgets/auth_widgets.dart';
import 'event_widgets.dart';
import 'events_list_screen.dart';

const _mapAsset = 'assets/images/malaysia_map.png';
const _water = Color(0xFFF4F8F9);
const _waterDot = Color(0xFFD3E3E7);

// Sheet resting positions, as a fraction of the Events body height (the
// Stack both the map and the sheet fill). Keep these three in sync with
// `_EventsSheet`'s min/max/snapSizes below.
const _sheetPeek = 0.22;
const _sheetHalf = 0.55;
const _sheetFull = 0.95;
const _sheetAnimDuration = Duration(milliseconds: 260);
const _sheetAnimCurve = Curves.easeOutCubic;

/// Labels drawn over the map stay at 10px: the pin positions were laid out
/// for that size and larger pills overlap their neighbours.
TextStyle get _mapLabel =>
    AppText.labelCaption.copyWith(fontSize: 10, height: 12 / 10);

/// Events tab: a full-bleed pannable/zoomable map of Malaysia with one pin
/// per region, and a draggable sheet on top of it that peeks at the current
/// selection and expands to cover the map with the full event list.
class EventsScreen extends StatelessWidget {
  const EventsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<EventsViewModel>(
      create: (_) => EventsViewModel()..start(),
      child: const _MapView(),
    );
  }
}

/// Opens the full-screen list. The route sits outside the Events provider
/// subtree, so the view model is passed down explicitly. Nothing on the map
/// screen calls this any more (it expands its own sheet instead), but the
/// screen and its shared widgets (EventListCard, showRegionSheet) stay for
/// reuse, so this is kept rather than deleted.
void openEventsList(BuildContext context, EventsViewModel vm) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider<EventsViewModel>.value(
        value: vm,
        child: const EventsListScreen(),
      ),
    ),
  );
}

class _MapView extends StatefulWidget {
  const _MapView();

  @override
  State<_MapView> createState() => _MapViewState();
}

class _MapViewState extends State<_MapView> {
  final _sheet = DraggableScrollableController();

  @override
  void dispose() {
    _sheet.dispose();
    super.dispose();
  }

  void _animateSheetTo(double size) {
    if (!_sheet.isAttached) return;
    _sheet.animateTo(size, duration: _sheetAnimDuration, curve: _sheetAnimCurve);
  }

  void _onPinTap(EventsViewModel vm, String regionId) {
    final wasSelected = vm.selectedRegion?.id == regionId;
    vm.toggleRegion(regionId);
    _animateSheetTo(wasSelected ? _sheetPeek : _sheetHalf);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EventsViewModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Events',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.headlineLg,
                ),
              ),
              CircleIconButton(
                icon: Icons.tune,
                tooltip: 'Choose a state',
                onPressed: () => showRegionSheet(context, vm),
              ),
              const SizedBox(width: 8),
              CircleIconButton(
                icon: Icons.view_list_outlined,
                tooltip: 'All events',
                onPressed: () {
                  vm.selectRegion(null);
                  _animateSheetTo(_sheetFull);
                },
              ),
            ],
          ),
        ),
        RangeChips(selected: vm.range, onSelected: vm.selectRange),
        const SizedBox(height: 10),
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: _MapPanel(
                  vm: vm,
                  sheet: _sheet,
                  onPinTap: (id) => _onPinTap(vm, id),
                ),
              ),
              _EventsSheet(vm: vm, sheet: _sheet),
            ],
          ),
        ),
      ],
    );
  }
}

/// Fills the whole area behind the sheet. Pannable, pinch-zoomable map (no
/// Peninsula/Borneo split: the whole image fits the view at rest, and the
/// user zooms into either side freely). Pins are drawn as a screen-space
/// overlay rather than inside the zoomed layer, so they stay a constant
/// on-screen size regardless of zoom; their position is recomputed from the
/// live transform on every pan/zoom tick, and clamped to stay inside the
/// part of the screen the events sheet is not currently covering.
///
/// The map is zoomed into the selected region's pin only while the sheet
/// sits at or below its half size; dragging the sheet open past that (by
/// hand, or via the "view all" action, which also clears the selection)
/// pops the map back to its resting, whole-island view. This is driven
/// purely by (selected region, sheet extent), so it reacts the same way
/// whether the sheet moved from a manual drag or one of this screen's own
/// `animateTo` calls.
class _MapPanel extends StatefulWidget {
  const _MapPanel({
    required this.vm,
    required this.sheet,
    required this.onPinTap,
  });

  final EventsViewModel vm;
  final DraggableScrollableController sheet;
  final ValueChanged<String> onPinTap;

  @override
  State<_MapPanel> createState() => _MapPanelState();
}

class _MapPanelState extends State<_MapPanel>
    with SingleTickerProviderStateMixin {
  final _controller = TransformationController();
  bool _centred = false;
  double _lastBodyWidth = 0;
  double _lastBodyHeight = 0;

  // The map's resting transform (whole image fitted, nothing focused), so
  // losing focus can animate back to exactly where it started.
  Matrix4? _restMatrix;

  // What the map is currently showing: null ('rest') or 'region:<id>'.
  // Recomputed from (selected region, sheet extent) on every change of
  // either, so a manual drag and a programmatic animateTo are handled by
  // the exact same logic.
  String? _focusKey;

  late final AnimationController _zoomController;
  late Animation<Matrix4> _matrixAnimation;

  @override
  void initState() {
    super.initState();
    _zoomController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _matrixAnimation =
        Matrix4Tween(begin: _controller.value, end: _controller.value)
            .animate(_zoomController);
    _zoomController.addListener(() {
      _controller.value = _matrixAnimation.value;
    });
    widget.sheet.addListener(_syncFocus);
  }

  @override
  void didUpdateWidget(covariant _MapPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sheet != widget.sheet) {
      oldWidget.sheet.removeListener(_syncFocus);
      widget.sheet.addListener(_syncFocus);
    }
    _syncFocus();
  }

  @override
  void dispose() {
    widget.sheet.removeListener(_syncFocus);
    _zoomController.dispose();
    _controller.dispose();
    super.dispose();
  }

  double get _sheetExtent =>
      widget.sheet.isAttached ? widget.sheet.size : _sheetPeek;

  void _animateMatrixTo(Matrix4 target) {
    _matrixAnimation = Matrix4Tween(begin: _controller.value, end: target)
        .animate(CurvedAnimation(parent: _zoomController, curve: Curves.easeOutCubic));
    _zoomController.forward(from: 0);
  }

  /// On-screen scale of the map (screen px per image px). Read from the x
  /// axis: `getMaxScaleOnAxis()` would also count the z axis, which is
  /// always 1, and then never drop below 1.
  static double _scaleOf(Matrix4 m) => m.entry(0, 0);

  /// Manual escape hatch: `InteractiveViewer`'s own pan/zoom boundary
  /// clamping is tracked internally and assumes every change comes from its
  /// own gestures. Jumping `_controller.value` programmatically (for the
  /// region focus above) can leave that internal state out of sync with
  /// what's on screen, so a manual pinch afterwards can get stuck unable to
  /// show the whole map again. This button does not fix that root cause —
  /// it just forces the transform back to the known-good resting fit.
  void _recenter() {
    final rest = _restMatrix;
    if (rest != null) _animateMatrixTo(rest);
  }

  /// The recentre button only makes sense once the view has actually moved
  /// away from the resting fit (zoomed and/or panned) — no point offering
  /// it when the map is already showing the whole island.
  bool _isAtRestView() {
    final rest = _restMatrix;
    if (rest == null) return true;
    final current = _controller.value;
    if ((_scaleOf(current) - _scaleOf(rest)).abs() > 0.02) {
      return false;
    }
    final t = current.getTranslation();
    final restT = rest.getTranslation();
    return (t.x - restT.x).abs() <= 20 && (t.y - restT.y).abs() <= 20;
  }

  /// Tapping the "Peninsular Malaysia" cluster zooms far enough in for the
  /// individual region pins to appear (see `clusterBelowScale`).
  void _zoomToPeninsula() {
    if (_lastBodyWidth <= 0 || _lastBodyHeight <= 0) return;
    final fit = fitMapBox(
      peninsulaBox,
      viewWidth: _lastBodyWidth,
      viewHeight: _lastBodyHeight * (1 - _sheetExtent),
      padding: 24,
    );
    _animateMatrixTo(
      Matrix4.diagonal3Values(fit.scale, fit.scale, 1)
        ..setTranslationRaw(fit.left, fit.top, 0),
    );
  }

  /// The map zooms into the selected region's pin only while the sheet is
  /// at or below half; otherwise (nothing selected, or the sheet has been
  /// pulled open past half) it shows the resting, whole-island view.
  void _syncFocus() {
    if (_lastBodyWidth <= 0 || _lastBodyHeight <= 0) return;
    final region = widget.vm.selectedRegion;
    final atFocusDepth = _sheetExtent <= _sheetHalf + 0.02;
    final key =
        (region != null && atFocusDepth) ? 'region:${region.id}' : 'rest';
    if (key == _focusKey) return;
    _focusKey = key;

    if (region == null || !atFocusDepth) {
      final rest = _restMatrix;
      if (rest != null) _animateMatrixTo(rest);
      return;
    }
    const focusScale = 2.2; // stays under InteractiveViewer's maxScale (2.5).
    final visibleHeight = _lastBodyHeight * (1 - _sheetHalf);
    final target = Matrix4.identity()
      ..translateByDouble(_lastBodyWidth / 2, visibleHeight / 2, 0, 1)
      ..scaleByDouble(focusScale, focusScale, focusScale, 1)
      ..translateByDouble(-region.pin.x, -region.pin.y, 0, 1);
    _animateMatrixTo(target);
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final showPins = !vm.loading && vm.error == null;
    final selectedId = vm.selectedRegion?.id;

    return ColoredBox(
      color: _water,
      child: LayoutBuilder(
        builder: (context, c) {
          final bodyWidth = c.maxWidth;
          final bodyHeight = c.maxHeight;
          _lastBodyWidth = bodyWidth;
          _lastBodyHeight = bodyHeight;

          if (!_centred &&
              bodyWidth.isFinite &&
              bodyWidth > 0 &&
              bodyHeight.isFinite &&
              bodyHeight > 0) {
            // Centre the map inside the area that is still visible once the
            // sheet settles at its resting (peek) size, so nothing starts
            // out hidden behind it.
            final fit = fitMapView(
              viewWidth: bodyWidth,
              viewHeight: bodyHeight * (1 - _sheetPeek),
              padding: 24,
            );
            final rest = Matrix4.diagonal3Values(
              fit.scale,
              fit.scale,
              1,
            )..setTranslationRaw(fit.left, fit.top, 0);
            _controller.value = rest;
            _restMatrix = rest;
            _centred = true;
          }

          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              const Positioned.fill(
                child: CustomPaint(painter: _DotsPainter()),
              ),
              Positioned.fill(
                child: InteractiveViewer(
                  transformationController: _controller,
                  constrained: false,
                  // Rough bounds; adjust by feel once this is on a phone.
                  minScale: 0.1,
                  maxScale: 2.5,
                  boundaryMargin: const EdgeInsets.all(80),
                  child: SizedBox(
                    width: mapImageWidth,
                    height: mapImageHeight,
                    child: Image.asset(
                      _mapAsset,
                      fit: BoxFit.fill,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (_, error, __) {
                        // Surfaced instead of swallowed: a blank map used to
                        // fail silently here, which hid a real load error.
                        debugPrint(
                            '[events] malaysia_map.png failed to load: $error');
                        return const ColoredBox(
                          color: AppColors.tint,
                          child: Center(
                            child: Icon(Icons.broken_image_outlined,
                                color: AppColors.coral, size: 48),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              AnimatedBuilder(
                animation: Listenable.merge([_controller, widget.sheet]),
                builder: (context, _) {
                  // The part of the map not covered by the sheet right now.
                  final visibleHeight = bodyHeight * (1 - _sheetExtent);

                  Offset at(MapPoint p) {
                    final screen = MatrixUtils.transformPoint(
                      _controller.value,
                      Offset(p.x, p.y),
                    );
                    final clamped = clampToView(
                      MapPoint(screen.dx, screen.dy),
                      width: bodyWidth,
                      height: visibleHeight,
                      padding: 28,
                    );
                    return Offset(clamped.x, clamped.y);
                  }

                  final clustered =
                      showPeninsulaCluster(_scaleOf(_controller.value));
                  final selected = vm.selectedRegion;

                  return Stack(
                    children: [
                      for (final label
                          in clustered ? [seaLabelCentre] : seaLabels)
                        _pinned(
                          at(label),
                          Text(
                            'SOUTH CHINA SEA',
                            style: _mapLabel.copyWith(
                              letterSpacing: 2.2,
                              color: AppColors.mutedSoft,
                            ),
                          ),
                        ),
                      if (showPins) ...[
                        for (final r in eventRegions)
                          if (!clustered || !isPeninsular(r))
                            _pinned(
                              at(r.pin),
                              _RegionPin(
                                name: r.name,
                                count: vm.counts[r.id] ?? 0,
                                selected: selectedId == r.id,
                                onTap: () => widget.onPinTap(r.id),
                              ),
                            ),
                        if (clustered)
                          _pinned(
                            at(peninsulaClusterPin),
                            _RegionPin(
                              name: 'Peninsular Malaysia',
                              count: peninsularCount(vm.counts),
                              selected:
                                  selected != null && isPeninsular(selected),
                              onTap: _zoomToPeninsula,
                            ),
                          ),
                      ],
                    ],
                  );
                },
              ),
              if (vm.loading)
                const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  if (_isAtRestView()) return const SizedBox.shrink();
                  return Positioned(
                    top: 12,
                    right: 12,
                    child: CircleIconButton(
                      icon: Icons.zoom_out_map,
                      tooltip: 'Recentre map',
                      onPressed: _recenter,
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _pinned(Offset at, Widget child) => Positioned(
        left: at.dx,
        top: at.dy,
        child: FractionalTranslation(
          translation: const Offset(-0.5, -0.5),
          child: child,
        ),
      );
}

class _DotsPainter extends CustomPainter {
  const _DotsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = _waterDot;
    for (double y = 8; y < size.height; y += 16) {
      for (double x = 8; x < size.width; x += 16) {
        canvas.drawCircle(Offset(x, y), 0.75, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// One region on the map: an "N Events" pill, or a small dot when the
/// region has no events (still tappable, to see the empty state).
class _RegionPin extends StatelessWidget {
  const _RegionPin({
    required this.name,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xE6FFFFFF),
        borderRadius: BorderRadius.circular(999),
        boxShadow: AppShadows.card,
      ),
      child: Text(
        name,
        style: _mapLabel.copyWith(
          color: selected ? AppColors.primaryDark : AppColors.muted,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    if (count == 0) {
      return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: selected ? 16 : 12,
                height: selected ? 16 : 12,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : AppColors.outlineVariant,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
              if (selected) ...[const SizedBox(height: 4), label],
            ],
          ),
        ),
      );
    }

    final text = '$count ${count == 1 ? 'event' : 'events'}';
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: selected ? AppColors.primaryDark : AppColors.surface,
                borderRadius: BorderRadius.circular(999),
                border: selected
                    ? Border.all(color: Colors.white, width: 2)
                    : Border.all(color: AppColors.avatarBorder, width: 1.5),
                boxShadow: AppShadows.card,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected)
                    const Icon(Icons.directions_run,
                        size: 12, color: Color(0xFFFFDCC5))
                  else
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  const SizedBox(width: 4),
                  Text(
                    text,
                    style: _mapLabel.copyWith(
                      color: selected ? Colors.white : AppColors.primaryDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            label,
          ],
        ),
      ),
    );
  }
}

/// Floats over the full-bleed map from the bottom: peeks at a summary, drags
/// up to the scrollable event list for the current filter, covering the map
/// as it rises.
class _EventsSheet extends StatelessWidget {
  const _EventsSheet({required this.vm, required this.sheet});

  final EventsViewModel vm;
  final DraggableScrollableController sheet;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      controller: sheet,
      initialChildSize: _sheetPeek,
      minChildSize: _sheetPeek,
      maxChildSize: _sheetFull,
      snap: true,
      snapSizes: const [_sheetHalf],
      builder: (context, scrollController) {
        return DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: AppColors.amberBorder),
            boxShadow: AppShadows.dock,
          ),
          child: _SheetBody(
            vm: vm,
            scrollController: scrollController,
            sheet: sheet,
          ),
        );
      },
    );
  }
}

class _SheetBody extends StatelessWidget {
  const _SheetBody({
    required this.vm,
    required this.scrollController,
    required this.sheet,
  });

  final EventsViewModel vm;
  final ScrollController scrollController;
  final DraggableScrollableController sheet;

  @override
  Widget build(BuildContext context) {
    // Extra breathing room so the last card never sits flush against the
    // bottom of the sheet, which floats just above the bottom nav capsule.
    final bottomPad = 24 + MediaQuery.paddingOf(context).bottom;

    if (vm.loading) {
      return _message(scrollController, 'Loading events...', bottomPad);
    }
    if (vm.error != null) {
      return _message(
        scrollController,
        vm.error!,
        bottomPad,
        action: TextButton(
          onPressed: vm.refresh,
          child: Text('Try again', style: AppText.link),
        ),
      );
    }

    final region = vm.selectedRegion;
    final events = vm.events;
    final count = events.length;
    final title = region == null ? 'All of Malaysia' : region.name;

    return CustomScrollView(
      controller: scrollController,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: _dragHandle()),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Title + count take all the free space (a Flexible next
                    // to a Spacer would only get half of it).
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.headlineSm.copyWith(fontSize: 14),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '•  $count ${count == 1 ? 'event' : 'events'}',
                            style: AppText.labelCaption.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => sheet.animateTo(
                        _sheetFull,
                        duration: _sheetAnimDuration,
                        curve: _sheetAnimCurve,
                      ),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              count > 0 ? 'View all $count' : 'View',
                              style: AppText.labelCaption.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(Icons.arrow_forward,
                                size: 12, color: AppColors.primaryDark),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (events.isEmpty)
          SliverToBoxAdapter(child: EmptyEventsState(vm: vm))
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, bottomPad),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => Padding(
                  padding:
                      EdgeInsets.only(bottom: i == events.length - 1 ? 0 : 14),
                  child: EventListCard(event: events[i], todayKey: vm.todayKey),
                ),
                childCount: events.length,
              ),
            ),
          ),
      ],
    );
  }

  Widget _message(ScrollController c, String text, double bottomPad,
      {Widget? action}) {
    return ListView(
      controller: c,
      padding: EdgeInsets.fromLTRB(14, 10, 14, bottomPad),
      children: [
        Center(child: _dragHandle()),
        const SizedBox(height: 20),
        Text(text, textAlign: TextAlign.center, style: AppText.bodyMuted),
        if (action != null) Center(child: action),
      ],
    );
  }

  Widget _dragHandle() => Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.outlineVariant,
          borderRadius: BorderRadius.circular(999),
        ),
      );
}
