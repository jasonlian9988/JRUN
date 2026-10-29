import 'package:flutter/material.dart';
import '../theme/app_text.dart';

/// A number with an optional small unit after it ("6'07" /km", "11.47 km").
///
/// The whole thing shrinks to fit instead of truncating, so a narrow screen
/// or a larger system font never turns a value into "6'...".
class StatValue extends StatelessWidget {
  const StatValue({
    super.key,
    required this.value,
    required this.valueStyle,
    this.unit,
    this.unitStyle,
    this.trailing,
    this.alignment = Alignment.centerLeft,
  });

  final String value;
  final TextStyle valueStyle;
  final String? unit;

  /// Defaults to [AppText.bodySm].
  final TextStyle? unitStyle;

  /// Shown after the unit (e.g. the streak flame).
  final Widget? trailing;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(value, maxLines: 1, softWrap: false, style: valueStyle),
          if (unit != null) ...[
            const SizedBox(width: 3),
            Text(unit!,
                maxLines: 1, softWrap: false, style: unitStyle ?? AppText.bodySm),
          ],
          if (trailing != null) ...[
            const SizedBox(width: 4),
            trailing!,
          ],
        ],
      ),
    );
  }
}
