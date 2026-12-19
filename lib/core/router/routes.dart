/// Noms des écrans.
abstract final class Routes {
  static const opening = '/ouverture';
  static const language = '/langue';
  static const welcome = '/bienvenue';
  static const phone = '/telephone';
  static const country = '/pays';
  static const code = '/code';
  static const gender = '/je-suis';
  static const name = '/prenom';
  static const status = '/situation';
  static const delay = '/delai';
  static const voiceIntro = '/voix';
  static const photo = '/photo';
  static const identity = '/verification';

  static const meet = '/rencontrer';
  static const profile = '/profil';
  static const interestSent = '/interet';
  static const doneForToday = '/a-demain';
  static const notifications = '/notifications';
  static const interests = '/interets';
  static const bothSaidYes = '/accord';

  static const messages = '/messages';
  static const conversation = '/conversation';
  static const questions = '/questions';
  static const unveil = '/devoiler';
  static const offline = '/sans-reseau';

  static const journey = '/parcours';
  static const checkpoint = '/point';
  static const engaged = '/fiancailles';
  static const farewell = '/clore';

  static const me = '/moi';
  static const myPhoto = '/ma-photo';
  static const safety = '/securite';
  static const report = '/signaler';
  static const reportVoice = '/signaler-voix';
  static const contact = '/contact';
  static const editProfile = '/mon-profil';
  static const seeking = '/ages-recherches';
  static const changePhone = '/changer-numero';
  static const suspended = '/suspendu';
  static const reported = '/signal-recu';

  static const all = [
    opening, language, welcome, phone, country, code, //
    gender, name, status, delay, voiceIntro, photo, identity,
    meet,
    profile,
    interestSent,
    doneForToday,
    notifications,
    interests,
    bothSaidYes,
    messages, conversation, questions, unveil, offline,
    journey, checkpoint, engaged, farewell,
    me, myPhoto, safety, report, reportVoice, reported, contact,
    editProfile, seeking, changePhone, suspended,
  ];
}
