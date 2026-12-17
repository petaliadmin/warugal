import 'package:flutter/foundation.dart';

import '../data/repositories.dart';
import '../domain/conversation.dart';
import '../domain/journey.dart';
import '../domain/localized.dart';
import '../domain/profile.dart';

/// Les échanges en cours et leur parcours.
class Conversations extends ChangeNotifier {
  Conversations(this._repository);

  final ConversationRepository _repository;
  List<Conversation> _items = const [];
  final Set<String> _typing = {};
  bool _online = true;
  bool _disposed = false;

  List<Conversation> get items => List.unmodifiable(_items);

  /// Réseau disponible. Hors ligne, les messages partent à son retour.
  bool get online => _online;

  bool isReplying(String id) => _typing.contains(id);

  Conversation? byId(String id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> load(Gender seeking) async {
    _items = await _repository.activeConversations(seeking: seeking);
    _typing.clear();
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _update(String id, Conversation Function(Conversation) change) {
    _items = [for (final c in _items) c.id == id ? change(c) : c];
    _notify();
  }

  void markRead(String id) {
    if (byId(id)?.unread ?? false) {
      _update(id, (c) => c.copyWith(unread: false));
    }
  }

  Future<void> sendText(String id, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    await _send(
      id,
      text: Localized(fr: trimmed, en: trimmed),
    );
  }

  Future<void> sendVoice(String id, int seconds) =>
      _send(id, voiceSeconds: seconds < 1 ? 1 : seconds);

  Future<void> _send(String id, {Localized? text, int? voiceSeconds}) async {
    final conversation = byId(id);
    if (conversation == null) return;
    _append(
      id,
      Message(
        id: conversation.messages.length,
        fromMe: true,
        text: text,
        voiceSeconds: voiceSeconds,
        pending: !_online,
      ),
    );
    if (_online) await _awaitReply(id);
  }

  void _append(String id, Message message) => _update(
    id,
    (c) => c.copyWith(
      messages: [...c.messages, message],
      lastActivity: const Localized(fr: 'À l’instant', en: 'Just now'),
    ),
  );

  Future<void> _awaitReply(String id) async {
    // Une seule réponse à la fois, même si plusieurs messages partent.
    if (!_typing.add(id)) return;
    _notify();
    final reply = await _repository.nextReply(
      conversationId: id,
      id: byId(id)!.messages.length,
    );
    if (_disposed || !_typing.remove(id) || byId(id) == null) return;
    _append(
      id,
      Message(
        id: byId(id)!.messages.length,
        fromMe: false,
        text: reply.text,
        voiceSeconds: reply.voiceSeconds,
      ),
    );
  }

  /// Simule la perte ou le retour du réseau.
  void setOnline(bool value) {
    if (_online == value) return;
    _online = value;
    if (value) {
      _items = [
        for (final c in _items)
          c.copyWith(
            messages: [
              for (final m in c.messages)
                m.pending
                    ? Message(
                        id: m.id,
                        fromMe: m.fromMe,
                        text: m.text,
                        voiceSeconds: m.voiceSeconds,
                      )
                    : m,
            ],
          ),
      ];
    }
    _notify();
  }

  /// Demande à voir la photo floutée du partenaire, qui décide seul.
  Future<void> requestPhoto(String id) async {
    final conversation = byId(id);
    if (conversation == null ||
        conversation.photoRequested ||
        !conversation.partnerPhotoHidden) {
      return;
    }
    _update(id, (c) => c.copyWith(photoRequested: true));
    final accepted = await _repository.requestPhoto(id);
    if (_disposed) return;
    _update(
      id,
      (c) => c.copyWith(photoRequested: false, partnerPhotoShown: accepted),
    );
  }

  /// Montre ou cache ma photo floutée à ce seul partenaire.
  void setMyPhotoShown(String id, bool value) =>
      _update(id, (c) => c.copyWith(myPhotoShown: value));

  void extend(String id) =>
      _update(id, (c) => c.copyWith(daysLeft: c.daysLeft + 15));

  /// Fait avancer le parcours ; le partenaire fictif accepte toujours.
  void advance(String id, JourneyStage to) {
    final conversation = byId(id);
    if (conversation == null || conversation.stage == to) return;
    const me = JourneyMember(id: 'me', identityVerified: true);
    final partner = JourneyMember(id: id, identityVerified: true);
    final stage = advanceJourney(
      from: conversation.stage,
      to: to,
      members: (me, partner),
      consents: {me.id, partner.id},
    );
    _update(id, (c) => c.copyWith(stage: stage));
  }

  /// Clôt l'échange et le retire de la liste.
  void close(String id) {
    if (byId(id) == null) return;
    advance(id, JourneyStage.closed);
    _typing.remove(id);
    _items = [
      for (final c in _items)
        if (c.id != id) c,
    ];
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
