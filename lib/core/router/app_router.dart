import 'package:flutter/widgets.dart';

import '../../features/chat/conversation_screen.dart';
import '../../features/chat/offline_screen.dart';
import '../../features/chat/questions_screen.dart';
import '../../features/chat/unveil_screen.dart';
import '../../features/entry/country_screen.dart';
import '../../features/entry/language_screen.dart';
import '../../features/entry/opening_screen.dart';
import '../../features/entry/phone_screen.dart';
import '../../features/entry/welcome_screen.dart';
import '../../features/home_shell.dart';
import '../../features/journey/ending_screens.dart';
import '../../features/journey/journey_screens.dart';
import '../../features/me/contact_screens.dart';
import '../../features/me/my_photo_screen.dart';
import '../../features/me/profile_edit_screens.dart';
import '../../features/me/report_screens.dart';
import '../../features/me/settings_screens.dart';
import '../../features/meet/interest_screens.dart';
import '../../features/meet/interests_screen.dart';
import '../../features/meet/profile_screen.dart';
import '../../features/onboarding/about_screens.dart';
import '../../features/onboarding/photo_screen.dart';
import '../../features/onboarding/trust_screens.dart';
import '../../features/onboarding/voice_intro_screen.dart';
import 'routes.dart';

final Map<String, WidgetBuilder> _screens = {
  Routes.opening: (_) => const OpeningScreen(),
  Routes.language: (_) => const LanguageScreen(),
  Routes.welcome: (_) => const WelcomeScreen(),
  Routes.phone: (_) => const PhoneScreen(),
  Routes.country: (_) => const CountryScreen(),
  Routes.code: (_) => const CodeScreen(),
  Routes.gender: (_) => const GenderScreen(),
  Routes.name: (_) => const NameScreen(),
  Routes.status: (_) => const StatusScreen(),
  Routes.delay: (_) => const DelayScreen(),
  Routes.voiceIntro: (_) => const VoiceIntroScreen(),
  Routes.photo: (_) => const PhotoScreen(),
  Routes.identity: (_) => const IdentityScreen(),
  for (final tab in HomeShell.tabs) tab: (_) => HomeShell(initialTab: tab),
  Routes.profile: (_) => const ProfileScreen(),
  Routes.interestSent: (_) => const InterestSentScreen(),
  Routes.doneForToday: (_) => const HomeShell(doneForToday: true),
  Routes.notifications: (_) => const NotificationsScreen(),
  Routes.interests: (_) => const InterestsScreen(),
  Routes.bothSaidYes: (_) => const BothSaidYesScreen(),
  Routes.conversation: (_) => const ConversationScreen(),
  Routes.questions: (_) => const QuestionsScreen(),
  Routes.unveil: (_) => const UnveilScreen(),
  Routes.offline: (_) => const OfflineScreen(),
  Routes.journey: (_) => const JourneyScreen(),
  Routes.checkpoint: (_) => const CheckpointScreen(),
  Routes.engaged: (_) => const EngagedScreen(),
  Routes.farewell: (_) => const FarewellScreen(),
  Routes.myPhoto: (_) => const MyPhotoScreen(),
  Routes.safety: (_) => const SafetyScreen(),
  Routes.report: (_) => const ReportScreen(),
  Routes.reportVoice: (_) => const ReportVoiceScreen(),
  Routes.contact: (_) => const ContactScreen(),
  Routes.editProfile: (_) => const EditProfileScreen(),
  Routes.seeking: (_) => const SeekingScreen(),
  Routes.changePhone: (_) => const ChangePhoneScreen(),
  Routes.suspended: (_) => const SuspendedScreen(),
  Routes.reported: (_) => const ReportedScreen(),
};

/// Ouvre un écran par son nom ; un nom inconnu mène à l'ouverture.
Route<void> onGenerateRoute(RouteSettings settings) {
  final screen = _screens[settings.name] ?? _screens[Routes.opening]!;
  return PageRouteBuilder<void>(
    settings: settings,
    transitionDuration: const Duration(milliseconds: 220),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (context, _, _) => screen(context),
    transitionsBuilder: (context, animation, _, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0.06, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}
