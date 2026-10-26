import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Small hand-drawn route preview for list rows. It deliberately does not
/// use map tiles: a list of maps would send many tile requests.
class RouteThumbnail extends StatelessWidget {
  const RouteThumbnail({super.key, required this.route, this.size = 64});

  final List<GeoPoint> route;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: size,
        height: size,
        color: AppColors.tint,
        child: CustomPaint(painter: _RoutePainter(route)),
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  _RoutePainter(this.route);
  final List<GeoPoint> route;

  @override
  void paint(Canvas canvas, Size size) {
    if (route.length < 2) return;

    var minLat = route.first.latitude, maxLat = minLat;
    var minLng = route.first.longitude, maxLng = minLng;
    for (final p in route) {
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLng = math.min(minLng, p.longitude);
      maxLng = math.max(maxLng, p.longitude);
    }
    final cosLat = math.cos((minLat + maxLat) / 2 * math.pi / 180);
    final spanX = math.max((maxLng - minLng) * cosLat, 1e-7);
    final spanY = math.max(maxLat - minLat, 1e-7);

    const pad = 10.0;
    final scale = math.min(
      (size.width - 2 * pad) / spanX,
      (size.height - 2 * pad) / spanY,
    );
    final offX = (size.width - spanX * scale) / 2;
    final offY = (size.height - spanY * scale) / 2;

    Offset toOffset(GeoPoint p) => Offset(
          offX + (p.longitude - minLng) * cosLat * scale,
          offY + (maxLat - p.latitude) * scale,
        );

    final step = math.max(1, route.length ~/ 200);
    final path = Path()..moveTo(toOffset(route.first).dx, toOffset(route.first).dy);
    for (var i = step; i < route.length; i += step) {
      final o = toOffset(route[i]);
      path.lineTo(o.dx, o.dy);
    }
    final end = toOffset(route.last);
    path.lineTo(end.dx, end.dy);

    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(toOffset(route.first), 3.5, Paint()..color = AppColors.secondary);
    canvas.drawCircle(end, 3.5, Paint()..color = AppColors.primaryDark);
  }

  @override
  bool shouldRepaint(covariant _RoutePainter oldDelegate) =>
      !identical(oldDelegate.route, route);
}
