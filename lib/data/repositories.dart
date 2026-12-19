import 'dart:typed_data';

import '../domain/conversation.dart';
import '../domain/identity.dart';
import '../domain/interest.dart';
import '../domain/journey.dart';
import '../domain/localized.dart';
import '../domain/member.dart';
import '../domain/profile.dart';

// Toutes ces méthodes échouent avec une `FailureException`.

/// Connexion par numéro de téléphone.
abstract interface class AuthRepository {
  /// Envoie un code par SMS à [phone], au format international.
  Future<void> requestCode(String phone);

  /// Vrai si ce membre a déjà un profil.
  Future<bool> verifyCode(String phone, String code);

  /// Vrai si une connexion précédente est encore valable.
  Future<bool> restore();
  Future<void> signOut();

  /// Envoie un code au nouveau numéro du membre connecté.
  Future<void> requestPhoneChange(String phone);

  /// Confirme le nouveau numéro ; le compte reste le même.
  Future<void> confirmPhoneChange(String phone, String code);
}

/// Profil et réglages du membre connecté.
abstract interface class MemberRepository {
  /// Nul si l'inscription n'est pas terminée.
  Future<Member?> me();
  Future<void> save(Member member);
  Future<void> saveSeeking(Seeking seeking);
  Future<void> saveSettings({
    required Set<PrivacySetting> privacy,
    required AppLanguage language,
  });
  Future<void> deleteAccount();
}

/// Profils du jour et nombre de ceux qui ont déjà une réponse.
typedef DailyProposals = ({List<Profile> profiles, int answered});

/// Profils du jour, choisis côté serveur.
abstract interface class ProfileRepository {
  Future<DailyProposals> dailyProposals({required Gender seeking});
  Future<void> pass(String profileId);

  /// Vrai si l'intérêt est réciproque : l'échange est ouvert.
  Future<bool> sendInterest(String profileId);
  Future<void> undo(String profileId);

  Future<InterestLists> interests({required Gender seeking});

  /// Répond oui à un intérêt reçu. Vrai si l'échange s'est ouvert.
  Future<bool> acceptInterest(String memberId);
  Future<void> declineInterest(String memberId);

  /// Retire un intérêt envoyé.
  Future<void> withdrawInterest(String memberId);
}

enum ReportReason { money, words, fake, pressure }

/// Échanges en cours.
abstract interface class ConversationRepository {
  Future<List<Conversation>> activeConversations({required Gender seeking});

  /// Envoie [message] et renvoie sa version enregistrée. Sans danger à
  /// répéter : le serveur reconnaît `clientId`.
  Future<Message> send(String conversationId, Message message);
  Future<void> markRead(String conversationId, int lastMessageId);

  /// Réponse du partenaire fictif ; nulle quand de vraies personnes répondent.
  Future<Message?> nextReply(String conversationId);

  /// Demande à voir une photo floutée. Vrai si la personne l'a déjà montrée,
  /// faux si elle doit encore répondre.
  Future<bool> requestPhoto(String conversationId);
  Future<void> showMyPhoto(String conversationId, {required bool shown});

  /// Accepte l'étape [to] et renvoie l'étape atteinte : elle n'avance que si
  /// le partenaire accepte aussi.
  Future<JourneyStage> agree(String conversationId, JourneyStage to);

  /// Renvoie le nombre de jours restants.
  Future<int> extend(String conversationId);
  Future<void> close(String conversationId, {String? farewell});
  Future<void> report(String memberId, ReportReason reason);
}

/// Photos, vocaux et téléphones à prévenir.
abstract interface class MediaRepository {
  /// Envoie la photo du membre ; renvoie son identifiant.
  Future<String> uploadPhoto(Uint8List jpeg);
  Future<void> removePhoto();

  /// Envoie la présentation vocale ; renvoie son identifiant.
  Future<String> uploadVoice(Uint8List m4a, int seconds);
  Future<void> removeVoice();

  /// Pièce d'identité et selfie, en JPEG, pour une vérification par l'équipe.
  Future<IdentityStatus> submitIdentity(Uint8List document, Uint8List selfie);
  Future<IdentityStatus> identityStatus();

  /// Message à l'équipe.
  Future<void> contactTeam(String message);

  /// Signale [memberId] en racontant ce qui s'est passé.
  Future<void> reportByVoice(String memberId, Uint8List m4a, int seconds);

  /// Fichier [id] ; la version floutée d'une photo si [preview].
  Future<Uint8List> read(String id, {bool preview = false});

  /// Ce téléphone recevra les notifications du membre connecté.
  Future<void> registerDevice(String token, String platform);
  Future<void> forgetDevice(String token);
}
