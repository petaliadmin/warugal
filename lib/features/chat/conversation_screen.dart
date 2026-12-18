import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/painting/app_icon.dart';
import '../../core/painting/portrait_styles.dart';
import '../../core/painting/weaving.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/headline.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/portrait.dart';
import '../../core/widgets/tappable.dart';
import '../../core/widgets/waveform.dart';
import '../../data/device.dart';
import '../../domain/conversation.dart';
import '../../domain/failure.dart';
import '../../domain/journey.dart';
import '../../state/app_scope.dart';
import '../../state/session.dart';
import 'composer.dart';
import 'message_bubble.dart';

/// Échange écrit et vocal avec une personne.
class ConversationScreen extends StatefulWidget {
  const ConversationScreen({super.key});

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  String? _playing;
  Timer? _timer;
  VoicePlayer? _player;

  /// Joue ou arrête un vocal. Sans son réel (données fictives), l'écoute est
  /// simulée quelques secondes.
  Future<void> _play(Message message) async {
    final app = context.app;
    final player = app.device.player;
    _timer?.cancel();
    final start = _playing != message.key;
    // D'abord arrêter : la fin de l'écoute précédente remet [_playing] à nul.
    await player.stop();
    if (!mounted) return;
    setState(() => _playing = start ? message.key : null);
    if (!start) return;
    final local = message.voiceBytes;
    final remote = message.voiceId;
    if (local == null && remote == null) {
      _timer = Timer(const Duration(seconds: 4), _stopped);
      return;
    }
    try {
      final bytes = local ?? await app.media.read(remote!);
      if (!mounted || _playing != message.key) return;
      await player.play(bytes, onDone: _stopped);
    } on FailureException catch (error) {
      _stopped();
      if (mounted) app.check(error.failure);
    } on Exception {
      _stopped();
      if (mounted) app.check(Failure.invalidMedia);
    }
  }

  void _stopped() {
    if (mounted) setState(() => _playing = null);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _player = context.app.device.player;
    final conversation = currentConversation(context);
    if (conversation == null || !conversation.unread) return;
    // Après l'affichage : marquer comme lu redessine l'écran.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.app.conversations.markRead(conversation.id);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_player?.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final conversations = context.app.conversations;
    final conversation = currentConversation(context);
    if (conversation == null) {
      return DetailPage(
        title: s.tabMessages,
        body: [AppLabel.muted(s.noConversation)],
      );
    }
    final id = conversation.id;
    final replying = conversations.isReplying(id);
    // Liste inversée : l'écran reste calé sur le dernier message.
    final items = [
      if (replying) _Replying(name: conversation.partner.firstName),
      for (final message in conversation.messages.reversed)
        MessageBubble(
          key: ValueKey(message.key),
          message: message,
          playing: _playing == message.key,
          onPlay: () => unawaited(_play(message)),
        ),
    ];
    return AppPage(
      background: AppColors.thread,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConversationHeader(conversation: conversation),
          if (!conversations.online) const OfflineBanner(),
          Expanded(
            child: ListView.separated(
              reverse: true,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, index) => items[index],
            ),
          ),
          if (conversation.partnerAsksPhoto && !conversation.closed)
            _PhotoAsked(conversation: conversation),
          if (conversation.closed)
            _Closed(name: conversation.partner.firstName)
          else
            Composer(
              recorder: context.app.connected
                  ? context.app.device.recorder
                  : null,
              onText: (text) => unawaited(conversations.sendText(id, text)),
              onVoice: (seconds, bytes) =>
                  unawaited(conversations.sendVoice(id, seconds, bytes: bytes)),
              onIdeas: () => context.push(Routes.questions, arguments: id),
            ),
        ],
      ),
    );
  }
}

/// Échange visé par l'écran courant, sinon le premier en cours.
Conversation? currentConversation(BuildContext context) {
  final conversations = context.app.conversations;
  final id = context.routeId;
  return id == null ? conversations.items.firstOrNull : conversations.byId(id);
}

/// Nom, wali, signalement et avancée du parcours.
class ConversationHeader extends StatelessWidget {
  const ConversationHeader({super.key, required this.conversation});

  final Conversation conversation;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final partner = conversation.partner;
    final iAmBlurred = context.app.session.isOn(PrivacySetting.blurPhoto);
    final step = switch (conversation.stage) {
      JourneyStage.interest => 1,
      JourneyStage.exchange => 2,
      JourneyStage.families => 3,
      JourneyStage.engaged || JourneyStage.closed => 4,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: AppColors.white,
          padding: EdgeInsets.fromLTRB(
            8,
            12 + MediaQuery.paddingOf(context).top,
            12,
            12,
          ),
          child: Row(
            children: [
              const BackAction(),
              const SizedBox(width: 8),
              Tappable(
                // La photo floue, la sienne ou la mienne, se règle à part.
                onTap: () => context.push(
                  conversation.partnerPhotoHidden || iAmBlurred
                      ? Routes.unveil
                      : Routes.profile,
                  arguments: conversation.id,
                ),
                label: s.photoOf(partner.firstName),
                focusRadius: 24,
                child: Avatar(
                  partner.look,
                  size: 48,
                  blur: conversation.partnerPhotoHidden ? 3 : 0,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Headline(partner.firstName, size: 24),
                    AppLabel.muted(
                      context.app.session.waliCanRead
                          ? s.waliReads
                          : s.waliDoesNotRead,
                      size: 14,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconAction(
                WarugalIcons.report,
                label: s.reportOrStop,
                onTap: () =>
                    context.push(Routes.report, arguments: conversation.id),
              ),
            ],
          ),
        ),
        Tappable(
          onTap: () => context.push(Routes.journey, arguments: conversation.id),
          focusRadius: 0,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            color: AppColors.indigo,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: ProgressBand(
                    done: step,
                    total: 4,
                    label: '',
                    width: 96,
                    height: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppLabel(
                    s.stepOf(step, 4),
                    size: 16,
                    weight: FontWeight.w600,
                    color: AppColors.white,
                  ),
                ),
                const SizedBox(width: 12),
                if (conversation.stage == JourneyStage.exchange) ...[
                  AppLabel(
                    s.daysLeft(conversation.daysLeft),
                    size: 16,
                    color: AppColors.white,
                  ),
                  const SizedBox(width: 12),
                ],
                const AppIcon(
                  WarugalIcons.next,
                  size: 18,
                  color: AppColors.white,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.saffron,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    child: Row(
      children: [
        const AppIcon(WarugalIcons.offline, size: 32),
        const SizedBox(width: 14),
        Expanded(child: AppLabel(context.s.offline, liveRegion: true)),
      ],
    ),
  );
}

/// Le partenaire aimerait voir ma photo floutée. Je décide seul.
class _PhotoAsked extends StatelessWidget {
  const _PhotoAsked({required this.conversation});

  final Conversation conversation;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: () => context.push(Routes.unveil, arguments: conversation.id),
    focusRadius: 0,
    child: Container(
      color: AppColors.saffron,
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          const AppIcon(WarugalIcons.blurredPhoto, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: AppLabel(
              context.s.asksPhoto(conversation.partner.firstName),
              weight: FontWeight.w600,
            ),
          ),
          const AppIcon(WarugalIcons.next, size: 18),
        ],
      ),
    ),
  );
}

class _Closed extends StatelessWidget {
  const _Closed({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.white,
    padding: EdgeInsets.fromLTRB(
      24,
      20,
      24,
      24 + MediaQuery.paddingOf(context).bottom,
    ),
    child: AppLabel(context.s.closedBy(name), align: TextAlign.center),
  );
}

class _Replying extends StatelessWidget {
  const _Replying({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Waveform(color: AppColors.thioup, playing: true, bars: 5),
      const SizedBox(width: 10),
      Expanded(
        child: AppLabel.muted(context.s.isRecording(name), liveRegion: true),
      ),
    ],
  );
}
