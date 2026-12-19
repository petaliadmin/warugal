part of 'strings.dart';

class StringsFr extends Strings {
  const StringsFr();

  static bool _startsWithVowel(String name) =>
      name.isNotEmpty && 'AEIOUYÉÈÊÀÂÎÔÛ'.contains(name[0].toUpperCase());

  String _of(String name) => _startsWithVowel(name) ? 'd’$name' : 'de $name';

  // Commun
  @override
  String get back => 'Retour';
  @override
  String get next => 'Continuer';
  @override
  String get later => 'Plus tard';
  @override
  String get listen => 'Écouter';
  @override
  String stepOf(int step, int total) => 'Étape $step sur $total';

  // Entrer
  @override
  String get enterApp => 'Entrer dans Warugal';
  @override
  String get chooseLanguage => 'Choisissez votre langue';
  @override
  String get chooseLanguageOther => 'Choose your language';
  @override
  String get readAloud => 'Les questions peuvent être lues à voix haute.';
  @override
  String get familiesImage =>
      'Deux familles réunies autour d’une calebasse de kola';
  @override
  String get welcomeTitle => 'Ici, on se rencontre pour se marier';
  @override
  String get welcomeBody =>
      'Des personnes vérifiées. Vos familles à vos côtés.';
  @override
  String get start => 'Commencer';
  @override
  String get haveAccount => 'J’ai déjà un compte';
  @override
  String get phoneTitle => 'Votre numéro\u00a0?';
  @override
  String get phoneBody =>
      'Pas de mot de passe à retenir. Personne ne verra ce numéro.';
  @override
  String get phoneLabel => 'Téléphone';
  @override
  String get receiveCode => 'Recevoir le code';
  @override
  String get codeTitle => 'Le code reçu';
  @override
  String get codeBody => 'Il se remplit tout seul à l’arrivée du SMS.';
  @override
  String get codeLabel => 'Code à 6 chiffres';
  @override
  String get resendCode => 'Renvoyer le code';
  @override
  String get codeSent => 'Nouveau code envoyé.';

  // Se présenter
  @override
  String get youAre => 'Vous êtes…';
  @override
  String get aWoman => 'Une femme';
  @override
  String get aMan => 'Un homme';
  @override
  String get adultsOnly => 'Réservé aux adultes de 18 ans et plus.';
  @override
  String get nameTitle => 'Votre prénom, votre âge';
  @override
  String get firstName => 'Prénom';
  @override
  String get age => 'Âge';
  @override
  String get oneYearLess => 'Un an de moins';
  @override
  String get oneYearMore => 'Un an de plus';
  @override
  String get statusTitle => 'Avez-vous déjà été marié(e)\u00a0?';
  @override
  String get statusBody =>
      'Dites-le simplement. La franchise évite les déceptions.';
  @override
  String get statusNever => 'Jamais';
  @override
  String get statusDivorced => 'Oui, divorcé(e)';
  @override
  String get statusWidowed => 'Oui, veuf ou veuve';
  @override
  String get statusMarried => 'Je suis marié';
  @override
  String get statusMarriedNote => 'Votre situation sera visible sur le profil';
  @override
  String get delayTitle => 'Quand aimeriez-vous vous marier\u00a0?';
  @override
  String get delayAsap => 'Dès que possible';
  @override
  String get delayYear => 'Dans l’année';
  @override
  String get delayTwoYears => 'Dans un an ou deux';
  @override
  String get delayNote =>
      'Nous vous présentons des personnes qui ont le même délai.';
  @override
  String get voiceTitle => 'Parlez, on vous écoute';
  @override
  String get voiceBody =>
      'Trente secondes suffisent. Dites qui vous êtes et ce que vous cherchez.';
  @override
  String get tapToSpeak => 'Touchez pour parler';
  @override
  String get recordIntro => 'Enregistrer ma présentation';
  @override
  String get stopRecording => 'Arrêter';
  @override
  String listening(int seconds) => 'Je vous écoute, $seconds s';
  @override
  String get recorded => 'C’est enregistré. Touchez pour refaire';
  @override
  String photoTitle({required bool blurred}) =>
      blurred ? 'Votre photo est floue' : 'Votre photo est visible';
  @override
  String photoBody({required bool blurred}) => blurred
      ? 'Vous décidez à qui la montrer, une personne à la fois.'
      : 'Les membres vérifiés la voient. Vous pouvez la rendre floue.';
  @override
  String get yourPhoto => 'Votre photo';
  @override
  String get keepPhoto => 'Garder cette photo';
  @override
  String get shootPhoto => 'Prendre une photo';
  @override
  String get pickPhoto => 'Choisir dans la galerie';
  @override
  String get removePhoto => 'Retirer ma photo';
  @override
  String get photoWaiting =>
      'Votre photo n’est pas encore partie. Touchez pour réessayer.';
  @override
  String get myPhoto => 'Ma photo';
  @override
  String get privateExchange => 'Échange privé, entre vous deux';
  @override
  String get interestsTitle => 'Intérêts';
  @override
  String get interestsReceived => 'Reçus';
  @override
  String get interestsSent => 'Envoyés';
  @override
  String get noReceived =>
      'Personne pour l’instant. Quand quelqu’un s’intéresse à vous, '
      'vous le verrez ici.';
  @override
  String get noSent =>
      'Vous n’avez pas encore dit votre intérêt. Les profils du jour '
      'vous attendent dans Rencontrer.';
  @override
  String get acceptInterest => 'Accepter';
  @override
  String get declineInterest => 'Décliner';
  @override
  String get withdrawInterest => 'Retirer';
  @override
  String get waitingAnswer => 'En attente de réponse';
  @override
  String get noFollowUp => 'Sans suite';
  @override
  String ago(Duration elapsed) => switch (elapsed) {
    Duration(inMinutes: < 1) => 'À l’instant',
    Duration(inHours: < 1) => 'Il y a ${elapsed.inMinutes} min',
    Duration(inDays: < 1) => 'Il y a ${elapsed.inHours} h',
    _ => 'Il y a ${elapsed.inDays} j',
  };
  @override
  String get myInterests => 'Mes intérêts';
  @override
  String myInterestsNote(int waiting) => switch (waiting) {
    0 => 'Reçus et envoyés',
    1 => 'Un intérêt attend votre réponse',
    _ => '$waiting intérêts attendent votre réponse',
  };
  @override
  String interestsLabel(int waiting) => 'Intérêts, $waiting en attente';
  @override
  String get signOut => 'Se déconnecter';
  @override
  String get signOutNote =>
      'Votre profil et vos échanges restent enregistrés. '
      'Vous les retrouverez avec votre numéro.';
  @override
  String get myIdentity => 'Mon identité';
  @override
  String identityNote(IdentityState state) => switch (state) {
    IdentityState.none => 'Pas encore vérifiée',
    IdentityState.pending => 'En cours de vérification',
    IdentityState.approved => 'Vérifiée',
    IdentityState.rejected => 'À refaire',
  };
  @override
  String get idSelfieTitle => 'Maintenant, votre visage';
  @override
  String get idSelfieBody =>
      'Un selfie de face, bien éclairé, sans lunettes de soleil. '
      'L’équipe le compare à la photo de la pièce.';
  @override
  String get takeSelfie => 'Prendre le selfie';
  @override
  String get idPendingTitle => 'Merci, c’est envoyé';
  @override
  String get idPendingBody =>
      'Une personne de l’équipe compare vos deux photos, en général sous '
      '24 heures. Vous serez prévenu, et les photos seront effacées.';
  @override
  String get idApprovedTitle => 'Votre identité est vérifiée';
  @override
  String get idApprovedBody =>
      'Votre profil porte la mention « Identité vérifiée ». '
      'Vos photos de contrôle ont été effacées.';
  @override
  String get idRejectedTitle => 'Vérification à refaire';
  @override
  String idRejectedBody(String? note) =>
      'L’équipe n’a pas pu valider vos photos'
      '${note == null ? '' : ' : $note'}. '
      'Recommencez avec une pièce bien lisible et un selfie net.';
  @override
  String get startAgain => 'Recommencer';
  @override
  String get contactTitle => 'Parler à l’équipe';
  @override
  String get contactBody =>
      'Une question, un problème, une idée ? Écrivez-nous. Nous lisons '
      'chaque message, et revenons vers vous au numéro de votre compte si besoin.';
  @override
  String get contactHint => 'Votre message';
  @override
  String get contactSend => 'Envoyer';
  @override
  String get contactSent => 'Merci, votre message est bien arrivé.';
  @override
  String get reportVoiceTitle => 'Racontez ce qui s’est passé';
  @override
  String reportVoiceBody(Gender other) =>
      'Seule l’équipe écoutera ce message. '
      '${other == Gender.man ? 'Il' : 'Elle'} n’en saura rien.';
  @override
  String get sendReport => 'Envoyer le signalement';
  @override
  String get editProfile => 'Mon profil';
  @override
  String get editProfileNote => 'Prénom, métier, phrase, situation';
  @override
  String get fieldOccupation => 'Métier et ville';
  @override
  String get occupationHint => 'Infirmière à Thiès';
  @override
  String get fieldQuote => 'Votre phrase';
  @override
  String get quoteHint => 'Ce que vous cherchez, en quelques mots';
  @override
  String practiceName(Practice practice) => switch (practice) {
    Practice.fivePrayers => 'Cinq prières',
    Practice.mostPrayers => 'Souvent',
    Practice.learning => 'J’apprends',
  };
  @override
  String get familyInformedLabel => 'Ma famille est au courant';
  @override
  String get familyInformedNote =>
      'Elle sait que je cherche à me marier par Warugal.';
  @override
  String get save => 'Enregistrer';
  @override
  String get profileSaved => 'Profil enregistré.';
  @override
  String get firstNameRequired => 'Indiquez votre prénom.';
  @override
  String get seekingTitle => 'Âges recherchés';
  @override
  String get seekingBody =>
      'Les profils proposés dès demain seront dans cette tranche. '
      'Les autres membres font de même de leur côté.';
  @override
  String seekingNote(int? min, int? max) => switch ((min, max)) {
    (null, null) => 'Tous les âges',
    (final a?, null) => 'À partir de $a ans',
    (null, final b?) => 'Jusqu’à $b ans',
    (final a?, final b?) => 'De $a à $b ans',
  };
  @override
  String get seekingFrom => 'À partir de';
  @override
  String get seekingTo => 'Jusqu’à';
  @override
  String get noLimit => 'Sans limite';
  @override
  String get suspendedTitle => 'Votre compte est suspendu';
  @override
  String get suspendedBody =>
      'L’équipe a suspendu votre compte après un signalement. Vous n’êtes '
      'plus proposé, et vos échanges sont fermés. Si vous pensez à une '
      'erreur, écrivez-nous.';
  @override
  String suspendedReason(String note) => 'Raison donnée : $note';
  @override
  String get changePhone => 'Changer de numéro';
  @override
  String get changePhoneNote => 'Nouvelle puce ? Gardez votre compte.';
  @override
  String get newPhoneTitle => 'Votre nouveau numéro';
  @override
  String get newPhoneBody =>
      'Nous y envoyons un code. Votre profil et vos échanges restent les mêmes.';
  @override
  String get phoneChanged => 'Numéro changé. Votre compte est le même.';
  @override
  String get myPhotoBody =>
      'Une photo récente, de face, seule. Les autres membres ne voient jamais '
      'les informations cachées dans le fichier, comme le lieu.';
  @override
  String get noPhotoYet =>
      'Sans photo, votre profil montre une illustration. Une vraie photo '
      'inspire davantage confiance.';
  @override
  String get idImage => 'Carte d’identité vérifiée';
  @override
  String get idTitle => 'Prouvez que c’est bien vous';
  @override
  String get idDocument => 'Votre pièce d’identité';
  @override
  String get idDocumentNote => 'Une photo suffit';
  @override
  String get idFace => 'Votre visage';
  @override
  String get idFaceNote => 'Un selfie de deux secondes';
  @override
  String get idErased => 'Votre pièce est effacée après le contrôle.';
  @override
  String get takePhoto => 'Prendre la photo';
  // Rencontrer
  @override
  String get tabMeet => 'Rencontrer';
  @override
  String get tabMessages => 'Messages';
  @override
  String get tabMe => 'Moi';
  @override
  String profileCount(int position, int total) => 'Profil $position sur $total';
  @override
  String seeYouTomorrow(String name) => 'À demain, $name';
  @override
  String notificationsLabel(int count) => 'Notifications, $count nouvelles';
  @override
  String blurredPhotoOf(String name) => 'Photo floutée de $name';
  @override
  String nameAndAge(String name, int age) => '$name, $age ans';
  @override
  String get verifiedId => 'Identité vérifiée';
  @override
  String get seeProfile => 'Voir le profil complet';
  @override
  String hearVoice(Gender gender) => 'Écouter sa voix';
  @override
  String get pass => 'Passer';
  @override
  String get interested => 'Ça m’intéresse';
  @override
  String get teaImage => 'Théière et trois verres d’ataya';
  @override
  String get doneTitle => 'C’est tout pour\u00a0aujourd’hui';
  @override
  String get doneBody =>
      'Trois profils par jour, pas plus. Prenez le temps d’un thé, les prochains arrivent demain matin.';
  @override
  String get reportProfile => 'Signaler ce profil';
  @override
  String get factStatus => 'Situation';
  @override
  String get factChildren => 'Enfants';
  @override
  String get factMarriage => 'Mariage';
  @override
  String get factPolygamy => 'Polygamie';
  @override
  String get factPractice => 'Pratique';
  @override
  String factFamily(Gender gender) => 'Sa famille';
  @override
  String neverMarried(Gender gender) =>
      gender == Gender.man ? 'Jamais marié' : 'Jamais mariée';
  @override
  String get none => 'Aucun';
  @override
  String get yes => 'Oui';
  @override
  String get no => 'Non';
  @override
  String get informed => 'Informée';
  @override
  String get notInformed => 'Pas encore informée';
  @override
  String seconds(int count) => '$count s';
  @override
  String get halfClothImage => 'Un pagne tissé à moitié';
  @override
  String get interestTitle => 'La moitié du pagne est tissée';
  @override
  String interestBody(String name, Gender gender) =>
      '$name a 7 jours pour répondre. ${gender == Gender.man ? 'S’il dit' : 'Si elle dit'} non, vous n’aurez rien à faire.';
  @override
  String get cancelInterest => 'Annuler mon intérêt';
  @override
  String get newsTitle => 'Quoi de neuf';
  @override
  String saidYes(String name) => '$name a dit oui';
  @override
  String get youCanTalk => 'Vous pouvez vous parler';
  @override
  String get threeNewProfiles => 'Trois nouveaux profils';
  @override
  String get idErasedNews => 'Votre pièce a été effacée';
  @override
  String hour(int hour) => '$hour h';
  @override
  String get yesterday => 'Hier';
  @override
  String get twoReminders => 'Deux rappels par jour, jamais la nuit.';
  @override
  String get bothYes => 'Vous avez dit oui\ntous les deux';
  @override
  String awaitsSalam(String name) => '$name attend votre salam.';
  @override
  String get saySalam => 'Dire salam';

  // Se parler
  @override
  String voiceSummary(int seconds) => 'Message vocal, $seconds s';
  @override
  String youSaid(String text) => 'Vous\u00a0: $text';
  @override
  String get twoPeople =>
      'Vous parlez à deux personnes. C’est le maximum, pour bien se connaître.';
  @override
  String get noConversation =>
      'Aucun échange en cours. Le prochain commencera par un oui des deux côtés.';
  @override
  String get reportOrStop => 'Signaler ou arrêter';
  @override
  String daysLeft(int days) => '$days jours';
  @override
  String get playVoice => 'Écouter le message vocal';
  @override
  String get pauseVoice => 'Mettre en pause';
  @override
  String get transcribing => 'Transcription en cours';
  @override
  String isRecording(String name) => '$name enregistre…';
  @override
  List<(String, String)> get quickReplies => const [
    (
      'Près de ma mère. Et vous\u00a0?',
      'Près de ma mère, les premières années. Et vous\u00a0?',
    ),
    (
      'Que pensent vos parents\u00a0?',
      'Comment vos parents voient-ils ce mariage\u00a0?',
    ),
    ('Je préfère y réfléchir', 'Je préfère y réfléchir, si vous voulez bien.'),
  ];
  @override
  String get questionIdeas => 'Des idées de questions';
  @override
  String get yourMessage => 'Votre message';
  @override
  String get write => 'Écrire';
  @override
  String get speak => 'Parler';
  @override
  String get send => 'Envoyer';
  @override
  String get cancelVoice => 'Annuler le message vocal';
  @override
  String get sendVoice => 'Envoyer le message vocal';
  @override
  String get questionsTitle => 'De quoi parler\u00a0?';
  @override
  List<(String, List<String>)> get topics => const [
    (
      'Le foyer',
      [
        'Qui fait quoi à la maison, selon vous\u00a0?',
        'Où voulez-vous vivre après le mariage\u00a0?',
        'Travaillerons-nous tous les deux\u00a0?',
        'Combien d’enfants aimeriez-vous\u00a0?',
      ],
    ),
    (
      'La famille',
      [
        'Comment vos parents voient-ils ce mariage\u00a0?',
        'Vivrons-nous avec la belle-famille\u00a0?',
        'Quelle place pour vos frères et sœurs\u00a0?',
        'Qui doit être présent à la rencontre\u00a0?',
      ],
    ),
    (
      'La foi',
      [
        'Comment vivez-vous votre foi au quotidien\u00a0?',
        'Suivez-vous une confrérie\u00a0?',
        'Que pensez-vous de la polygamie\u00a0?',
        'Comment élever nos enfants dans la foi\u00a0?',
      ],
    ),
    (
      'L’argent',
      [
        'Comment gérer l’argent du ménage\u00a0?',
        'Avez-vous des dettes à partager\u00a0?',
        'Comment voyez-vous la dot\u00a0?',
        'Aidez-vous votre famille chaque mois\u00a0?',
      ],
    ),
  ];
  @override
  String get tapQuestion => 'Touchez une question pour l’envoyer.';
  @override
  String photoOf(String name) => 'La photo ${_of(name)}';
  @override
  String get notNow => 'Pas maintenant';
  @override
  String get keepTalking => 'Continuer à parler';
  @override
  String get blurAgain => 'Flouter à nouveau';
  @override
  String get offline =>
      'Pas de réseau. Continuez, tout partira dès son retour.';
  @override
  String get willLeave => 'Partira au retour du réseau';
  @override
  String voiceKept(int kilobytes) =>
      'Vocal gardé sur votre téléphone, $kilobytes Ko';
  @override
  String get backToMessages => 'Retour aux messages';

  // Avancer vers le mariage
  @override
  String journeyTitle(String name) => 'Votre pagne, avec $name';
  @override
  String journeyImage(int done) => 'Pagne tissé, $done étapes sur quatre';
  @override
  String get stageEngaged => 'Fiançailles';
  @override
  String get stageEngagedNote => 'Une date, avec vos familles';
  @override
  String get stageExchange => 'Échange';
  @override
  String stageExchangeNote(int days) => 'Encore $days jours pour se connaître';
  @override
  String get stageExchangeDone => 'Vous avez appris à vous connaître';
  @override
  String get stageInterest => 'Intérêt';
  @override
  String get stageInterestNote => 'Oui des deux côtés';
  @override
  String get done => 'Fait';
  @override
  String get current => 'En cours';
  @override
  String get upNext => 'Ensuite';
  @override
  String get setDate => 'Annoncer les fiançailles';
  @override
  String get stopKindly => 'Arrêter avec respect';
  @override
  String get checkpointTitle => 'Trente jours déjà. On fait quoi\u00a0?';
  @override
  String checkpointBody(String name) =>
      '$name reçoit la même question. Chacun répond librement.';
  @override
  String get fifteenMore => 'Encore 15 jours';
  @override
  String get onlyOnce => 'Une seule fois';
  @override
  String get weStop => 'On s’arrête là';
  @override
  String get weTellThem => 'Nous l’annonçons avec vous';
  @override
  String congratulations(String a, String b) => 'Félicitations $a et $b';
  @override
  String get engagedBody =>
      'Qu’Allah bénisse votre union. Votre pagne est entier, vous n’avez plus besoin de nous.';
  @override
  String get keepCloth => 'Garder notre pagne en souvenir';
  @override
  String get closeBoth => 'Fermer nos deux profils';
  @override
  String get farewellTitle => 'Dire au revoir, avec respect';
  @override
  String get farewellBody =>
      'Choisissez les mots. Personne ne disparaît sans réponse.';
  @override
  List<String> farewells(Gender me) => [
    'Merci pour nos échanges. Je pense que nous cherchons des choses différentes. Je vous souhaite le meilleur.',
    'Après en avoir parlé avec ma famille, je préfère m’arrêter ici. Merci pour votre respect.',
    me == Gender.woman
        ? 'Je ne suis pas prête à continuer. Qu’Allah vous accorde une bonne épouse.'
        : 'Je ne suis pas prêt à continuer. Qu’Allah vous accorde un bon époux.',
  ];
  @override
  String get sendAndStop => 'Envoyer et arrêter';
  @override
  String get keepGoing => 'Continuer l’échange';

  // Moi et ma sécurité
  @override
  String get myIntro => 'Ma présentation';
  @override
  String get noIntro => 'Pas encore enregistrée. Votre voix rassure.';
  @override
  String voiceOf(int seconds) => 'Vocal de $seconds secondes';
  @override
  String get mySafety => 'Ma sécurité';
  @override
  String get safetyNote => 'Photo, rappels, présence';
  @override
  String get language => 'Langue';
  @override
  String get talkToUs => 'Parler à notre équipe';
  @override
  String get talkToUsNote => 'Par message écrit ou vocal';
  @override
  String get blurPhoto => 'Photo floue';
  @override
  String get blurPhotoNote => 'Vous choisissez à qui la montrer';
  @override
  String get discreet => 'Rappels discrets';
  @override
  String get discreetNote => 'Aucun nom sur l’écran verrouillé';
  @override
  String get hidePresence => 'Cacher quand je suis là';
  @override
  String get hidePresenceNote => 'Personne ne voit votre présence';
  @override
  String get pause => 'Faire une pause';
  @override
  String get pauseNote => 'Votre profil n’est plus proposé';
  @override
  String get deleteAccount => 'Supprimer mon compte et mes données';
  @override
  String get reportTitle => 'Quelque chose ne va pas\u00a0?';
  @override
  String reportPrivate(Gender gender) =>
      'Personne n’est averti, pas même ${gender == Gender.man ? 'lui' : 'elle'}.';
  @override
  String reportMoney(Gender gender) =>
      '${gender == Gender.man ? 'Il' : 'Elle'} demande de l’argent';
  @override
  String reportWords(Gender gender) => 'Ses propos sont déplacés';
  @override
  String get reportFake => 'Le profil est faux';
  @override
  String get reportPressure => 'On me met la pression';
  @override
  String reportPressureNote(Gender gender) =>
      '${gender == Gender.man ? 'Lui' : 'Elle'}, ou quelqu’un de ma famille';
  @override
  String get explainByVoice => 'L’expliquer avec ma voix';
  @override
  String get stopWithoutReport => 'Arrêter l’échange, sans signaler';
  @override
  String get reportedTitle => 'Vous avez bien fait';
  @override
  String get reportedBody =>
      'L’échange est en pause. Une personne de notre équipe lit votre message et vous répond ici.';
  @override
  String get reportedDanger =>
      'Si vous êtes en danger, appelez d’abord les secours de votre pays ou une personne de confiance.';
  @override
  String get stopTalking => 'Arrêter l’échange';
  @override
  String get photoVisible => 'Visible';
  @override
  String get photoBlurred => 'Floue';
  @override
  String get blurredByChoice => 'Photo floue, par choix';
  @override
  String askPhotoTitle(String name) => '$name garde sa photo floue';
  @override
  String get askPhotoBody =>
      'C’est son choix. Vous pouvez demander à la voir, sans insister.';
  @override
  String get askPhoto => 'Demander à la voir';
  @override
  String get photoAskedTitle => 'Demande envoyée';
  @override
  String photoAskedBody(String name) =>
      '$name répond librement. Un non reste un non.';
  @override
  String photoShownTitle(String name) => '$name vous montre sa photo';
  @override
  String get photoShownBody => 'Elle reste floue pour les autres membres.';
  @override
  String showMineTitle(String name) => 'Montrer votre photo à $name\u00a0?';
  @override
  String get showMineBody => 'Elle reste floue pour les autres membres.';
  @override
  String mineShownTitle(String name) => '$name voit votre photo';
  @override
  String get showMine => 'Montrer ma photo';

  @override
  String get chooseCountry => 'Choisir le pays';
  @override
  String get searchCountry => 'Pays ou indicatif';
  @override
  String get oftenChosen => 'Souvent choisis';
  @override
  String get allCountriesLabel => 'Tous les pays';
  @override
  String get noCountryFound =>
      'Aucun pays trouvé. Essayez l’indicatif, par exemple 221.';
  @override
  String countryButton(String name, String dialCode) =>
      'Pays\u00a0: $name, +$dialCode. Changer';
  @override
  String phoneIssue(PhoneIssue issue, String country) => switch (issue) {
    PhoneIssue.empty => 'Écrivez votre numéro de téléphone.',
    PhoneIssue.tooShort => 'Il manque des chiffres.',
    PhoneIssue.notMobile => 'Ce n’est pas un numéro de mobile ($country).',
  };
  @override
  String codeSentTo(String phone) => 'Envoyé au $phone';
  @override
  String get codeIncomplete => 'Le code a 6 chiffres.';
  @override
  String resendIn(int seconds) => 'Renvoyer le code dans $seconds s';
  @override
  String failure(Failure failure) => switch (failure) {
    Failure.offline => 'Pas de réseau. Réessayez dans un instant.',
    Failure.invalidPhone => 'Ce numéro de mobile n’existe pas.',
    Failure.countryNotSupported =>
      'Nous n’envoyons pas encore de SMS dans ce pays.',
    Failure.invalidCode => 'Ce code n’est pas bon, ou il a expiré.',
    Failure.tooManyRequests => 'Trop d’essais. Attendez quelques minutes.',
    Failure.smsUnavailable => 'Le SMS n’est pas parti. Réessayez.',
    Failure.signedOut => 'Reconnectez-vous avec votre numéro.',
    Failure.profileRequired => 'Terminez d’abord votre inscription.',
    Failure.identityRequired => 'Votre identité doit d’abord être vérifiée.',
    Failure.tooManyExchanges =>
      'Vous parlez déjà à deux personnes. C’est le maximum.',
    Failure.alreadyExtended => 'Le délai a déjà été prolongé une fois.',
    Failure.exchangeClosed => 'Cet échange est terminé.',
    Failure.invalidMedia => 'Ce fichier n’a pas pu être envoyé. Essayez une autre photo ou réenregistrez.',
    Failure.microphoneDenied => 'Warugal n’a pas accès au micro. Autorisez-le dans les réglages du téléphone.',
    Failure.notFound => 'Ce contenu n’est plus disponible.',
    Failure.alreadyVerified => 'Votre identité est déjà vérifiée.',
    Failure.suspended => 'Votre compte est suspendu.',
    Failure.phoneTaken => 'Ce numéro est déjà utilisé par un autre compte.',
    Failure.unknown => 'Quelque chose n’a pas marché. Réessayez.',
  };
  @override
  String get unreachable => 'Pas de réseau';
  @override
  String get unreachableBody =>
      'Vos profils et vos messages apparaîtront dès son retour.';
  @override
  String get retry => 'Réessayer';
  @override
  String get seeAgain => 'Revoir le profil passé';
  @override
  String get swipeHint =>
      'Glissez la carte\u00a0: à droite si ça vous intéresse, à gauche pour passer.';
  @override
  String get confirmDelete => 'Touchez encore\u00a0: tout sera effacé';
  @override
  String closedBy(String name) => '$name a mis fin à l’échange.';
  @override
  String asksPhoto(String name) => '$name aimerait voir votre photo';
  @override
  String waitingAgreement(String name) =>
      'Vous avez dit oui. $name doit encore accepter.';
  @override
  String partnerAgreed(String name) =>
      '$name est d’accord pour l’étape suivante.';
  @override
  String get firstNameNeeded => 'Écrivez votre prénom.';
  @override
  String get newMessage => 'Nouveau message';
  @override
  String get noNews => 'Rien de neuf pour l’instant.';
}
