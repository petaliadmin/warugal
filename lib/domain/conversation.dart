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
    this.photoRequested = false,
    this.partnerPhotoShown = false,
    this.myPhotoShown = false,
  });

  final String id;
  final Profile partner;
  final List<Message> messages;
  final Localized lastActivity;
  final bool unread;
  final JourneyStage stage;
  final int daysLeft;

  /// J'ai demandé à voir la photo, sans réponse pour l'instant.
  final bool photoRequested;

  /// Le partenaire m'a montré sa photo floutée.
  final bool partnerPhotoShown;

  /// J'ai montré ma photo floutée au partenaire.
  final bool myPhotoShown;

  /// La photo du partenaire m'apparaît floue.
  bool get partnerPhotoHidden => partner.photoBlurred && !partnerPhotoShown;

  Conversation copyWith({
    List<Message>? messages,
    Localized? lastActivity,
    bool? unread,
    JourneyStage? stage,
    int? daysLeft,
    bool? photoRequested,
    bool? partnerPhotoShown,
    bool? myPhotoShown,
  }) => Conversation(
    id: id,
    partner: partner,
    messages: messages ?? this.messages,
    lastActivity: lastActivity ?? this.lastActivity,
    unread: unread ?? this.unread,
    stage: stage ?? this.stage,
    daysLeft: daysLeft ?? this.daysLeft,
    photoRequested: photoRequested ?? this.photoRequested,
    partnerPhotoShown: partnerPhotoShown ?? this.partnerPhotoShown,
    myPhotoShown: myPhotoShown ?? this.myPhotoShown,
  );
}
