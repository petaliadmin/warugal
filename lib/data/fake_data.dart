import '../domain/conversation.dart';
import '../domain/localized.dart';
import '../domain/profile.dart';

// Données fictives : aucun de ces profils ne correspond à une vraie personne.

const _withinYear = Localized(
  fr: 'Veut se marier dans l’année',
  en: 'Wants to marry within the year',
);
const _fivePrayers = Localized(fr: 'Cinq prières', en: 'Five prayers');

const fakeMen = [
  Profile(
    id: 'ibrahima',
    firstName: 'Ibrahima',
    age: 32,
    gender: Gender.man,
    portrait: PortraitId.ibrahima,
    occupation: Localized(
      fr: 'Ingénieur à Rufisque',
      en: 'Engineer in Rufisque',
    ),
    highlight: _withinYear,
    quote: Localized(
      fr: '«\u00a0Je cherche une épouse avec qui bâtir un foyer calme. J’aime la mer et les grandes tablées.\u00a0»',
      en: '“I am looking for a wife to build a peaceful home with. I love the sea and big family meals.”',
    ),
    practice: _fivePrayers,
  ),
  Profile(
    id: 'cheikh',
    firstName: 'Cheikh',
    age: 35,
    gender: Gender.man,
    portrait: PortraitId.cheikh,
    occupation: Localized(fr: 'Enseignant à Thiès', en: 'Teacher in Thiès'),
    highlight: _withinYear,
    quote: Localized(
      fr: '«\u00a0J’enseigne l’histoire. Je voudrais une maison pleine de livres et de rires.\u00a0»',
      en: '“I teach history. I would like a home full of books and laughter.”',
    ),
    practice: _fivePrayers,
    voiceSeconds: 24,
    photoBlurred: true,
  ),
  Profile(
    id: 'omar',
    firstName: 'Omar',
    age: 30,
    gender: Gender.man,
    portrait: PortraitId.omar,
    occupation: Localized(fr: 'Commerçant à Lyon', en: 'Shopkeeper in Lyon'),
    highlight: Localized(fr: 'Sa famille est informée', en: 'His family knows'),
    quote: Localized(
      fr: '«\u00a0Ma famille compte beaucoup. Je cherche une personne franche et patiente.\u00a0»',
      en: '“Family means a lot to me. I am looking for someone honest and patient.”',
    ),
    practice: _fivePrayers,
    voiceSeconds: 19,
  ),
];

const fakeWomen = [
  Profile(
    id: 'awa',
    firstName: 'Awa',
    age: 28,
    gender: Gender.woman,
    portrait: PortraitId.awa,
    occupation: Localized(fr: 'Infirmière à Dakar', en: 'Nurse in Dakar'),
    highlight: _withinYear,
    quote: Localized(
      fr: '«\u00a0Je cherche un époux doux et franc. J’aimerais rester près de ma mère.\u00a0»',
      en: '“I am looking for a gentle, honest husband. I would like to stay close to my mother.”',
    ),
    practice: _fivePrayers,
  ),
  Profile(
    id: 'khady',
    firstName: 'Khady',
    age: 31,
    gender: Gender.woman,
    portrait: PortraitId.khady,
    occupation: Localized(fr: 'Comptable à Thiès', en: 'Accountant in Thiès'),
    highlight: _withinYear,
    quote: Localized(
      fr: '«\u00a0J’aime cuisiner pour beaucoup de monde et apprendre chaque jour.\u00a0»',
      en: '“I love cooking for a crowd and learning something every day.”',
    ),
    practice: _fivePrayers,
    voiceSeconds: 22,
    photoBlurred: true,
  ),
  Profile(
    id: 'mariama',
    firstName: 'Mariama',
    age: 29,
    gender: Gender.woman,
    portrait: PortraitId.mariama,
    occupation: Localized(fr: 'Couturière à Lyon', en: 'Tailor in Lyon'),
    highlight: Localized(fr: 'Sa famille est informée', en: 'Her family knows'),
    quote: Localized(
      fr: '«\u00a0Je veux un foyer où l’on se parle. La confiance d’abord.\u00a0»',
      en: '“I want a home where we talk to each other. Trust comes first.”',
    ),
    practice: _fivePrayers,
    voiceSeconds: 26,
  ),
];

List<Profile> fakeProfiles(Gender gender) =>
    gender == Gender.man ? fakeMen : fakeWomen;

/// Échanges d'ouverture. Le membre fictif est Awa ou Ibrahima selon [seeking].
List<Conversation> fakeConversations(Gender seeking) {
  final partners = fakeProfiles(seeking);
  final me = fakeProfiles(seeking.other).first.firstName;
  return [
    Conversation(
      id: partners[0].id,
      partner: partners[0],
      unread: true,
      lastActivity: const Localized(fr: '14 h', en: '2 pm'),
      messages: [
        Message(
          id: 0,
          fromMe: false,
          text: Localized(
            fr: 'Assalamu alaykum $me. Merci d’avoir accepté.',
            en: 'Assalamu alaykum $me. Thank you for accepting.',
          ),
        ),
        const Message(
          id: 1,
          fromMe: true,
          text: Localized(
            fr: 'Wa alaykum salam. J’ai aimé votre franchise.',
            en: 'Wa alaykum salam. I liked your honesty.',
          ),
        ),
        const Message(
          id: 2,
          fromMe: false,
          voiceSeconds: 12,
          text: Localized(
            fr: 'Où aimeriez-vous vivre après le mariage\u00a0?',
            en: 'Where would you like to live after the wedding?',
          ),
        ),
      ],
    ),
    Conversation(
      id: partners[1].id,
      partner: partners[1],
      daysLeft: 26,
      lastActivity: const Localized(fr: 'Hier', en: 'Yesterday'),
      messages: const [
        Message(
          id: 0,
          fromMe: false,
          text: Localized(
            fr: 'Assalamu alaykum. Comment se passe votre semaine\u00a0?',
            en: 'Assalamu alaykum. How is your week going?',
          ),
        ),
        Message(
          id: 1,
          fromMe: true,
          text: Localized(
            fr: 'Merci, et vous\u00a0?',
            en: 'Good, thank you, and yours?',
          ),
        ),
      ],
    ),
  ];
}

/// Réponses vocales jouées à tour de rôle.
const fakeReplies = [
  (
    6,
    Localized(
      fr: 'Merci pour votre question. Je préfère vous répondre avec ma voix.',
      en: 'Thank you for your question. I would rather answer with my voice.',
    ),
  ),
  (
    7,
    Localized(
      fr: 'Oui, j’en ai parlé avec mes parents.',
      en: 'Yes, I have talked about it with my parents.',
    ),
  ),
  (
    8,
    Localized(
      fr: 'Incha’Allah. Et pour vous\u00a0?',
      en: 'Insha’Allah. What about you?',
    ),
  ),
];
