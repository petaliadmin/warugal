import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/painting/app_icon.dart';
import '../../core/painting/portrait_styles.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/choice_tile.dart';
import '../../core/widgets/headline.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/portrait.dart';
import '../../core/widgets/tappable.dart';
import '../../state/app_scope.dart';

class MeTab extends StatelessWidget {
  const MeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.app;
    final session = app.session;
    Widget item(
      int order,
      WarugalIconData icon,
      String title,
      String detail,
      String route,
    ) => ChoiceTile(
      title,
      detail: detail,
      icon: icon,
      order: order,
      background: AppColors.white,
      onTap: () => context.push(route),
    );
    return FillColumn(
      safeTop: false,
      children: [
        Container(
          color: AppColors.indigo,
          constraints: BoxConstraints(
            minHeight: 214 + MediaQuery.paddingOf(context).top,
          ),
          padding: EdgeInsets.fromLTRB(
            24,
            MediaQuery.paddingOf(context).top,
            24,
            0,
          ),
          child: Row(
            children: [
              Tappable(
                onTap: () => context.push(Routes.myPhoto),
                label: s.myPhoto,
                focusRadius: 52,
                child: Avatar(session.look, label: s.yourPhoto, size: 104),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Headline(
                      s.nameAndAge(session.firstName, session.age),
                      size: 32,
                      color: AppColors.white,
                    ),
                    if (session.identityVerified) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const AppIcon(
                            WarugalIcons.verifiedId,
                            color: AppColors.white,
                            accent: AppColors.kolaLight,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: AppLabel(
                              s.verifiedId,
                              color: AppColors.white,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            children: spaced(10, [
              item(
                0,
                WarugalIcons.me,
                s.editProfile,
                s.editProfileNote,
                Routes.editProfile,
              ),
              item(
                0,
                WarugalIcons.camera,
                s.myPhoto,
                session.photoId == null ? s.noPhotoYet : s.myPhotoBody,
                Routes.myPhoto,
              ),
              item(
                1,
                WarugalIcons.interest,
                s.myInterests,
                s.myInterestsNote(app.interests.waiting),
                Routes.interests,
              ),
              item(
                1,
                WarugalIcons.mic,
                s.myIntro,
                session.hasVoice ? s.voiceOf(session.voiceSeconds) : s.noIntro,
                Routes.voiceIntro,
              ),
              item(
                2,
                WarugalIcons.verifiedId,
                s.myIdentity,
                s.identityNote(session.identity.state),
                Routes.identity,
              ),
              item(
                2,
                WarugalIcons.privacy,
                s.mySafety,
                s.safetyNote,
                Routes.safety,
              ),
              item(
                3,
                WarugalIcons.listen,
                s.language,
                session.language.label,
                Routes.language,
              ),
              item(
                4,
                WarugalIcons.help,
                s.talkToUs,
                s.talkToUsNote,
                Routes.contact,
              ),
              const SizedBox(height: 8),
              TextAction(
                s.signOut,
                color: AppColors.kola,
                onTap: () => unawaited(app.signOut()),
              ),
              AppLabel.muted(s.signOutNote, size: 14, align: TextAlign.center),
            ]),
          ),
        ),
      ],
    );
  }
}
