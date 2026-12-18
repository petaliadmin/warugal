import 'package:flutter/widgets.dart';

import '../../core/painting/app_icon.dart';
import '../../core/painting/portrait_styles.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/portrait.dart';
import '../../core/widgets/tappable.dart';
import '../../state/app_scope.dart';

/// Prendre ou choisir sa photo. Elle est réduite sur le téléphone avant
/// l'envoi, pour un réseau faible.
class PhotoActions extends StatefulWidget {
  const PhotoActions({super.key});

  @override
  State<PhotoActions> createState() => _PhotoActionsState();
}

class _PhotoActionsState extends State<PhotoActions> {
  bool _busy = false;

  Future<void> _choose({required bool camera}) async {
    final app = context.app;
    setState(() => _busy = true);
    final failure = await app.choosePhoto(camera: camera);
    if (!mounted) return;
    setState(() => _busy = false);
    app.check(failure);
  }

  Future<void> _retry() async {
    final app = context.app;
    setState(() => _busy = true);
    final failure = await app.retryPhoto();
    if (!mounted) return;
    setState(() => _busy = false);
    app.check(failure);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.app;
    // Choisie, mais pas encore partie : seulement une fois inscrit.
    final waiting =
        app.connected && app.account.signedIn && app.session.newPhoto != null;
    Widget choice(String text, WarugalIconData icon, {required bool camera}) =>
        Expanded(
          child: Tappable(
            onTap: _busy ? null : () => _choose(camera: camera),
            focusRadius: 8,
            child: Container(
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.thioup, width: 2),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppIcon(icon, size: 22),
                  const SizedBox(width: 8),
                  Flexible(
                    child: AppLabel(
                      text,
                      size: 15,
                      weight: FontWeight.w600,
                      align: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            choice(s.shootPhoto, WarugalIcons.camera, camera: true),
            const SizedBox(width: 10),
            choice(s.pickPhoto, WarugalIcons.gallery, camera: false),
          ],
        ),
        if (waiting) ...[
          const SizedBox(height: 10),
          TextAction(s.photoWaiting, onTap: _busy ? null : _retry),
        ],
      ],
    );
  }
}

/// Sa photo, depuis « Moi ».
class MyPhotoScreen extends StatefulWidget {
  const MyPhotoScreen({super.key});

  @override
  State<MyPhotoScreen> createState() => _MyPhotoScreenState();
}

class _MyPhotoScreenState extends State<MyPhotoScreen> {
  bool _removing = false;

  Future<void> _remove() async {
    final app = context.app;
    setState(() => _removing = true);
    final failure = await app.removePhoto();
    if (!mounted) return;
    setState(() => _removing = false);
    app.check(failure);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final session = context.app.session;
    final hasPhoto = session.photoId != null || session.newPhoto != null;
    return DetailPage(
      title: s.myPhoto,
      body: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Portrait(
            session.look,
            label: s.yourPhoto,
            height: 300 * heroScale(context),
            focusY: 0.35,
          ),
        ),
        AppLabel.muted(hasPhoto ? s.myPhotoBody : s.noPhotoYet),
        const PhotoActions(),
      ],
      footer: [
        if (hasPhoto)
          TextAction(
            s.removePhoto,
            color: AppColors.kola,
            onTap: _removing ? null : _remove,
          ),
      ],
    );
  }
}
