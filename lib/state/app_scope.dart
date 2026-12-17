import 'package:flutter/widgets.dart';

import '../core/l10n/strings.dart';
import '../data/fake_repositories.dart';
import '../data/repositories.dart';
import '../domain/profile.dart';
import 'conversations.dart';
import 'proposals.dart';
import 'session.dart';

/// Assemble l'état de l'application. Les dépôts fictifs se remplacent ici,
/// en un seul endroit, quand le serveur est prêt.
class AppState {
  AppState({
    Session? session,
    ProfileRepository profiles = const FakeProfileRepository(),
    ConversationRepository? conversations,
  }) : session = session ?? Session(),
       proposals = Proposals(profiles),
       conversations = Conversations(
         conversations ?? FakeConversationRepository(),
       );

  final Session session;
  final Proposals proposals;
  final Conversations conversations;

  /// Charge les données qui dépendent du membre connecté.
  Future<void> load() {
    final seeking = session.gender.other;
    return Future.wait([proposals.load(seeking), conversations.load(seeking)]);
  }

  /// Profil [id] parmi ceux déjà chargés, sinon le premier proposé.
  Profile profile(String? id) {
    final known = [
      ...proposals.all,
      for (final c in conversations.items) c.partner,
    ];
    return known.firstWhere((p) => p.id == id, orElse: () => known.first);
  }

  /// La photo de [profile] m'apparaît-elle floue ? Seulement si cette personne
  /// l'a choisi et ne me l'a pas montrée.
  bool isPhotoHidden(Profile profile) =>
      conversations.byId(profile.id)?.partnerPhotoHidden ??
      profile.photoBlurred;

  Future<void> chooseGender(Gender gender) {
    session.setGender(gender);
    return load();
  }

  void dispose() {
    session.dispose();
    proposals.dispose();
    conversations.dispose();
  }
}

/// Donne accès à l'état depuis l'arbre de widgets et redessine ceux qui
/// l'utilisent quand il change.
class AppScope extends InheritedNotifier<Listenable> {
  AppScope({super.key, required this.state, required super.child})
    : super(
        notifier: Listenable.merge([
          state.session,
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
