import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/painting/app_icon.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/big_field.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/tappable.dart';
import '../../domain/phone/country.dart';
import '../../domain/phone/phone_number.dart';
import '../../state/account.dart';
import '../../state/app_scope.dart';

/// Numéro de téléphone : pays, puis chiffres, mis en forme et vérifiés.
class PhoneScreen extends StatefulWidget {
  const PhoneScreen({super.key});

  @override
  State<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<PhoneScreen> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Le pays a pu changer sur l'écran de choix : remettre en forme.
    final text = context.app.account.phone.formatted;
    if (!_controller.text.startsWith('+') && _controller.text != text) {
      _controller.text = text;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final app = context.app;
    final s = context.s;
    final account = app.account;
    if (account.busy) return;
    final country = account.country.name(app.session.language);
    final issue = account.phone.issue;
    if (issue != null) {
      return setState(() => _error = s.phoneIssue(issue, country));
    }
    final failure = await account.requestCode();
    if (!mounted) return;
    setState(() => _error = failure == null ? null : s.failure(failure));
    if (failure == null) context.push(Routes.code);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final account = context.app.account;
    final changing = account.changingPhone;
    return QuestionPage(
      step: 1,
      title: changing ? s.newPhoneTitle : s.phoneTitle,
      subtitle: changing ? s.newPhoneBody : s.phoneBody,
      body: [
        BigField(
          label: s.phoneLabel,
          hint: account.country.example,
          controller: _controller,
          // Un numéro entier tient aussi sur les écrans de 320 pixels.
          fontSize: MediaQuery.sizeOf(context).width < 350 ? 20 : 24,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          formatters: [
            _PhoneFormatter(
              country: () => account.country,
              onNumber: account.setPhone,
            ),
          ],
          error: _error,
          leading: const _CountryButton(),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _submit(),
        ),
      ],
      actions: [
        PrimaryButton(s.receiveCode, busy: account.busy, onTap: _submit),
      ],
    );
  }
}

/// Drapeau et indicatif, qui ouvrent la liste des pays.
class _CountryButton extends StatelessWidget {
  const _CountryButton();

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final country = app.account.country;
    return Tappable(
      onTap: () => context.push(Routes.country),
      label: context.s.countryButton(
        country.name(app.session.language),
        country.dialCode,
      ),
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.only(left: 14, right: 10),
          decoration: const BoxDecoration(
            color: AppColors.thread,
            borderRadius: BorderRadius.horizontal(left: Radius.circular(6)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CountryFlag(country),
              const SizedBox(width: 8),
              AppLabel(
                '+${country.dialCode}',
                size: 19,
                weight: FontWeight.w700,
              ),
              const SizedBox(width: 4),
              const RotatedBox(
                quarterTurns: 1,
                child: AppIcon(WarugalIcons.next, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CountryFlag extends StatelessWidget {
  const CountryFlag(this.country, {super.key});

  final Country country;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Text(
      country.flag,
      textScaler: TextScaler.noScaling,
      style: const TextStyle(fontSize: 26, height: 1.1),
    ),
  );
}

/// Groupe les chiffres pendant la frappe et reconnaît un numéro international
/// collé ou proposé par le téléphone.
class _PhoneFormatter extends TextInputFormatter {
  const _PhoneFormatter({required this.country, required this.onNumber});

  final ValueGetter<Country> country;
  final ValueChanged<PhoneNumber> onNumber;

  /// Longueur maximale d'un numéro international, indicatif compris.
  static const _maxInternational = 15;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var number = PhoneNumber.parse(newValue.text, country());
    if (newValue.text.trimLeft().startsWith('+') && !number.isValid) {
      // Indicatif en cours de frappe : on attend un numéro complet.
      final digits = PhoneNumber.digitsOf(newValue.text);
      if (digits.length > _maxInternational) return oldValue;
      onNumber(number);
      final text = '+$digits';
      return TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
    final limit = number.country.maxDigits + number.country.trunk.length;
    if (number.digits.length > limit) {
      number = PhoneNumber(number.country, number.digits.substring(0, limit));
    }
    onNumber(number);
    return _withCursor(number.formatted, newValue);
  }

  /// Garde le curseur après le même chiffre malgré les espaces ajoutés.
  static TextEditingValue _withCursor(String text, TextEditingValue typed) {
    final end = typed.selection.end;
    var digits = end < 0
        ? text.length
        : PhoneNumber.digitsOf(typed.text.substring(0, end)).length;
    var offset = 0;
    while (offset < text.length && digits > 0) {
      if (text[offset] != ' ') digits--;
      offset++;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}

/// Code reçu par SMS.
class CodeScreen extends StatefulWidget {
  const CodeScreen({super.key});

  static const digits = 6;

  /// Attente avant de pouvoir redemander un SMS.
  static const resendDelay = 60;

  @override
  State<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends State<CodeScreen> {
  final _controller = TextEditingController();
  String? _error;
  int _wait = CodeScreen.resendDelay;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startWait();
  }

  void _startWait() {
    _timer?.cancel();
    _wait = CodeScreen.resendDelay;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _wait--);
      if (_wait == 0) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final app = context.app;
    final s = context.s;
    if (app.account.busy) return;
    if (_controller.text.length != CodeScreen.digits) {
      return setState(() => _error = s.codeIncomplete);
    }
    final changing = app.account.changingPhone;
    var (:failure, :hasProfile) = await app.account.verify(_controller.text);
    if (failure == null && hasProfile && !changing) failure = await app.enter();
    if (!mounted) return;
    if (failure != null) {
      _controller.clear();
      return setState(() => _error = s.failure(failure!));
    }
    if (changing) {
      // Retour aux réglages, d'où le changement est parti.
      Navigator.of(context).popUntil(
        (route) => route.settings.name == Routes.safety || route.isFirst,
      );
      app.inform(s.phoneChanged);
      return;
    }
    hasProfile ? context.goHome(Routes.meet) : context.push(Routes.gender);
  }

  Future<void> _resend() async {
    final failure = await context.app.account.requestCode();
    if (!mounted) return;
    setState(() {
      _error = failure == null ? null : context.s.failure(failure);
      _startWait();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final account = context.app.account;
    return QuestionPage(
      step: 2,
      title: s.codeTitle,
      subtitle: account.phone.isValid
          ? s.codeSentTo(account.phone.international)
          : s.codeBody,
      body: [
        BigField(
          label: s.codeLabel,
          hint: '0' * CodeScreen.digits,
          controller: _controller,
          height: 84,
          fontSize: 38,
          letterSpacing: 12,
          centered: true,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          formatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(CodeScreen.digits),
          ],
          error: _error,
          onChanged: (code) {
            if (_error != null) setState(() => _error = null);
            if (code.length == CodeScreen.digits) unawaited(_verify());
          },
          onSubmitted: (_) => _verify(),
        ),
        const SizedBox(height: 12),
        if (_wait > 0)
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              child: AppLabel.muted(s.resendIn(_wait), align: TextAlign.center),
            ),
          )
        else
          TextAction(s.resendCode, color: AppColors.thioup, onTap: _resend),
      ],
      actions: [PrimaryButton(s.next, busy: account.busy, onTap: _verify)],
    );
  }
}

/// Changer de numéro : les écrans du numéro et du code, pour le nouveau
/// numéro. Quitter sans confirmer garde l'ancien.
class ChangePhoneScreen extends StatefulWidget {
  const ChangePhoneScreen({super.key});

  @override
  State<ChangePhoneScreen> createState() => _ChangePhoneScreenState();
}

class _ChangePhoneScreenState extends State<ChangePhoneScreen> {
  late final Account _account = context.app.account;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _account.startPhoneChange();
    });
  }

  @override
  void dispose() {
    _account.cancelPhoneChange();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const PhoneScreen();
}
