import '../../domain/conversation.dart';
import '../../domain/identity.dart';
import '../../domain/interest.dart';
import '../../domain/journey.dart';
import '../../domain/localized.dart';
import '../../domain/member.dart';
import '../../domain/profile.dart';
import 'api_client.dart';

// Traduction entre le JSON de l'API et le domaine.

const _genders = {'woman': Gender.woman, 'man': Gender.man};
const _statuses = {
  'never': MaritalStatus.never,
  'divorced': MaritalStatus.divorced,
  'widowed': MaritalStatus.widowed,
  'married': MaritalStatus.married,
};
const _delays = {
  'asap': MarriageDelay.asap,
  'within_year': MarriageDelay.withinYear,
  'one_or_two_years': MarriageDelay.oneOrTwoYears,
};
const _stages = {
  'exchange': JourneyStage.exchange,
  // Ancienne étape « rencontre des familles », retirée : encore un échange.
  'families': JourneyStage.exchange,
  'engaged': JourneyStage.engaged,
};
const _practices = {
  'five_prayers': Localized(fr: 'Cinq prières', en: 'Five prayers'),
  'most_prayers': Localized(fr: 'Souvent', en: 'Most prayers'),
  'learning': Localized(fr: 'J’apprends', en: 'Learning'),
};
const _wishes = {
  MarriageDelay.asap: Localized(
    fr: 'Veut se marier dès que possible',
    en: 'Wants to marry as soon as possible',
  ),
  MarriageDelay.withinYear: Localized(
    fr: 'Veut se marier dans l’année',
    en: 'Wants to marry within the year',
  ),
  MarriageDelay.oneOrTwoYears: Localized(
    fr: 'Veut se marier dans un an ou deux',
    en: 'Wants to marry in a year or two',
  ),
};

String _nameOf<T>(Map<String, T> names, T value) =>
    names.entries.firstWhere((e) => e.value == value).key;

String stageName(JourneyStage stage) => _nameOf(_stages, stage);
JourneyStage stageFrom(Json json) => _stages[json['stage']]!;

/// Texte écrit par un membre : le même dans les deux langues.
Localized? _written(Object? text) =>
    text is String && text.isNotEmpty ? Localized(fr: text, en: text) : null;

/// Illustration tant que la personne n'a pas envoyé de photo, stable pour elle.
PortraitId _portraitFor(String id, Gender gender) {
  const women = [PortraitId.awa, PortraitId.khady, PortraitId.mariama];
  const men = [PortraitId.ibrahima, PortraitId.cheikh, PortraitId.omar];
  final digit = int.tryParse(id.substring(id.length - 1), radix: 16) ?? 1;
  return (gender == Gender.woman ? women : men)[(digit + 2) % 3];
}

Profile profileFrom(Json json) {
  final id = json['id']! as String;
  final gender = _genders[json['gender']]!;
  final delay = _delays[json['marriageDelay']]!;
  final quote = json['quote'];
  final voice = json['voice'] as Json?;
  return Profile(
    id: id,
    firstName: json['firstName']! as String,
    age: (json['age']! as num).toInt(),
    gender: gender,
    portrait: _portraitFor(id, gender),
    occupation: _written(json['occupation']),
    highlight: _wishes[delay]!,
    quote: quote is String && quote.isNotEmpty
        ? Localized(fr: '«\u00a0$quote\u00a0»', en: '“$quote”')
        : null,
    practice: _practices[json['practice']],
    status: _statuses[json['maritalStatus']]!,
    delay: delay,
    children: (json['children'] as num?)?.toInt(),
    openToPolygamy: json['openToPolygamy'] as bool?,
    familyInformed: json['familyInformed'] as bool?,
    voiceSeconds: (voice?['seconds'] as num?)?.toInt() ?? 0,
    voiceId: voice?['id'] as String?,
    identityVerified: json['identityVerified']! as bool,
    photoBlurred: json['photoBlurred']! as bool,
    photoId: json['photoId'] as String?,
  );
}

Member memberFrom(Json json) {
  final settings = json['settings']! as Json;
  return Member(
    firstName: json['firstName']! as String,
    age: (json['age']! as num).toInt(),
    gender: _genders[json['gender']]!,
    status: _statuses[json['maritalStatus']]!,
    delay: _delays[json['marriageDelay']]!,
    language: json['language'] == 'en' ? AppLanguage.en : AppLanguage.fr,
    privacy: {
      for (final setting in PrivacySetting.values)
        if (settings[setting.name] == true) setting,
    },
    identityVerified: json['identityVerified']! as bool,
    photoId: json['photoId'] as String?,
    voiceId: (json['voice'] as Json?)?['id'] as String?,
    voiceSeconds: ((json['voice'] as Json?)?['seconds'] as num?)?.toInt(),
    occupation: json['occupation'] as String?,
    quote: json['quote'] as String?,
    practice: _practiceKeys[json['practice']],
    children: (json['children'] as num?)?.toInt(),
    familyInformed: json['familyInformed'] as bool?,
    seeking: (
      minAge: ((json['seeking'] as Json?)?['minAge'] as num?)?.toInt(),
      maxAge: ((json['seeking'] as Json?)?['maxAge'] as num?)?.toInt(),
    ),
    suspended: json['suspended'] != null,
    suspensionNote: (json['suspended'] as Json?)?['note'] as String?,
  );
}

const _practiceKeys = {
  'five_prayers': Practice.fivePrayers,
  'most_prayers': Practice.mostPrayers,
  'learning': Practice.learning,
};

Json memberToJson(Member member) => {
  'firstName': member.firstName,
  'age': member.age,
  'gender': _nameOf(_genders, member.gender),
  'maritalStatus': _nameOf(_statuses, member.status),
  'marriageDelay': _nameOf(_delays, member.delay),
  // Chaîne vide : effacé. Le serveur garde l'ancienne valeur si le champ manque.
  'occupation': ?member.occupation,
  'quote': ?member.quote,
  if (member.practice case final practice?)
    'practice': _nameOf(_practiceKeys, practice),
  'children': ?member.children,
  'familyInformed': ?member.familyInformed,
  'language': member.language.name,
  'blurPhoto': member.privacy.contains(PrivacySetting.blurPhoto),
};

IdentityStatus identityFrom(Json json) =>
    IdentityStatus(switch (json['state']) {
      'pending' => IdentityState.pending,
      'approved' => IdentityState.approved,
      'rejected' => IdentityState.rejected,
      _ => IdentityState.none,
    }, note: json['note'] as String?);

InterestItem interestFrom(Json json) => InterestItem(
  profile: profileFrom(json['profile']! as Json),
  status: json['status'] == 'pending'
      ? InterestStatus.pending
      : InterestStatus.closed,
  sentAt: DateTime.parse(json['sentAt']! as String).toLocal(),
);

Message messageFrom(Json json) {
  final voice = json['voice'] as Json?;
  return Message(
    id: (json['id']! as num).toInt(),
    clientId: json['clientId']! as String,
    fromMe: json['fromMe']! as bool,
    text: _written(json['text']),
    voiceId: voice?['id'] as String?,
    voiceSeconds: (voice?['seconds'] as num?)?.toInt(),
  );
}

Conversation conversationFrom(Json json, {DateTime? now}) {
  final partner = json['partner']! as Json;
  final messages = (json['messages']! as List<Object?>).cast<Json>();
  final last = messages.isEmpty ? json['startedAt'] : messages.last['sentAt'];
  return Conversation(
    id: json['id']! as String,
    partner: profileFrom(partner),
    messages: [for (final message in messages) messageFrom(message)],
    lastActivity: _ago(
      DateTime.parse(last! as String).toLocal(),
      now ?? DateTime.now(),
    ),
    unread: json['unread']! as bool,
    stage: stageFrom(json),
    daysLeft: (json['daysLeft']! as num).toInt(),
    extended: json['extended']! as bool,
    closed: json['closed']! as bool,
    iAgreed: json['iAgreed']! as bool,
    partnerAgreed: json['partnerAgreed']! as bool,
    photoRequested: json['photoRequested']! as bool,
    partnerAsksPhoto: json['partnerAsksPhoto']! as bool,
    partnerPhotoShown: partner['photoShown']! as bool,
    myPhotoShown: json['myPhotoShown']! as bool,
  );
}

/// L'heure aujourd'hui, « Hier », sinon la date.
Localized _ago(DateTime at, DateTime now) {
  String two(int n) => n.toString().padLeft(2, '0');
  final days = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(at.year, at.month, at.day)).inHours;
  if (days < 12) {
    final time = '${two(at.hour)}:${two(at.minute)}';
    return Localized(fr: time, en: time);
  }
  if (days < 36) return const Localized(fr: 'Hier', en: 'Yesterday');
  final date = '${two(at.day)}/${two(at.month)}';
  return Localized(fr: date, en: date);
}
