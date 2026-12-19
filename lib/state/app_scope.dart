import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../core/l10n/strings.dart';
import '../data/api/api_client.dart';
import '../data/api/api_repositories.dart';
import '../data/api/token_store.dart';
import '../data/device.dart';
import '../data/fake_repositories.dart';
import '../data/repositories.dart';
import '../domain/failure.dart';
import '../domain/localized.dart';
import '../domain/member.dart';
import '../domain/profile.dart';
import 'account.dart';
import 'conversations.dart';
import 'interests.dart';
import 'media.dart';
import 'proposals.dart';
import 'session.dart';

/// Assemble l'état de l'application, avec des données fictives ou l'API.
class AppState {
  /// Données fictives, sans réseau.
  AppState({
    Session? session,
    AuthRepository auth = const FakeAuthRepository(),
    this._members = const FakeMemberRepository(),
    ProfileRepository profiles = const FakeProfileRepository(),
    ConversationRepository? conversations,
    MediaRepository media = const FakeMediaRepository(),
    this.device = const Device(),
    this.connected = false,
  }) : session = session ?? Session(),
       account = Account(auth),
       proposals = Proposals(profiles),
       interests = Interests(profiles),
       conversations = Conversations(
         conversations ?? FakeConversationRepository(),
       ),
       media = MediaLoader(media, device.files) {
    MediaLoader.current = this.media;
    account.addListener(_followAccount);
  }

  /// Données de l'API placée à l'adresse [base].
  factory AppState.connected(
    Uri base, {
    Session? session,
    TokenStore store = const SecureTokenStore(),
    Device device = const Device(),
  }) {
    final api = ApiClient(base, store: store);
    final state = AppState(
      session: session,
      auth: ApiAuthRepository(api),
      members: ApiMemberRepository(api),
      profiles: ApiProfileRepository(api),
      conversations: ApiConversationRepository(api),
      media: ApiMediaRepository(api),
      device: device,
      connected: true,
    );
    api.onSignedOut = () => unawaited(state.account.signOut());
    return state;
  }

  final Session session;
  final Account account;
  final Proposals proposals;
  final Interests interests;
  final Conversations conversations;
  final MemberRepository _members;
  final MediaLoader media;

  /// Appareil photo, micro, haut-parleur et notifications du téléphone.
  final Device device;

  /// Vrai avec l'API. Ce que le serveur ne gère pas encore est alors masqué :
  /// contrôle d'identité et présentation vocale.
  final bool connected;

  /// Le profil existe sur le serveur : une photo peut y être envoyée.
  bool _registered = false;
  bool get registered => _registered;

  /// Notification reçue ou touchée : de quoi rafraîchir les écrans.
  final _pushes = StreamController<Map<String, String>>.broadcast();
  Stream<Map<String, String>> get pushes => _pushes.stream;

  /// Notification touchée par le membre : l'échange à ouvrir, s'il y en a un.
  final _opened = StreamController<String?>.broadcast();
  Stream<String?> get openedFromPush => _opened.stream;

  final _subscriptions = <StreamSubscription<Object?>>[];
  bool _pushStarted = false;

  /// Dernier échec à montrer au membre.
  final notice = ValueNotifier<Failure?>(null);

  /// Bonne nouvelle à montrer quelques secondes (numéro changé…).
  final info = ValueNotifier<String?>(null);

  void inform(String message) {
    info.value = null;
    info.value = message;
  }

  /// Montre [failure], s'il y en a un. Vrai si tout va bien.
  bool check(Failure? failure) {
    if (failure == null) return true;
    if (failure == Failure.suspended) {
      session.markSuspended();
      return false;
    }
    notice.value = null;
    notice.value = failure;
    return false;
  }

  /// Reprend la connexion précédente. Vrai si le membre peut entrer.
  Future<bool> resume() async {
    if (!await account.restore()) return false;
    try {
      return await _enter();
    } on FailureException catch (error) {
      // Sans réseau, le membre reste connecté ; l'app réessaiera seule.
      return error.failure != Failure.signedOut;
    }
  }

  Future<bool> _enter() async {
    final member = await _members.me();
    if (member == null) return false;
    _registered = true;
    session.restore(member);
    // Suspendu : rien d'autre à charger, l'écran de suspension suffit.
    if (member.suspended) return true;
    if (connected && !member.identityVerified) {
      // Seulement utile à l'écran « Moi » : un échec n'empêche pas d'entrer.
      try {
        session.setIdentity(await media.repository.identityStatus());
      } on FailureException {
        // Réessayé à la prochaine ouverture.
      }
    }
    await load();
    unawaited(_startPush());
    return true;
  }

  /// Après la connexion d'un membre déjà inscrit.
  Future<Failure?> enter() => _try(_enter);

  /// Enregistre les réponses d'inscription, puis charge les profils. La
  /// photo choisie part ensuite : son échec n'empêche pas d'entrer.
  Future<Failure?> completeSignUp() async {
    final failure = await _try(() async {
      await _members.save(session.member);
      await _enter();
    });
    if (failure == null && session.newPhoto != null) check(await _sendPhoto());
    if (failure == null && session.newVoice != null) check(await _sendVoice());
    return failure;
  }

  /// Garde la présentation enregistrée, puis l'envoie si le profil existe.
  Future<Failure?> saveIntro(RecordedVoice voice) async {
    session.setNewVoice(voice);
    return connected && _registered ? _sendVoice() : null;
  }

  Future<Failure?> _sendVoice() => _try(() async {
    final voice = session.newVoice;
    if (voice == null) return;
    final id = await media.repository.uploadVoice(voice.bytes, voice.seconds);
    media.remember(id, voice.bytes);
    session.voiceSaved(id, voice.seconds);
  });

  /// Envoie la pièce et le selfie à l'équipe.
  Future<Failure?> submitIdentity(Uint8List document, Uint8List selfie) =>
      _try(() async {
        session.setIdentity(
          await media.repository.submitIdentity(document, selfie),
        );
      });

  Future<Failure?> contactTeam(String message) =>
      _try(() => media.repository.contactTeam(message.trim()));

  /// Signalement raconté de vive voix. Comme un signalement écrit, il ferme
  /// l'échange et sépare les deux membres.
  Future<Failure?> reportByVoice(String memberId, RecordedVoice voice) =>
      _try(() async {
        await media.repository.reportByVoice(
          memberId,
          voice.bytes,
          voice.seconds,
        );
        unawaited(conversations.refresh());
        unawaited(reloadProposals());
        unawaited(reloadInterests());
      });

  Future<Failure?> removeIntro() => _try(() async {
    if (connected) await media.repository.removeVoice();
    session.voiceSaved(null, 0);
  });

  /// Prend ou choisit une photo, puis l'envoie si le profil existe déjà.
  /// Pendant l'inscription, elle attend la fin de celle-ci.
  Future<Failure?> choosePhoto({required bool camera}) async {
    final Uint8List? bytes;
    try {
      bytes = await device.photos.pick(camera: camera);
    } on Exception {
      return Failure.invalidMedia;
    }
    if (bytes == null) return null;
    session.setNewPhoto(bytes);
    return connected && _registered ? _sendPhoto() : null;
  }

  /// Renvoie la photo restée sur le téléphone après une coupure.
  Future<Failure?> retryPhoto() => _sendPhoto();

  Future<Failure?> _sendPhoto() => _try(() async {
    final bytes = session.newPhoto;
    if (bytes == null) return;
    session.photoSaved(await media.repository.uploadPhoto(bytes));
  });

  Future<Failure?> removePhoto() => _try(() async {
    if (connected) await media.repository.removePhoto();
    session.photoSaved(null);
  });

  /// Demande l'autorisation, puis inscrit ce téléphone pour les notifications.
  Future<void> _startPush() async {
    final push = device.push;
    if (push == null || !connected || _pushStarted) return;
    _pushStarted = true;
    _subscriptions
      ..add(push.tokenRefresh.listen((token) => unawaited(_register(token))))
      ..add(push.received.listen(_pushes.add))
      ..add(
        push.opened.listen((data) {
          _pushes.add(data);
          _opened.add(data['exchangeId']);
        }),
      );
    try {
      final first = await push.initial();
      if (first != null) _opened.add(first['exchangeId']);
      final token = await push.token();
      if (token != null) await _register(token);
    } on Exception {
      // Sans notification, l'app se met quand même à jour à l'écran.
    }
  }

  Future<void> _register(String token) async {
    final push = device.push;
    if (push == null || !account.signedIn) return;
    try {
      await media.repository.registerDevice(token, push.platform);
    } on FailureException {
      // Réessayé au prochain démarrage.
    }
  }

  /// À la déconnexion, ce téléphone ne doit plus rien recevoir pour ce membre.
  void _followAccount() {
    if (account.signedIn) return;
    _registered = false;
    interests.clear();
    if (!_pushStarted) return;
    _pushStarted = false;
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    unawaited(device.push?.forget().catchError((Object _) {}));
  }

  /// Charge les données qui dépendent du membre connecté.
  Future<void> load() {
    final seeking = session.gender.other;
    return Future.wait([
      proposals.load(seeking),
      conversations.load(seeking),
      interests.load(seeking),
    ]);
  }

  /// Recharge les profils, après une coupure ou au changement de jour.
  Future<Failure?> reloadProposals() => _try(
    () => proposals.loaded ? proposals.load(session.gender.other) : _enter(),
  );

  /// Change un réglage, et le remet en place si l'envoi échoue.
  Future<void> togglePrivacy(PrivacySetting setting) async {
    session.togglePrivacy(setting);
    if (!check(await _saveSettings())) session.togglePrivacy(setting);
  }

  Future<void> changeLanguage(AppLanguage language) async {
    session.setLanguage(language);
    if (account.signedIn) check(await _saveSettings());
  }

  Future<Failure?> _saveSettings() => _try(
    () => _members.saveSettings(
      privacy: session.member.privacy,
      language: session.language,
    ),
  );

  /// Enregistre les détails modifiés du profil.
  Future<Failure?> saveProfile() => _try(() => _members.save(session.member));

  /// Âges recherchés ; les profils de demain en tiennent compte.
  Future<Failure?> saveSeeking(Seeking seeking) => _try(() async {
    if (connected) await _members.saveSeeking(seeking);
    session.setSeeking(seeking);
  });

  /// Se déconnecte : les jetons sont effacés du téléphone, et l'app revient
  /// à l'accueil. Le profil reste sur le serveur.
  Future<void> signOut() => account.signOut();

  /// Recharge les intérêts : à l'ouverture de leur écran, ou après une
  /// notification.
  Future<Failure?> reloadInterests() =>
      _try(() => interests.load(session.gender.other));

  Future<Failure?> deleteAccount() => _try(() async {
    await _members.deleteAccount();
    await account.signOut();
  });

  Future<Failure?> _try(Future<void> Function() action) async {
    try {
      await action();
      return null;
    } on FailureException catch (error) {
      if (error.failure == Failure.suspended) session.markSuspended();
      return error.failure;
    }
  }

  /// Profil [id] parmi ceux déjà chargés, sinon le premier proposé.
  Profile profile(String? id) {
    final known = [
      ...proposals.all,
      for (final c in conversations.items) c.partner,
      for (final item in [...interests.received, ...interests.sent])
        item.profile,
      ...interests.accepted,
    ];
    final partner = id == null ? null : conversations.byId(id)?.partner;
    return partner ??
        known.firstWhere((p) => p.id == id, orElse: () => known.first);
  }

  /// La photo de [profile] m'apparaît-elle floue ? Seulement si cette personne
  /// l'a choisi et ne me l'a pas montrée.
  bool isPhotoHidden(Profile profile) =>
      conversations.byId(profile.id)?.partnerPhotoHidden ??
      profile.photoBlurred;

  Future<void> chooseGender(Gender gender) async {
    session.setGender(gender);
    if (!connected) await load();
  }

  void dispose() {
    account.removeListener(_followAccount);
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    unawaited(_pushes.close());
    unawaited(_opened.close());
    if (identical(MediaLoader.current, media)) MediaLoader.current = null;
    session.dispose();
    account.dispose();
    proposals.dispose();
    interests.dispose();
    conversations.dispose();
    notice.dispose();
    info.dispose();
  }
}

/// Donne accès à l'état depuis l'arbre de widgets et redessine ceux qui
/// l'utilisent quand il change.
class AppScope extends InheritedNotifier<Listenable> {
  AppScope({super.key, required this.state, required super.child})
    : super(
        notifier: Listenable.merge([
          state.session,
          state.account,
          state.proposals,
          state.interests,
          state.conversations,
        ]),
      );

  final AppState state;

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.state;
}

extension AppContext on BuildContext {
  AppState get app => AppScope.of(this);

  /// Textes dans la langue choisie.
  Strings get s => Strings.of(app.session.language);
}
