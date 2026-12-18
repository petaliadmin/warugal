import 'dart:typed_data';

import 'journey.dart';
import 'localized.dart';
import 'profile.dart';

/// Message écrit ou vocal. Un vocal porte aussi sa transcription.
class Message {
  const Message({
    required this.id,
    required this.fromMe,
    required this.text,
    this.clientId,
    this.voiceSeconds,
    this.voiceId,
    this.voiceBytes,
    this.pending = false,
  });

  final int id;

  /// Identifiant choisi par le téléphone, qui permet de renvoyer le message
  /// sans risque de doublon.
  final String? clientId;
  final bool fromMe;

  /// Texte écrit, ou transcription d'un vocal (nulle tant qu'elle n'est pas
  /// prête).
  final Localized? text;

  /// Durée d'un vocal ; nulle pour un message écrit.
  final int? voiceSeconds;

  /// Son d'un vocal reçu ou envoyé, à télécharger.
  final String? voiceId;

  /// Son d'un vocal enregistré ici, gardé tant qu'il n'est pas envoyé.
  final Uint8List? voiceBytes;

  /// En attente de réseau.
  final bool pending;

  bool get isVoice => voiceSeconds != null;

  /// Reste le même avant et après l'envoi.
  String get key => clientId ?? '$id';

  Message withPending(bool pending) => Message(
    id: id,
    clientId: clientId,
    fromMe: fromMe,
    text: text,
    voiceSeconds: voiceSeconds,
    voiceId: voiceId,
    voiceBytes: voiceBytes,
    pending: pending,
  );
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
    this.extended = false,
    this.closed = false,
    this.iAgreed = false,
    this.partnerAgreed = false,
    this.photoRequested = false,
    this.partnerAsksPhoto = false,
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

  /// Le délai a déjà été prolongé une fois.
  final bool extended;

  /// Le partenaire a mis fin à l'échange.
  final bool closed;

  /// Qui a déjà accepté l'étape suivante.
  final bool iAgreed;
  final bool partnerAgreed;

  /// J'ai demandé à voir la photo, sans réponse pour l'instant.
  final bool photoRequested;

  /// Le partenaire aimerait voir ma photo floutée.
  final bool partnerAsksPhoto;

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
    bool? extended,
    bool? iAgreed,
    bool? photoRequested,
    bool? partnerAsksPhoto,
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
    extended: extended ?? this.extended,
    closed: closed,
    iAgreed: iAgreed ?? this.iAgreed,
    partnerAgreed: partnerAgreed,
    photoRequested: photoRequested ?? this.photoRequested,
    partnerAsksPhoto: partnerAsksPhoto ?? this.partnerAsksPhoto,
    partnerPhotoShown: partnerPhotoShown ?? this.partnerPhotoShown,
    myPhotoShown: myPhotoShown ?? this.myPhotoShown,
  );
}
