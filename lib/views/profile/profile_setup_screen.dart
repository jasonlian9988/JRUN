import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../domain/weekly_goal.dart';
import '../../models/user_profile.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/profile_setup_viewmodel.dart';
import '../../widgets/auth_widgets.dart';

/// Shown once after registration, until users/{uid} exists.
/// Only the display name is required; age, height, weight and the weekly goal
/// are optional.
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({
    super.key,
    required this.onSaved,
    this.initial,
    this.isEdit = false,
  });

  final ValueChanged<UserProfile> onSaved;

  /// Existing profile used to pre-fill the form when [isEdit] is true.
  final UserProfile? initial;
  final bool isEdit;

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _ageCtl = TextEditingController();
  final _heightCtl = TextEditingController();
  final _weightCtl = TextEditingController();
  final _goalCtl = TextEditingController();
  final _goalFormKey = GlobalKey<FormState>();

  bool _nameValid = false;
  bool _ageBad = false;
  bool _heightBad = false;
  bool _weightBad = false;
  String? _statsError;

  int? _age;
  double? _heightCm;
  double? _weightKg;
  double? _weeklyGoalKm;

  // Off until the first failed Save, so "12." is not flagged while typing.
  AutovalidateMode _goalValidate = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    if (p != null) {
      _name.text = p.displayName;
      _nameValid = true;
      if (p.age != null) _ageCtl.text = p.age.toString();
      if (p.heightCm != null) _heightCtl.text = _plain(p.heightCm!);
      if (p.weightKg != null) _weightCtl.text = _plain(p.weightKg!);
      if (p.weeklyGoalKm != null) _goalCtl.text = _plain(p.weeklyGoalKm!);
    }
  }

  String _plain(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  void dispose() {
    _name.dispose();
    _ageCtl.dispose();
    _heightCtl.dispose();
    _weightCtl.dispose();
    _goalCtl.dispose();
    super.dispose();
  }

  String? _validateName(String? v) {
    final s = v?.trim() ?? '';
    if (s.length < 2) return 'Use at least 2 characters.';
    if (s.length > 20) return 'Use 20 characters or fewer.';
    if (s.contains('@')) return "Please don't use an email address.";
    return null;
  }

  String? _validateGoal(String? v) {
    final r = parseWeeklyGoal(v ?? '');
    return r is WeeklyGoalInvalid ? r.message : null;
  }

  /// Validates the weekly goal field and keeps its value (null = no goal).
  bool _readGoal() {
    final ok = _goalFormKey.currentState!.validate();
    if (!ok) {
      setState(() => _goalValidate = AutovalidateMode.onUserInteraction);
      final ctx = _goalFormKey.currentContext;
      if (ctx != null) Scrollable.ensureVisible(ctx);
      return false;
    }
    final r = parseWeeklyGoal(_goalCtl.text);
    _weeklyGoalKm = r is WeeklyGoalValid ? r.km : null;
    return true;
  }

  /// Parses the optional stats. Empty is fine; out-of-range is an error.
  bool _readStats() {
    int? age;
    double? height;
    double? weight;
    String? error;
    var ageBad = false;
    var heightBad = false;
    var weightBad = false;

    final a = _ageCtl.text.trim();
    if (a.isNotEmpty) {
      age = int.tryParse(a);
      if (age == null || age < 10 || age > 100) {
        ageBad = true;
        error ??= 'Age must be between 10 and 100.';
      }
    }

    final h = _heightCtl.text.trim().replaceAll(',', '.');
    if (h.isNotEmpty) {
      height = double.tryParse(h);
      if (height == null || height < 100 || height > 250) {
        heightBad = true;
        error ??= 'Height must be between 100 and 250 cm.';
      }
    }

    final w = _weightCtl.text.trim().replaceAll(',', '.');
    if (w.isNotEmpty) {
      weight = double.tryParse(w);
      if (weight == null || weight < 20 || weight > 300) {
        weightBad = true;
        error ??= 'Weight must be between 20 and 300 kg.';
      }
    }

    setState(() {
      _ageBad = ageBad;
      _heightBad = heightBad;
      _weightBad = weightBad;
      _statsError = error;
    });
    if (error != null) return false;

    _age = age;
    _heightCm = height;
    _weightKg = weight;
    return true;
  }

  Future<void> _submit() async {
    final nameOk = _formKey.currentState!.validate();
    final statsOk = _readStats();
    final goalOk = _readGoal();
    if (!nameOk || !statsOk || !goalOk) return;
    FocusScope.of(context).unfocus();

    final profile = await context.read<ProfileSetupViewModel>().save(
          displayName: _name.text,
          age: _age,
          heightCm: _heightCm,
          weightKg: _weightKg,
          weeklyGoalKm: _weeklyGoalKm,
          base: widget.initial,
        );
    if (profile != null && mounted) widget.onSaved(profile);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileSetupViewModel>();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (widget.isEdit)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: CircleIconButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              )
            else
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: TextButton(
                    onPressed: vm.isSaving
                        ? null
                        : () => context.read<AuthViewModel>().logout(),
                    child: Text('Log out', style: AppText.link),
                  ),
                ),
              ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    Text(widget.isEdit ? 'Edit profile' : 'Set up your profile',
                        style: AppText.headlineLg),
                    const SizedBox(height: 6),
                    Text(
                      widget.isEdit
                          ? 'Update how you appear to other runners. '
                              'Everything except your name is optional.'
                          : 'Choose the name other runners will see. '
                              'Everything except your name is optional.',
                      style: AppText.bodyMuted,
                    ),
                    const SizedBox(height: 24),
                    Form(
                      key: _formKey,
                      child: AuthTextField(
                        label: 'Display name',
                        labelTrailing: const _RequiredChip(),
                        controller: _name,
                        icon: Icons.badge_outlined,
                        hint: 'e.g. FastAlex',
                        textInputAction: TextInputAction.next,
                        inputFormatters: [LengthLimitingTextInputFormatter(20)],
                        validator: _validateName,
                        onChanged: (v) {
                          final ok = _validateName(v) == null;
                          if (ok != _nameValid) setState(() => _nameValid = ok);
                        },
                        suffix: _nameValid
                            ? const Icon(Icons.check_circle,
                                size: 20, color: AppColors.secondary)
                            : null,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.military_tech_outlined,
                              size: 15, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Shown to other runners on the weekly leaderboard.',
                              style: AppText.bodySm,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Runner stats', style: AppText.labelUnit),
                          Text('Optional', style: AppText.labelCaption),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _StatTile(
                            label: 'Age',
                            unit: 'yrs',
                            hint: '28',
                            controller: _ageCtl,
                            keyboardType: TextInputType.number,
                            formatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(3),
                            ],
                            hasError: _ageBad,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatTile(
                            label: 'Height',
                            unit: 'cm',
                            hint: '175',
                            controller: _heightCtl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            formatters: [
                              FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.,]')),
                              LengthLimitingTextInputFormatter(5),
                            ],
                            hasError: _heightBad,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatTile(
                            label: 'Weight',
                            unit: 'kg',
                            hint: '68',
                            controller: _weightCtl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            formatters: [
                              FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.,]')),
                              LengthLimitingTextInputFormatter(5),
                            ],
                            hasError: _weightBad,
                          ),
                        ),
                      ],
                    ),
                    AuthErrorText(_statsError),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline,
                              size: 14, color: AppColors.muted),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'You can change these later in your profile.',
                              style: AppText.bodySm,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Form(
                      key: _goalFormKey,
                      autovalidateMode: _goalValidate,
                      child: AuthTextField(
                        label: 'Weekly goal (km)',
                        labelTrailing:
                            Text('Optional', style: AppText.labelCaption),
                        controller: _goalCtl,
                        icon: Icons.flag_outlined,
                        hint: '20',
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        textInputAction: TextInputAction.done,
                        inputFormatters: [LengthLimitingTextInputFormatter(8)],
                        validator: _validateGoal,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        'Optional. Your target distance per week (Mon-Sun).',
                        style: AppText.bodySm,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (vm.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AuthErrorText(vm.errorMessage),
                    ),
                  PillButton(
                    label: widget.isEdit ? 'Save changes' : 'Continue',
                    trailingIcon: widget.isEdit ? null : Icons.arrow_forward,
                    loading: vm.isSaving,
                    onPressed: _submit,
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

class _RequiredChip extends StatelessWidget {
  const _RequiredChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.tint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'Required',
        style: AppText.labelCaption.copyWith(color: AppColors.primaryDark),
      ),
    );
  }
}

/// Small card with a big number input, used for age / height / weight.
class _StatTile extends StatefulWidget {
  const _StatTile({
    required this.label,
    required this.unit,
    required this.hint,
    required this.controller,
    required this.keyboardType,
    required this.formatters,
    required this.hasError,
  });

  final String label;
  final String unit;
  final String hint;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final List<TextInputFormatter> formatters;
  final bool hasError;

  @override
  State<_StatTile> createState() => _StatTileState();
}

class _StatTileState extends State<_StatTile> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    final Color border = widget.hasError
        ? AppColors.error
        : focused
            ? AppColors.primary
            : AppColors.outlineSoft;

    return GestureDetector(
      onTap: _focus.requestFocus,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: border, width: (focused || widget.hasError) ? 2 : 1),
          boxShadow: AppShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(widget.label,
                    style: AppText.labelCaption
                        .copyWith(fontWeight: FontWeight.w700)),
                Text('Opt',
                    style: AppText.labelCaption
                        .copyWith(fontSize: 9, fontWeight: FontWeight.w500)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focus,
                    keyboardType: widget.keyboardType,
                    inputFormatters: widget.formatters,
                    style: AppText.telemetrySm,
                    cursorColor: AppColors.primary,
                    decoration: InputDecoration.collapsed(
                      hintText: widget.hint,
                      hintStyle: AppText.telemetrySm
                          .copyWith(color: AppColors.outlineVariant),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Text(widget.unit, style: AppText.labelUnit),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
