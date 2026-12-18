import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/repositories.dart';
import '../domain/conversation.dart';
import '../domain/failure.dart';
import '../domain/journey.dart';
import '../domain/localized.dart';
import '../domain/profile.dart';
import 'media.dart';

/// Les échanges en cours et leur parcours.
class Conversations extends ChangeNotifier {
  Conversations(this._repository);

  final ConversationRepository _repository;
  List<Conversation> _items = const [];
  Gender _seeking = Gender.man;
  final Set<String> _typing = {};
  bool _online = true;
  bool _disposed = false;

  /// Envois en cours, pour ne jamais envoyer deux fois le même message.
  final Set<String> _sending = {};

  /// Numéro de la dernière modification locale : une réponse du serveur
  /// demandée avant elle est déjà périmée.
  int _revision = 0;

  List<Conversation> get items => List.unmodifiable(_items);

  int get unreadCount =>
      _items.where((c) => c.unread || c.partnerAsksPhoto).length;

  /// Réseau disponible. Hors ligne, les messages partent à son retour.
  bool get online => _online;

  bool isReplying(String id) => _typing.contains(id);

  /// Échange [id], ou celui partagé avec le profil [id].
  Conversation? byId(String id) {
    for (final item in _items) {
      if (item.id == id || item.partner.id == id) return item;
    }
    return null;
  }

  Future<void> load(Gender seeking) async {
    _seeking = seeking;
    _items = await _repository.activeConversations(seeking: seeking);
    _typing.clear();
    _online = true;
    _notify();
  }

  /// Récupère les nouveautés et envoie les messages en attente.
  Future<void> refresh() async {
    final revision = _revision;
    try {
      final fresh = await _repository.activeConversations(seeking: _seeking);
      if (_disposed) return;
      _online = true;
      // Une modification locale a eu lieu entre-temps : la prochaine fois.
      if (revision == _revision) _items = [for (final c in fresh) _merge(c)];
      _notify();
    } on FailureException catch (error) {
      if (error.failure == Failure.offline) _goOffline();
      return;
    }
    await _sendPending();
  }

  /// Ajoute à [fresh] les messages que le serveur n'a pas encore.
  Conversation _merge(Conversation fresh) {
    final known = {for (final m in fresh.messages) m.clientId};
    final waiting = [
      for (final m in byId(fresh.id)?.messages ?? const <Message>[])
        if ((m.pending || _sending.contains(m.key)) &&
            !known.contains(m.clientId))
          m,
    ];
    if (waiting.isEmpty) return fresh;
    return fresh.copyWith(messages: [...fresh.messages, ...waiting]);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _goOffline() {
    if (!_online) return;
    _online = false;
    _notify();
  }

  void _update(String id, Conversation Function(Conversation) change) {
    _revision++;
    _items = [for (final c in _items) c.id == id ? change(c) : c];
    _notify();
  }

  Future<void> markRead(String id) async {
    final conversation = byId(id);
    if (conversation == null || !conversation.unread) return;
    _update(id, (c) => c.copyWith(unread: false));
    final last = conversation.messages.where((m) => !m.pending).lastOrNull;
    if (last == null) return;
    try {
      await _repository.markRead(id, last.id);
    } on FailureException {
      // Sans gravité : l'échange redeviendra « non lu » au prochain passage.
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

  /// Envoie un vocal. Sans [bytes] (données fictives), seule la durée compte.
  Future<void> sendVoice(String id, int seconds, {Uint8List? bytes}) =>
      _send(id, voiceSeconds: seconds.clamp(1, 120), voiceBytes: bytes);

  Future<void> _send(
    String id, {
    Localized? text,
    int? voiceSeconds,
    Uint8List? voiceBytes,
  }) async {
    final conversation = byId(id);
    if (conversation == null || conversation.closed) return;
    final message = Message(
      id: conversation.messages.length,
      clientId: _uuid(),
      fromMe: true,
      text: text,
      voiceSeconds: voiceSeconds,
      voiceBytes: voiceBytes,
      pending: !_online,
    );
    _append(id, message);
    if (_online && await _deliver(id, message)) await _awaitReply(id);
  }

  void _append(String id, Message message) => _update(
    id,
    (c) => c.copyWith(
      messages: [...c.messages, message],
      lastActivity: const Localized(fr: 'À l’instant', en: 'Just now'),
    ),
  );

  void _replace(String id, String key, Message message) => _update(
    id,
    (c) => c.copyWith(
      messages: [for (final m in c.messages) m.key == key ? message : m],
    ),
  );

  /// Vrai si le message est arrivé ; sinon il reste en attente.
  Future<bool> _deliver(String id, Message message) async {
    if (!_sending.add(message.key)) return false;
    try {
      final sent = await _repository.send(id, message);
      if (_disposed) return false;
      // Le son enregistré ici n'a pas besoin d'être retéléchargé.
      if ((message.voiceBytes, sent.voiceId) case (final bytes?, final id?)) {
        MediaLoader.current?.remember(id, bytes);
      }
      _replace(id, message.key, sent);
      return true;
    } on FailureException catch (error) {
      if (_disposed) return false;
      _replace(id, message.key, message.withPending(true));
      if (error.failure == Failure.offline) _goOffline();
      return false;
    } finally {
      _sending.remove(message.key);
    }
  }

  Future<void> _sendPending() async {
    for (final c in _items) {
      if (c.closed) continue;
      for (final message in c.messages.where((m) => m.pending)) {
        // Dans l'ordre : on s'arrête au premier échec.
        if (!await _deliver(c.id, message.withPending(false))) break;
      }
    }
  }

  Future<void> _awaitReply(String id) async {
    // Une seule réponse à la fois, même si plusieurs messages partent.
    if (!_typing.add(id)) return;
    _notify();
    final reply = await _repository.nextReply(id);
    if (_disposed || !_typing.remove(id)) return;
    reply == null || byId(id) == null ? _notify() : _append(id, reply);
  }

  /// Simule la perte ou le retour du réseau.
  Future<void> setOnline(bool value) async {
    if (_online == value) return;
    _online = value;
    _notify();
    if (value) await _sendPending();
  }

  /// Demande à voir la photo floutée du partenaire, qui décide seul.
  Future<Failure?> requestPhoto(String id) async {
    final conversation = byId(id);
    if (conversation == null ||
        conversation.photoRequested ||
        !conversation.partnerPhotoHidden) {
      return null;
    }
    _update(id, (c) => c.copyWith(photoRequested: true));
    return _attempt(() async {
      final shown = await _repository.requestPhoto(id);
      if (shown) {
        _update(
          id,
          (c) => c.copyWith(photoRequested: false, partnerPhotoShown: true),
        );
      }
    }, orElse: () => _update(id, (c) => c.copyWith(photoRequested: false)));
  }

  /// Montre ou cache ma photo floutée à ce seul partenaire.
  Future<Failure?> setMyPhotoShown(String id, bool value) {
    _update(
      id,
      (c) => c.copyWith(myPhotoShown: value, partnerAsksPhoto: false),
    );
    return _attempt(
      () => _repository.showMyPhoto(id, shown: value),
      orElse: () => _update(id, (c) => c.copyWith(myPhotoShown: !value)),
    );
  }

  Future<Failure?> extend(String id) => _attempt(() async {
    final days = await _repository.extend(id);
    _update(id, (c) => c.copyWith(daysLeft: days, extended: true));
  });

  /// Accepte l'étape [to]. Elle est atteinte quand les deux ont accepté.
  Future<Failure?> advance(String id, JourneyStage to) async {
    final conversation = byId(id);
    if (conversation == null || conversation.stage == to) return null;
    const me = JourneyMember(id: 'me', identityVerified: true);
    final partner = JourneyMember(id: id, identityVerified: true);
    // Vérifie l'ordre des étapes avant d'appeler le serveur, qui tranche.
    advanceJourney(
      from: conversation.stage,
      to: to,
      members: (me, partner),
      consents: {me.id, partner.id},
    );
    return _attempt(() async {
      final stage = await _repository.agree(id, to);
      _update(id, (c) => c.copyWith(stage: stage, iAgreed: stage != to));
    });
  }

  /// Clôt l'échange et le retire de la liste.
  Future<Failure?> close(String id, {String? farewell}) => _attempt(() async {
    await _repository.close(id, farewell: farewell);
    _remove(id);
  });

  /// Signale une personne. L'échange s'arrête aussitôt.
  Future<Failure?> report(String memberId, ReportReason reason) =>
      _attempt(() => _repository.report(memberId, reason));

  void _remove(String id) {
    _revision++;
    _typing.remove(id);
    _items = [
      for (final c in _items)
        if (c.id != id) c,
    ];
    _notify();
  }

  Future<Failure?> _attempt(
    Future<void> Function() action, {
    VoidCallback? orElse,
  }) async {
    try {
      await action();
      return null;
    } on FailureException catch (error) {
      if (!_disposed) orElse?.call();
      return error.failure;
    }
  }

  static final _random = Random.secure();

  /// UUID version 4.
  static String _uuid() {
    final bytes = List.generate(16, (_) => _random.nextInt(256));
    bytes[6] = bytes[6] & 0x0f | 0x40;
    bytes[8] = bytes[8] & 0x3f | 0x80;
    final hex = [
      for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0'),
    ].join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
