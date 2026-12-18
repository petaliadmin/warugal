import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../../core/painting/app_icon.dart';
import '../../core/painting/scenes.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/headline.dart';
import '../../core/widgets/pages.dart';
import '../../domain/failure.dart';
import '../../domain/identity.dart';
import '../../state/app_scope.dart';

enum _IdentityStep { intro, selfie, sending }

/// Vérification d'identité : la pièce, puis un selfie, regardés par une
/// personne de l'équipe. Avec les données fictives, rien n'est envoyé.
///
/// Pendant l'inscription, « Plus tard » mène aux profils ; depuis « Moi »,
/// l'écran montre où en est la vérification.
class IdentityScreen extends StatefulWidget {
  const IdentityScreen({super.key});

  @override
  State<IdentityScreen> createState() => _IdentityScreenState();
}

class _IdentityScreenState extends State<IdentityScreen> {
  _IdentityStep _step = _IdentityStep.intro;
  Uint8List? _document;

  /// Vrai quand le membre a demandé à recommencer après un refus.
  bool _again = false;

  void _leave() {
    final app = context.app;
    if (app.registered && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      context.goHome(Routes.meet);
    }
  }

  Future<void> _takeDocument() async {
    final app = context.app;
    if (!app.connected) return context.goHome(Routes.meet);
    final document = await _pick(front: false);
    if (document == null || !mounted) return;
    setState(() {
      _document = document;
      _step = _IdentityStep.selfie;
    });
  }

  Future<void> _takeSelfie() async {
    final app = context.app;
    final selfie = await _pick(front: true);
    final document = _document;
    if (selfie == null || document == null || !mounted) return;
    setState(() => _step = _IdentityStep.sending);
    final failure = await app.submitIdentity(document, selfie);
    if (!mounted) return;
    setState(() {
      _step = failure == null ? _IdentityStep.intro : _IdentityStep.selfie;
      _again = false;
      if (failure == null) _document = null;
    });
    app.check(failure);
  }

  Future<Uint8List?> _pick({required bool front}) async {
    try {
      return await context.app.device.photos.pick(camera: true, front: front);
    } on Exception {
      if (mounted) context.app.check(Failure.invalidMedia);
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.app;
    final status = app.session.identity;
    final showStatus =
        app.connected &&
        !_again &&
        _step == _IdentityStep.intro &&
        status.state != IdentityState.none;
    if (showStatus) return _status(context, status);
    if (_step != _IdentityStep.intro) return _selfie(context);

    Widget step(WarugalIconData icon, String title, String detail) => Row(
      children: [
        AppIcon(icon, size: 36),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppLabel(title, size: 19, weight: FontWeight.w700),
              AppLabel.muted(detail),
            ],
          ),
        ),
      ],
    );
    return _ImageTopPage(
      image: Illustration(
        const IdentityScene(),
        label: s.idImage,
        height: 290 * heroScale(context),
      ),
      gap: 28,
      bottom: 28,
      children: [
        Headline(s.idTitle),
        const SizedBox(height: 20),
        step(WarugalIcons.documents, s.idDocument, s.idDocumentNote),
        const SizedBox(height: 16),
        step(WarugalIcons.me, s.idFace, s.idFaceNote),
        const SizedBox(height: 20),
        _ErasedNote(s.idErased),
        const Spacer(),
        const SizedBox(height: 16),
        PrimaryButton(
          s.takePhoto,
          icon: WarugalIcons.verifiedId,
          onTap: () => unawaited(_takeDocument()),
        ),
        if (app.connected) TextAction(s.later, onTap: _leave),
      ],
    );
  }

  /// Deuxième photo : le visage.
  Widget _selfie(BuildContext context) {
    final s = context.s;
    final sending = _step == _IdentityStep.sending;
    return _ImageTopPage(
      image: Illustration(
        const IdentityScene(),
        label: s.idImage,
        height: 220 * heroScale(context),
      ),
      gap: 28,
      bottom: 28,
      children: [
        Headline(s.idSelfieTitle),
        const SizedBox(height: 12),
        AppLabel.muted(s.idSelfieBody),
        const SizedBox(height: 20),
        _ErasedNote(s.idErased),
        const Spacer(),
        const SizedBox(height: 16),
        PrimaryButton(
          s.takeSelfie,
          icon: WarugalIcons.me,
          busy: sending,
          onTap: sending ? null : () => unawaited(_takeSelfie()),
        ),
        TextAction(
          s.startAgain,
          onTap: sending
              ? null
              : () => setState(() {
                  _document = null;
                  _step = _IdentityStep.intro;
                  _again = true;
                }),
        ),
      ],
    );
  }

  /// Vérification envoyée, acceptée ou à refaire.
  Widget _status(BuildContext context, IdentityStatus status) {
    final s = context.s;
    final (title, body) = switch (status.state) {
      IdentityState.approved => (s.idApprovedTitle, s.idApprovedBody),
      IdentityState.rejected => (
        s.idRejectedTitle,
        s.idRejectedBody(status.note),
      ),
      _ => (s.idPendingTitle, s.idPendingBody),
    };
    return _ImageTopPage(
      image: Illustration(
        const IdentityScene(),
        label: s.idImage,
        height: 260 * heroScale(context),
      ),
      gap: 28,
      bottom: 28,
      children: [
        Headline(title),
        const SizedBox(height: 12),
        AppLabel.muted(body),
        const Spacer(),
        const SizedBox(height: 16),
        if (status.state == IdentityState.rejected)
          PrimaryButton(
            s.startAgain,
            icon: WarugalIcons.verifiedId,
            onTap: () => setState(() => _again = true),
          ),
        PrimaryButton(
          s.next,
          background: status.state == IdentityState.rejected
              ? AppColors.white
              : AppColors.indigo,
          foreground: status.state == IdentityState.rejected
              ? AppColors.indigo
              : AppColors.white,
          onTap: _leave,
        ),
      ],
    );
  }
}

/// Rappel : les photos sont effacées après le contrôle.
class _ErasedNote extends StatelessWidget {
  const _ErasedNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: AppColors.thread,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      children: [
        const AppIcon(WarugalIcons.privacy, size: 28),
        const SizedBox(width: 12),
        Expanded(child: AppLabel(text)),
      ],
    ),
  );
}

class _ImageTopPage extends StatelessWidget {
  const _ImageTopPage({
    required this.image,
    required this.gap,
    required this.bottom,
    required this.children,
  });

  final Widget image;
  final double gap;
  final double bottom;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppPage(
    child: Stack(
      children: [
        FillColumn(
          safeTop: false,
          padding: EdgeInsets.only(bottom: bottom),
          children: [
            image,
            SizedBox(height: gap),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ],
        ),
        const FloatingBack(),
      ],
    ),
  );
}
