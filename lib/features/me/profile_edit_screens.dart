import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/motion/entrance.dart';
import '../../core/painting/app_icon.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/tappable.dart';
import '../../core/widgets/toggle_tile.dart';
import '../../domain/member.dart';
import '../../domain/profile.dart';
import '../../state/app_scope.dart';
import '../../state/session.dart';

/// Modifier son profil après l'inscription. Le genre ne change pas.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final Session _session = context.app.session;
  late final _name = TextEditingController(text: _session.firstName);
  late final _occupation = TextEditingController(text: _session.occupation);
  late final _quote = TextEditingController(text: _session.quote);
  late int _age = _session.age;
  late MaritalStatus _status = _session.status;
  late MarriageDelay _delay = _session.delay;
  late Practice? _practice = _session.practice;
  late int _children = _session.children ?? 0;
  late bool _family = _session.familyInformed ?? true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _occupation.dispose();
    _quote.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final app = context.app;
    final s = context.s;
    if (_name.text.trim().isEmpty) {
      return setState(() => _error = s.firstNameRequired);
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    app.session.setDetails(
      firstName: _name.text,
      age: _age,
      status: _status,
      delay: _delay,
      occupation: _occupation.text,
      quote: _quote.text,
      practice: _practice,
      children: _children,
      familyInformed: _family,
    );
    final failure = await app.saveProfile();
    if (!mounted) return;
    setState(() => _busy = false);
    if (app.check(failure)) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return DetailPage(
      title: s.editProfile,
      body: [
        _TextInput(
          label: s.firstName,
          controller: _name,
          maxLength: 24,
          error: _error,
          capitalization: TextCapitalization.words,
        ),
        _Stepper(
          label: s.age,
          value: _age,
          min: Session.minAge,
          max: Session.maxAge,
          onChanged: (value) => setState(() => _age = value),
        ),
        _TextInput(
          label: s.fieldOccupation,
          hint: s.occupationHint,
          controller: _occupation,
          maxLength: 80,
        ),
        _TextInput(
          label: s.fieldQuote,
          hint: s.quoteHint,
          controller: _quote,
          maxLength: 300,
          lines: 3,
        ),
        _Chips<MaritalStatus>(
          label: s.statusTitle,
          value: _status,
          options: {
            MaritalStatus.never: s.statusNever,
            MaritalStatus.divorced: s.statusDivorced,
            MaritalStatus.widowed: s.statusWidowed,
            MaritalStatus.married: s.statusMarried,
          },
          onChanged: (value) => setState(() => _status = value),
        ),
        _Chips<MarriageDelay>(
          label: s.delayTitle,
          value: _delay,
          options: {
            MarriageDelay.asap: s.delayAsap,
            MarriageDelay.withinYear: s.delayYear,
            MarriageDelay.oneOrTwoYears: s.delayTwoYears,
          },
          onChanged: (value) => setState(() => _delay = value),
        ),
        _Chips<Practice>(
          label: s.factPractice,
          value: _practice,
          options: {for (final p in Practice.values) p: s.practiceName(p)},
          onChanged: (value) => setState(() => _practice = value),
        ),
        _Stepper(
          label: s.factChildren,
          value: _children,
          min: 0,
          max: 20,
          onChanged: (value) => setState(() => _children = value),
        ),
        ToggleTile(
          title: s.familyInformedLabel,
          detail: s.familyInformedNote,
          value: _family,
          onChanged: () => setState(() => _family = !_family),
        ),
      ],
      footer: [
        PrimaryButton(
          s.save,
          busy: _busy,
          onTap: _busy ? null : () => unawaited(_save()),
        ),
      ],
    );
  }
}

/// Âges recherchés : chaque borne peut rester sans limite.
class SeekingScreen extends StatefulWidget {
  const SeekingScreen({super.key});

  @override
  State<SeekingScreen> createState() => _SeekingScreenState();
}

class _SeekingScreenState extends State<SeekingScreen> {
  late int? _min = context.app.session.seeking.minAge;
  late int? _max = context.app.session.seeking.maxAge;
  bool _busy = false;

  Future<void> _save() async {
    final app = context.app;
    setState(() => _busy = true);
    final failure = await app.saveSeeking((minAge: _min, maxAge: _max));
    if (!mounted) return;
    setState(() => _busy = false);
    if (app.check(failure)) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final age = context.app.session.age;
    Widget bound(
      String label,
      int? value,
      int fallback,
      ValueChanged<int?> onChanged,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Stepper(
          label: label,
          value: value ?? fallback,
          min: Session.minAge,
          max: Session.maxAge,
          enabled: value != null,
          onChanged: onChanged,
        ),
        const SizedBox(height: 6),
        ToggleTile(
          title: s.noLimit,
          detail: '',
          value: value == null,
          onChanged: () => onChanged(value == null ? fallback : null),
        ),
      ],
    );
    return DetailPage(
      title: s.seekingTitle,
      body: [
        AppLabel.muted(s.seekingBody),
        AppLabel(
          s.seekingNote(_min, _max),
          size: 20,
          weight: FontWeight.w700,
          liveRegion: true,
        ),
        bound(s.seekingFrom, _min, (age - 7).clamp(18, 99), (value) {
          setState(() {
            _min = value;
            if (value != null && _max != null && _max! < value) _max = value;
          });
        }),
        bound(s.seekingTo, _max, (age + 7).clamp(18, 99), (value) {
          setState(() {
            _max = value;
            if (value != null && _min != null && _min! > value) _min = value;
          });
        }),
      ],
      footer: [
        PrimaryButton(
          s.save,
          busy: _busy,
          onTap: _busy ? null : () => unawaited(_save()),
        ),
      ],
    );
  }
}

/// Compte suspendu : la raison, et ce qui reste possible.
class SuspendedScreen extends StatefulWidget {
  const SuspendedScreen({super.key});

  @override
  State<SuspendedScreen> createState() => _SuspendedScreenState();
}

class _SuspendedScreenState extends State<SuspendedScreen> {
  bool _confirming = false;

  Future<void> _delete() async {
    if (!_confirming) return setState(() => _confirming = true);
    final app = context.app;
    if (!app.check(await app.deleteAccount())) return;
    if (mounted) context.goHome(Routes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.app;
    final note = app.session.suspensionNote;
    return AppPage(
      child: FillColumn(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
        children: [
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: PopIn(child: AppIcon(WarugalIcons.privacy, size: 56)),
          ),
          const SizedBox(height: 20),
          AppLabel(s.suspendedTitle, size: 28, weight: FontWeight.w700),
          const SizedBox(height: 12),
          AppLabel.muted(s.suspendedBody),
          if (note != null && note.isNotEmpty) ...[
            const SizedBox(height: 12),
            AppLabel(s.suspendedReason(note), weight: FontWeight.w600),
          ],
          const Spacer(),
          const SizedBox(height: 16),
          PrimaryButton(
            s.talkToUs,
            icon: WarugalIcons.help,
            onTap: () => context.push(Routes.contact),
          ),
          TextAction(s.signOut, onTap: () => unawaited(app.signOut())),
          TextAction(
            _confirming ? s.confirmDelete : s.deleteAccount,
            color: AppColors.kola,
            onTap: () => unawaited(_delete()),
          ),
        ],
      ),
    );
  }
}

/// Champ de texte simple, avec son libellé au-dessus.
class _TextInput extends StatelessWidget {
  const _TextInput({
    required this.label,
    required this.controller,
    required this.maxLength,
    this.hint,
    this.lines = 1,
    this.error,
    this.capitalization = TextCapitalization.sentences,
  });

  final String label;
  final String? hint;
  final TextEditingController controller;
  final int maxLength;
  final int lines;
  final String? error;
  final TextCapitalization capitalization;

  @override
  Widget build(BuildContext context) {
    final style = AppText.body(size: 18, height: 1.3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppLabel(label, size: 15, weight: FontWeight.w600),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: error == null ? AppColors.fieldBorder : AppColors.kola,
              width: 1.5,
            ),
          ),
          // Le champ de saisie demande une surface Material.
          child: Material(
            type: MaterialType.transparency,
            child: TextField(
              controller: controller,
              minLines: lines,
              maxLines: lines == 1 ? 1 : lines + 3,
              maxLength: maxLength,
              textCapitalization: capitalization,
              style: style,
              decoration: InputDecoration.collapsed(
                hintText: hint,
                hintStyle: style.copyWith(color: AppColors.placeholder),
              ).copyWith(counterText: ''),
            ),
          ),
        ),
        if (error case final error?) ...[
          const SizedBox(height: 4),
          AppLabel(error, size: 14, color: AppColors.kola, liveRegion: true),
        ],
      ],
    );
  }
}

/// Un nombre, avec « moins » et « plus ».
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.enabled = true,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget button(String sign, int next) {
      final active = enabled && next >= min && next <= max;
      return Tappable(
        onTap: active ? () => onChanged(next) : null,
        label: '$label $sign',
        focusRadius: 24,
        child: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.indigo : AppColors.thread,
            shape: BoxShape.circle,
          ),
          child: AppLabel(
            sign,
            size: 24,
            weight: FontWeight.w700,
            color: active ? AppColors.white : AppColors.muted,
          ),
        ),
      );
    }

    return Row(
      children: [
        Expanded(child: AppLabel(label, size: 17, weight: FontWeight.w600)),
        button('−', value - 1),
        SizedBox(
          width: 64,
          child: AppLabel(
            '$value',
            size: 22,
            weight: FontWeight.w700,
            align: TextAlign.center,
            color: enabled ? AppColors.indigo : AppColors.muted,
            liveRegion: true,
          ),
        ),
        button('+', value + 1),
      ],
    );
  }
}

/// Un choix parmi quelques étiquettes.
class _Chips<T> extends StatelessWidget {
  const _Chips({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppLabel(label, size: 15, weight: FontWeight.w600),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final MapEntry(key: option, value: text) in options.entries)
            Semantics(
              selected: option == value,
              button: true,
              child: Tappable(
                onTap: () => onChanged(option),
                focusRadius: 20,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: option == value
                        ? AppColors.indigo
                        : AppColors.thread,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: AppLabel(
                    text,
                    size: 16,
                    weight: FontWeight.w600,
                    color: option == value ? AppColors.white : AppColors.indigo,
                  ),
                ),
              ),
            ),
        ],
      ),
    ],
  );
}
