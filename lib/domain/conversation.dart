import 'journey.dart';
import 'localized.dart';
import 'profile.dart';

/// Message écrit ou vocal. Un vocal porte aussi sa transcription.
class Message {
  const Message({
    required this.id,
    required this.fromMe,
    required this.text,
    this.voiceSeconds,
    this.pending = false,
  });

  final int id;
  final bool fromMe;

  /// Texte écrit, ou transcription d'un vocal (nulle tant qu'elle n'est pas
  /// prête).
  final Localized? text;

  /// Durée d'un vocal ; nulle pour un message écrit.
  final int? voiceSeconds;

  /// En attente de réseau.
  final bool pending;

  bool get isVoice => voiceSeconds != null;
}

/// Échange entre le membre et un partenaire, suivi ou non par un wali.
class Conversation {
  const Conversation({
    required this.id,
    required this.partner,
    required this.messages,
    required this.lastActivity,
    this.unread = false,
    this.stage = JourneyStage.exchange,
    this.daysLeft = 18,
    this.photosRevealed = false,
  });

  final String id;
  final Profile partner;
  final List<Message> messages;
  final Localized lastActivity;
  final bool unread;
  final JourneyStage stage;
  final int daysLeft;
  final bool photosRevealed;

  Conversation copyWith({
    List<Message>? messages,
    Localized? lastActivity,
    bool? unread,
    JourneyStage? stage,
    int? daysLeft,
    bool? photosRevealed,
  }) => Conversation(
    id: id,
    partner: partner,
    messages: messages ?? this.messages,
    lastActivity: lastActivity ?? this.lastActivity,
    unread: unread ?? this.unread,
    stage: stage ?? this.stage,
    daysLeft: daysLeft ?? this.daysLeft,
    photosRevealed: photosRevealed ?? this.photosRevealed,
  );
}
