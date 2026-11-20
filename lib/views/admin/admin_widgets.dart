import 'package:flutter/material.dart';
import '../../domain/event_rules.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/pressable_scale.dart';

/// Pill with the STORED status of an event (the admin's value).
class EventStatusChip extends StatelessWidget {
  const EventStatusChip({super.key, required this.status});

  final EventStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = switch (status) {
      EventStatus.open => ('Open', AppColors.secondary, AppColors.sageTint),
      EventStatus.closed =>
        ('Closed', AppColors.onSurfaceVariant, AppColors.hairline),
      EventStatus.cancelled =>
        ('Cancelled', AppColors.coral, AppColors.coralTint),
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

/// Quiet outlined label ("Past", "Deadline passed").
class MutedTag extends StatelessWidget {
  const MutedTag(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Text(label,
          style: AppText.labelCaption.copyWith(color: AppColors.muted)),
    );
  }
}

/// Filter pill (same look as the Progress metric chips on Home).
class AdminFilterChip extends StatelessWidget {
  const AdminFilterChip({
    super.key,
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
      child: PressableScale(
        onTap: onTap,
        builder: (context, tap) => GestureDetector(
          onTap: tap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? AppColors.ink : AppColors.surface,
              borderRadius: BorderRadius.circular(999),
              border:
                  Border.all(color: selected ? AppColors.ink : AppColors.hairline),
            ),
            child: Text(
              label,
              style: AppText.labelUnit.copyWith(
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

OutlineInputBorder _border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: width),
    );

/// The field look of the app's forms (see AuthTextField), without an icon
/// and with an error text that comes from the ViewModel.
InputDecoration adminFieldDecoration({
  String? hint,
  String? errorText,
  Widget? suffix,
}) =>
    InputDecoration(
      hintText: hint,
      hintStyle: AppText.bodyMd.copyWith(color: AppColors.mutedSoft),
      suffixIcon: suffix,
      errorText: errorText,
      errorMaxLines: 3,
      errorStyle: AppText.bodyMd
          .copyWith(color: AppColors.error, fontSize: 12, height: 16 / 12),
      counterStyle: AppText.labelCaption.copyWith(color: AppColors.muted),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      border: _border(AppColors.outlineSoft, 1),
      enabledBorder: _border(AppColors.outlineSoft, 1),
      focusedBorder: _border(AppColors.primary, 2),
      errorBorder: _border(AppColors.error, 1),
      focusedErrorBorder: _border(AppColors.error, 2),
    );

/// Label above a field. Required fields get a "*".
class AdminFieldLabel extends StatelessWidget {
  const AdminFieldLabel(this.label, {super.key, this.required = false});

  final String label;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, right: 4, bottom: 6),
      child: Text(required ? '$label *' : label, style: AppText.labelUnit),
    );
  }
}

/// Text field of the event form.
class AdminTextField extends StatelessWidget {
  const AdminTextField({
    super.key,
    required this.label,
    required this.controller,
    required this.onChanged,
    this.required = false,
    this.errorText,
    this.hint,
    this.keyboardType,
    this.maxLines = 1,
    this.maxLength,
    this.enabled = true,
  });

  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool required;
  final String? errorText;
  final String? hint;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? maxLength;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AdminFieldLabel(label, required: required),
        TextField(
          controller: controller,
          onChanged: onChanged,
          enabled: enabled,
          keyboardType: keyboardType,
          minLines: maxLines > 1 ? 3 : 1,
          maxLines: maxLines,
          maxLength: maxLength,
          style: AppText.bodyMd,
          cursorColor: AppColors.primary,
          decoration: adminFieldDecoration(hint: hint, errorText: errorText),
        ),
      ],
    );
  }
}

/// A field that opens a picker when tapped (the dates).
class AdminTapField extends StatelessWidget {
  const AdminTapField({
    super.key,
    required this.label,
    required this.text,
    required this.placeholder,
    required this.onTap,
    required this.icon,
    this.required = false,
    this.errorText,
    this.onClear,
    this.clearTooltip,
  });

  final String label;

  /// Null shows [placeholder].
  final String? text;
  final String placeholder;
  final VoidCallback? onTap;
  final IconData icon;
  final bool required;
  final String? errorText;

  /// Shows a clear button instead of [icon] when set and [text] is not null.
  final VoidCallback? onClear;
  final String? clearTooltip;

  @override
  Widget build(BuildContext context) {
    final value = text;
    final suffix = value != null && onClear != null
        ? IconButton(
            tooltip: clearTooltip,
            onPressed: onClear,
            icon: const Icon(Icons.close, size: 20, color: AppColors.muted),
          )
        : Icon(icon, size: 20, color: AppColors.muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AdminFieldLabel(label, required: required),
        Semantics(
          button: true,
          label: '$label: ${value ?? placeholder}',
          excludeSemantics: true,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: InputDecorator(
              isEmpty: false,
              decoration:
                  adminFieldDecoration(errorText: errorText, suffix: suffix),
              child: Text(
                value ?? placeholder,
                style: value == null
                    ? AppText.bodyMd.copyWith(color: AppColors.mutedSoft)
                    : AppText.bodyMd,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Open | Closed | Cancelled (same look as the Week | Month toggle on Home).
class StatusSegments extends StatelessWidget {
  const StatusSegments({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final EventStatus value;
  final ValueChanged<EventStatus> onChanged;
  final bool enabled;

  static String labelOf(EventStatus s) => switch (s) {
        EventStatus.open => 'Open',
        EventStatus.closed => 'Closed',
        EventStatus.cancelled => 'Cancelled',
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.hairline,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          for (final s in EventStatus.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: s == value,
                child: PressableScale(
                  onTap: enabled ? () => onChanged(s) : null,
                  builder: (context, tap) => GestureDetector(
                    onTap: tap,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: s == value ? AppColors.surface : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        labelOf(s),
                        style: AppText.labelUnit.copyWith(
                          fontWeight: FontWeight.w600,
                          color: s == value ? AppColors.ink : AppColors.muted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
