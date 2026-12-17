import 'dart:async';

import 'package:flutter/widgets.dart';

import '../core/l10n/strings.dart';
import '../data/api/api_client.dart';
import '../data/api/api_repositories.dart';
import '../data/api/token_store.dart';
import '../data/fake_repositories.dart';
import '../data/repositories.dart';
import '../domain/failure.dart';
import '../domain/localized.dart';
import '../domain/profile.dart';
import 'account.dart';
import 'conversations.dart';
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
    this.connected = false,
  }) : session = session ?? Session(),
       account = Account(auth),
       proposals = Proposals(profiles),
       conversations = Conversations(
         conversations ?? FakeConversationRepository(),
       );

  /// Données de l'API placée à l'adresse [base].
  factory AppState.connected(
    Uri base, {
    Session? session,
    TokenStore store = const SecureTokenStore(),
  }) {
    final api = ApiClient(base, store: store);
    final state = AppState(
      session: session,
      auth: ApiAuthRepository(api),
      members: ApiMemberRepository(api),
      profiles: ApiProfileRepository(api),
      conversations: ApiConversationRepository(api),
      connected: true,
    );
    api.onSignedOut = () => unawaited(state.account.signOut());
    return state;
  }

  final Session session;
  final Account account;
  final Proposals proposals;
  final Conversations conversations;
  final MemberRepository _members;

  /// Vrai avec l'API. Ce que le serveur ne gère pas encore est alors masqué :
  /// voix, contrôle d'identité et wali.
  final bool connected;

  /// Dernier échec à montrer au membre.
  final notice = ValueNotifier<Failure?>(null);

  /// Montre [failure], s'il y en a un. Vrai si tout va bien.
  bool check(Failure? failure) {
    if (failure == null) return true;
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
    session.restore(member);
    await load();
    return true;
  }

  /// Après la connexion d'un membre déjà inscrit.
  Future<Failure?> enter() => _try(_enter);

  /// Enregistre les réponses d'inscription, puis charge les profils.
  Future<Failure?> completeSignUp() => _try(() async {
    await _members.save(session.member);
    await _enter();
  });

  /// Charge les données qui dépendent du membre connecté.
  Future<void> load() {
    final seeking = session.gender.other;
    return Future.wait([proposals.load(seeking), conversations.load(seeking)]);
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

  Future<Failure?> deleteAccount() => _try(() async {
    await _members.deleteAccount();
    await account.signOut();
  });

  Future<Failure?> _try(Future<void> Function() action) async {
    try {
      await action();
      return null;
    } on FailureException catch (error) {
      return error.failure;
    }
  }

  /// Profil [id] parmi ceux déjà chargés, sinon le premier proposé.
  Profile profile(String? id) {
    final known = [
      ...proposals.all,
      for (final c in conversations.items) c.partner,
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
    session.dispose();
    account.dispose();
    proposals.dispose();
    conversations.dispose();
    notice.dispose();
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
