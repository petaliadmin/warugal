import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/big_field.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/pages.dart';
import '../../state/app_scope.dart';

/// Numéro de téléphone. Les données étant fictives, rien n'est envoyé.
class PhoneScreen extends StatelessWidget {
  const PhoneScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    void next() => context.push(Routes.code);
    return QuestionPage(
      step: 1,
      title: s.phoneTitle,
      subtitle: s.phoneBody,
      body: [
        BigField(
          label: s.phoneLabel,
          hint: '+221 77 000 00 00',
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          formatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
            LengthLimitingTextInputFormatter(20),
          ],
          onSubmitted: (_) => next(),
        ),
      ],
      actions: [PrimaryButton(s.receiveCode, onTap: next)],
    );
  }
}

/// Code reçu par SMS.
class CodeScreen extends StatefulWidget {
  const CodeScreen({super.key});

  @override
  State<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends State<CodeScreen> {
  bool _resent = false;

  void _next() => context.push(Routes.gender);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return QuestionPage(
      step: 2,
      title: s.codeTitle,
      subtitle: s.codeBody,
      body: [
        BigField(
          label: s.codeLabel,
          hint: '0000',
          height: 84,
          fontSize: 40,
          letterSpacing: 22,
          centered: true,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          formatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
          ],
          onChanged: (code) {
            if (code.length == 4) _next();
          },
        ),
        const SizedBox(height: 12),
        if (_resent)
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              child: AppLabel(
                s.codeSent,
                weight: FontWeight.w600,
                liveRegion: true,
              ),
            ),
          )
        else
          TextAction(
            s.resendCode,
            color: AppColors.thioup,
            onTap: () => setState(() => _resent = true),
          ),
      ],
      actions: [PrimaryButton(s.next, onTap: _next)],
    );
  }
}
