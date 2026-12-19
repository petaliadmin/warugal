part of 'strings.dart';

class StringsEn extends Strings {
  const StringsEn();

  // Commun
  @override
  String get back => 'Back';
  @override
  String get next => 'Continue';
  @override
  String get later => 'Later';
  @override
  String get listen => 'Listen';
  @override
  String stepOf(int step, int total) => 'Step $step of $total';

  // Entrer
  @override
  String get enterApp => 'Enter Warugal';
  @override
  String get chooseLanguage => 'Choose your language';
  @override
  String get chooseLanguageOther => 'Choisissez votre langue';
  @override
  String get readAloud => 'Questions can be read aloud.';
  @override
  String get familiesImage =>
      'Two families gathered around a bowl of kola nuts';
  @override
  String get welcomeTitle => 'Meet here, to get married';
  @override
  String get welcomeBody => 'Verified people. Your families by your side.';
  @override
  String get start => 'Get started';
  @override
  String get haveAccount => 'I already have an account';
  @override
  String get phoneTitle => 'Your phone number?';
  @override
  String get phoneBody =>
      'No password to remember. Nobody will see this number.';
  @override
  String get phoneLabel => 'Phone';
  @override
  String get receiveCode => 'Send me the code';
  @override
  String get codeTitle => 'Your code';
  @override
  String get codeBody => 'It fills in by itself when the text arrives.';
  @override
  String get codeLabel => '6-digit code';
  @override
  String get resendCode => 'Send the code again';
  @override
  String get codeSent => 'New code sent.';

  // Se présenter
  @override
  String get youAre => 'You are…';
  @override
  String get aWoman => 'A woman';
  @override
  String get aMan => 'A man';
  @override
  String get adultsOnly => 'For adults aged 18 and over only.';
  @override
  String get nameTitle => 'Your first name, your age';
  @override
  String get firstName => 'First name';
  @override
  String get age => 'Age';
  @override
  String get oneYearLess => 'One year less';
  @override
  String get oneYearMore => 'One year more';
  @override
  String get statusTitle => 'Have you been married before?';
  @override
  String get statusBody => 'Just say it. Honesty avoids disappointment.';
  @override
  String get statusNever => 'Never';
  @override
  String get statusDivorced => 'Yes, divorced';
  @override
  String get statusWidowed => 'Yes, widowed';
  @override
  String get statusMarried => 'I am married';
  @override
  String get statusMarriedNote => 'Your situation will show on your profile';
  @override
  String get delayTitle => 'When would you like to marry?';
  @override
  String get delayAsap => 'As soon as possible';
  @override
  String get delayYear => 'Within the year';
  @override
  String get delayTwoYears => 'In a year or two';
  @override
  String get delayNote => 'We introduce you to people with the same timing.';
  @override
  String get voiceTitle => 'Speak, we are listening';
  @override
  String get voiceBody =>
      'Thirty seconds is enough. Say who you are and what you are looking for.';
  @override
  String get tapToSpeak => 'Tap to speak';
  @override
  String get recordIntro => 'Record my introduction';
  @override
  String get stopRecording => 'Stop';
  @override
  String listening(int seconds) => 'Listening, $seconds s';
  @override
  String get recorded => 'Recorded. Tap to start over';
  @override
  String photoTitle({required bool blurred}) =>
      blurred ? 'Your photo is blurred' : 'Your photo is visible';
  @override
  String photoBody({required bool blurred}) => blurred
      ? 'You decide who sees it, one person at a time.'
      : 'Verified members can see it. You can blur it.';
  @override
  String get yourPhoto => 'Your photo';
  @override
  String get keepPhoto => 'Keep this photo';
  @override
  String get shootPhoto => 'Take a photo';
  @override
  String get pickPhoto => 'Choose from gallery';
  @override
  String get removePhoto => 'Remove my photo';
  @override
  String get photoWaiting => 'Your photo has not been sent yet. Tap to retry.';
  @override
  String get myPhoto => 'My photo';
  @override
  String get privateExchange => 'Private, just the two of you';
  @override
  String get interestsTitle => 'Interests';
  @override
  String get interestsReceived => 'Received';
  @override
  String get interestsSent => 'Sent';
  @override
  String get noReceived =>
      'Nobody yet. When someone is interested in you, you will see it here.';
  @override
  String get noSent =>
      'You have not shown interest yet. Today’s profiles are waiting in Meet.';
  @override
  String get acceptInterest => 'Accept';
  @override
  String get declineInterest => 'Decline';
  @override
  String get withdrawInterest => 'Withdraw';
  @override
  String get waitingAnswer => 'Waiting for an answer';
  @override
  String get noFollowUp => 'No follow-up';
  @override
  String ago(Duration elapsed) => switch (elapsed) {
    Duration(inMinutes: < 1) => 'Just now',
    Duration(inHours: < 1) => '${elapsed.inMinutes} min ago',
    Duration(inDays: < 1) => '${elapsed.inHours} h ago',
    _ => '${elapsed.inDays} d ago',
  };
  @override
  String get myInterests => 'My interests';
  @override
  String myInterestsNote(int waiting) => switch (waiting) {
    0 => 'Received and sent',
    1 => 'One interest awaits your answer',
    _ => '$waiting interests await your answer',
  };
  @override
  String interestsLabel(int waiting) => 'Interests, $waiting waiting';
  @override
  String get signOut => 'Sign out';
  @override
  String get signOutNote =>
      'Your profile and conversations stay saved. '
      'Sign in again with your number.';
  @override
  String get myIdentity => 'My identity';
  @override
  String identityNote(IdentityState state) => switch (state) {
    IdentityState.none => 'Not verified yet',
    IdentityState.pending => 'Being checked',
    IdentityState.approved => 'Verified',
    IdentityState.rejected => 'To be done again',
  };
  @override
  String get idSelfieTitle => 'Now, your face';
  @override
  String get idSelfieBody =>
      'A selfie facing the camera, well lit, no sunglasses. '
      'The team compares it with the photo on your document.';
  @override
  String get takeSelfie => 'Take the selfie';
  @override
  String get idPendingTitle => 'Thank you, it is sent';
  @override
  String get idPendingBody =>
      'Someone from the team compares your two photos, usually within '
      '24 hours. You will be told, and the photos will be erased.';
  @override
  String get idApprovedTitle => 'Your identity is verified';
  @override
  String get idApprovedBody =>
      'Your profile shows “Identity verified”. '
      'Your check photos have been erased.';
  @override
  String get idRejectedTitle => 'Check to be done again';
  @override
  String idRejectedBody(String? note) =>
      'The team could not validate your photos'
      '${note == null ? '' : ': $note'}. '
      'Try again with a readable document and a sharp selfie.';
  @override
  String get startAgain => 'Start again';
  @override
  String get contactTitle => 'Talk to the team';
  @override
  String get contactBody =>
      'A question, a problem, an idea? Write to us. We read every message, '
      'and get back to you on your account number if needed.';
  @override
  String get contactHint => 'Your message';
  @override
  String get contactSend => 'Send';
  @override
  String get contactSent => 'Thank you, your message has arrived.';
  @override
  String get reportVoiceTitle => 'Tell us what happened';
  @override
  String reportVoiceBody(Gender other) =>
      'Only the team will listen to this message. '
      '${other == Gender.man ? 'He' : 'She'} will never know.';
  @override
  String get sendReport => 'Send the report';
  @override
  String get editProfile => 'My profile';
  @override
  String get editProfileNote => 'Name, work, sentence, situation';
  @override
  String get fieldOccupation => 'Work and city';
  @override
  String get occupationHint => 'Nurse in Thiès';
  @override
  String get fieldQuote => 'Your sentence';
  @override
  String get quoteHint => 'What you are looking for, in a few words';
  @override
  String practiceName(Practice practice) => switch (practice) {
    Practice.fivePrayers => 'Five prayers',
    Practice.mostPrayers => 'Most prayers',
    Practice.learning => 'Learning',
  };
  @override
  String get familyInformedLabel => 'My family knows';
  @override
  String get familyInformedNote =>
      'They know I am looking to marry through Warugal.';
  @override
  String get save => 'Save';
  @override
  String get profileSaved => 'Profile saved.';
  @override
  String get firstNameRequired => 'Enter your first name.';
  @override
  String get seekingTitle => 'Ages I am looking for';
  @override
  String get seekingBody =>
      'Profiles shown from tomorrow will be in this range. '
      'Other members do the same on their side.';
  @override
  String seekingNote(int? min, int? max) => switch ((min, max)) {
    (null, null) => 'All ages',
    (final a?, null) => 'From $a',
    (null, final b?) => 'Up to $b',
    (final a?, final b?) => 'From $a to $b',
  };
  @override
  String get seekingFrom => 'From';
  @override
  String get seekingTo => 'Up to';
  @override
  String get noLimit => 'No limit';
  @override
  String get suspendedTitle => 'Your account is suspended';
  @override
  String get suspendedBody =>
      'The team suspended your account after a report. You are no longer '
      'shown, and your conversations are closed. If you think this is a '
      'mistake, write to us.';
  @override
  String suspendedReason(String note) => 'Reason given: $note';
  @override
  String get changePhone => 'Change my number';
  @override
  String get changePhoneNote => 'New SIM? Keep your account.';
  @override
  String get newPhoneTitle => 'Your new number';
  @override
  String get newPhoneBody =>
      'We send a code to it. Your profile and conversations stay the same.';
  @override
  String get phoneChanged => 'Number changed. Your account is the same.';
  @override
  String get myPhotoBody =>
      'A recent photo, facing the camera, alone. Other members never see the '
      'details hidden in the file, such as the place.';
  @override
  String get noPhotoYet =>
      'Without a photo, your profile shows an illustration. A real photo '
      'builds more trust.';
  @override
  String get idImage => 'Verified identity card';
  @override
  String get idTitle => 'Prove it is really you';
  @override
  String get idDocument => 'Your identity document';
  @override
  String get idDocumentNote => 'One photo is enough';
  @override
  String get idFace => 'Your face';
  @override
  String get idFaceNote => 'A two-second selfie';
  @override
  String get idErased => 'Your document is erased after the check.';
  @override
  String get takePhoto => 'Take the photo';
  // Rencontrer
  @override
  String get tabMeet => 'Meet';
  @override
  String get tabMessages => 'Messages';
  @override
  String get tabMe => 'Me';
  @override
  String profileCount(int position, int total) => 'Profile $position of $total';
  @override
  String seeYouTomorrow(String name) => 'See you tomorrow, $name';
  @override
  String notificationsLabel(int count) => 'Notifications, $count new';
  @override
  String blurredPhotoOf(String name) => 'Blurred photo of $name';
  @override
  String nameAndAge(String name, int age) => '$name, $age';
  @override
  String get verifiedId => 'Verified identity';
  @override
  String get seeProfile => 'See the full profile';
  @override
  String hearVoice(Gender gender) =>
      gender == Gender.man ? 'Hear his voice' : 'Hear her voice';
  @override
  String get pass => 'Pass';
  @override
  String get interested => 'I’m interested';
  @override
  String get teaImage => 'Teapot and three glasses of attaya';
  @override
  String get doneTitle => 'That’s all for today';
  @override
  String get doneBody =>
      'Three profiles a day, no more. Take time for tea, the next ones arrive tomorrow morning.';
  @override
  String get reportProfile => 'Report this profile';
  @override
  String get factStatus => 'Status';
  @override
  String get factChildren => 'Children';
  @override
  String get factMarriage => 'Marriage';
  @override
  String get factPolygamy => 'Polygamy';
  @override
  String get factPractice => 'Practice';
  @override
  String factFamily(Gender gender) =>
      gender == Gender.man ? 'His family' : 'Her family';
  @override
  String neverMarried(Gender gender) => 'Never married';
  @override
  String get none => 'None';
  @override
  String get yes => 'Yes';
  @override
  String get no => 'No';
  @override
  String get informed => 'Knows';
  @override
  String get notInformed => 'Not yet told';
  @override
  String seconds(int count) => '$count s';
  @override
  String get halfClothImage => 'A half-woven cloth';
  @override
  String get interestTitle => 'Half the cloth is woven';
  @override
  String interestBody(String name, Gender gender) =>
      '$name has 7 days to answer. If ${gender == Gender.man ? 'he' : 'she'} says no, you won’t have to do anything.';
  @override
  String get cancelInterest => 'Cancel my interest';
  @override
  String get newsTitle => 'What’s new';
  @override
  String saidYes(String name) => '$name said yes';
  @override
  String get youCanTalk => 'You can talk now';
  @override
  String get threeNewProfiles => 'Three new profiles';
  @override
  String get idErasedNews => 'Your document was erased';
  @override
  String hour(int hour) => hour > 12 ? '${hour - 12} pm' : '$hour am';
  @override
  String get yesterday => 'Yesterday';
  @override
  String get twoReminders => 'Two reminders a day, never at night.';
  @override
  String get bothYes => 'You both\nsaid yes';
  @override
  String awaitsSalam(String name) => '$name is waiting for your salam.';
  @override
  String get saySalam => 'Say salam';

  // Se parler
  @override
  String voiceSummary(int seconds) => 'Voice message, $seconds s';
  @override
  String youSaid(String text) => 'You: $text';
  @override
  String get twoPeople =>
      'You are talking to two people. That is the maximum, so you can really get to know them.';
  @override
  String get noConversation =>
      'No conversation yet. The next one starts with a yes on both sides.';
  @override
  String get reportOrStop => 'Report or stop';
  @override
  String daysLeft(int days) => '$days days';
  @override
  String get playVoice => 'Play the voice message';
  @override
  String get pauseVoice => 'Pause';
  @override
  String get transcribing => 'Transcribing';
  @override
  String isRecording(String name) => '$name is recording…';
  @override
  List<(String, String)> get quickReplies => const [
    (
      'Near my mother. And you?',
      'Near my mother, for the first few years. And you?',
    ),
    (
      'What do your parents think?',
      'How do your parents feel about this marriage?',
    ),
    (
      'I’d rather think about it',
      'I would rather think about it, if you don’t mind.',
    ),
  ];
  @override
  String get questionIdeas => 'Question ideas';
  @override
  String get yourMessage => 'Your message';
  @override
  String get write => 'Write';
  @override
  String get speak => 'Speak';
  @override
  String get send => 'Send';
  @override
  String get cancelVoice => 'Cancel the voice message';
  @override
  String get sendVoice => 'Send the voice message';
  @override
  String get questionsTitle => 'What to talk about?';
  @override
  List<(String, List<String>)> get topics => const [
    (
      'Home',
      [
        'Who does what at home, in your view?',
        'Where do you want to live after the wedding?',
        'Will we both work?',
        'How many children would you like?',
      ],
    ),
    (
      'Family',
      [
        'How do your parents feel about this marriage?',
        'Will we live with the in-laws?',
        'What place do your siblings have?',
        'Who should be at the first meeting?',
      ],
    ),
    (
      'Faith',
      [
        'How do you live your faith day to day?',
        'Do you follow a brotherhood?',
        'What do you think of polygamy?',
        'How should we raise our children in the faith?',
      ],
    ),
    (
      'Money',
      [
        'How should we manage the household money?',
        'Do you have any debts to share?',
        'How do you see the dowry?',
        'Do you help your family every month?',
      ],
    ),
  ];
  @override
  String get tapQuestion => 'Tap a question to send it.';
  @override
  String photoOf(String name) => '$name’s photo';
  @override
  String get notNow => 'Not now';
  @override
  String get keepTalking => 'Keep talking';
  @override
  String get blurAgain => 'Blur again';
  @override
  String get offline =>
      'No network. Carry on, everything will go out when it returns.';
  @override
  String get willLeave => 'Will go out when the network returns';
  @override
  String voiceKept(int kilobytes) =>
      'Voice message kept on your phone, $kilobytes KB';
  @override
  String get backToMessages => 'Back to messages';

  // Avancer vers le mariage
  @override
  String journeyTitle(String name) => 'Your cloth, with $name';
  @override
  String journeyImage(int done) => 'Woven cloth, $done steps out of four';
  @override
  String get stageEngaged => 'Engagement';
  @override
  String get stageEngagedNote => 'A date, with your families';
  @override
  String get stageExchange => 'Talking';
  @override
  String stageExchangeNote(int days) =>
      '$days more days to get to know each other';
  @override
  String get stageExchangeDone => 'You got to know each other';
  @override
  String get stageInterest => 'Interest';
  @override
  String get stageInterestNote => 'A yes on both sides';
  @override
  String get done => 'Done';
  @override
  String get current => 'Now';
  @override
  String get upNext => 'Next';
  @override
  String get setDate => 'Announce the engagement';
  @override
  String get stopKindly => 'Stop, with respect';
  @override
  String get checkpointTitle => 'Thirty days already. What now?';
  @override
  String checkpointBody(String name) =>
      '$name gets the same question. Each of you answers freely.';
  @override
  String get fifteenMore => '15 more days';
  @override
  String get onlyOnce => 'Only once';
  @override
  String get weStop => 'We stop here';
  @override
  String get weTellThem => 'We help you say it';
  @override
  String congratulations(String a, String b) => 'Congratulations $a and $b';
  @override
  String get engagedBody =>
      'May Allah bless your union. Your cloth is complete, you no longer need us.';
  @override
  String get keepCloth => 'Keep our cloth as a memory';
  @override
  String get closeBoth => 'Close both our profiles';
  @override
  String get farewellTitle => 'Say goodbye, with respect';
  @override
  String get farewellBody =>
      'Choose the words. Nobody disappears without an answer.';
  @override
  List<String> farewells(Gender me) => [
    'Thank you for our conversations. I think we are looking for different things. I wish you the best.',
    'After talking with my family, I would rather stop here. Thank you for your respect.',
    me == Gender.woman
        ? 'I am not ready to continue. May Allah grant you a good wife.'
        : 'I am not ready to continue. May Allah grant you a good husband.',
  ];
  @override
  String get sendAndStop => 'Send and stop';
  @override
  String get keepGoing => 'Keep talking';

  // Moi et ma sécurité
  @override
  String get myIntro => 'My introduction';
  @override
  String get noIntro => 'Not recorded yet. Your voice reassures.';
  @override
  String voiceOf(int seconds) => '$seconds-second voice message';
  @override
  String get mySafety => 'My safety';
  @override
  String get safetyNote => 'Photo, alerts, presence';
  @override
  String get language => 'Language';
  @override
  String get talkToUs => 'Talk to our team';
  @override
  String get talkToUsNote => 'By text or voice message';
  @override
  String get blurPhoto => 'Blurred photo';
  @override
  String get blurPhotoNote => 'You choose who to show it to';
  @override
  String get discreet => 'Discreet alerts';
  @override
  String get discreetNote => 'No names on the lock screen';
  @override
  String get hidePresence => 'Hide when I’m here';
  @override
  String get hidePresenceNote => 'Nobody sees you are online';
  @override
  String get pause => 'Take a break';
  @override
  String get pauseNote => 'Your profile is no longer shown';
  @override
  String get deleteAccount => 'Delete my account and my data';
  @override
  String get reportTitle => 'Is something wrong?';
  @override
  String reportPrivate(Gender gender) =>
      'Nobody is told, not even ${gender == Gender.man ? 'him' : 'her'}.';
  @override
  String reportMoney(Gender gender) =>
      '${gender == Gender.man ? 'He' : 'She'} is asking for money';
  @override
  String reportWords(Gender gender) =>
      '${gender == Gender.man ? 'His' : 'Her'} words are inappropriate';
  @override
  String get reportFake => 'The profile is fake';
  @override
  String get reportPressure => 'I am being pressured';
  @override
  String reportPressureNote(Gender gender) =>
      'By ${gender == Gender.man ? 'him' : 'her'}, or someone in my family';
  @override
  String get explainByVoice => 'Explain it with my voice';
  @override
  String get stopWithoutReport => 'Stop talking, without reporting';
  @override
  String get reportedTitle => 'You did the right thing';
  @override
  String get reportedBody =>
      'The conversation is on hold. Someone from our team reads your message and answers you here.';
  @override
  String get reportedDanger =>
      'If you are in danger, first call your country’s emergency number or someone you trust.';
  @override
  String get stopTalking => 'Stop talking';
  @override
  String get photoVisible => 'Visible';
  @override
  String get photoBlurred => 'Blurred';
  @override
  String get blurredByChoice => 'Blurred, by choice';
  @override
  String askPhotoTitle(String name) => '$name keeps the photo blurred';
  @override
  String get askPhotoBody =>
      'That is a personal choice. You can ask to see it, without insisting.';
  @override
  String get askPhoto => 'Ask to see it';
  @override
  String get photoAskedTitle => 'Request sent';
  @override
  String photoAskedBody(String name) => '$name is free to answer. No means no.';
  @override
  String photoShownTitle(String name) => '$name shows you the photo';
  @override
  String get photoShownBody => 'It stays blurred for other members.';
  @override
  String showMineTitle(String name) => 'Show your photo to $name?';
  @override
  String get showMineBody => 'It stays blurred for other members.';
  @override
  String mineShownTitle(String name) => '$name can see your photo';
  @override
  String get showMine => 'Show my photo';

  @override
  String get chooseCountry => 'Choose your country';
  @override
  String get searchCountry => 'Country or code';
  @override
  String get oftenChosen => 'Often chosen';
  @override
  String get allCountriesLabel => 'All countries';
  @override
  String get noCountryFound =>
      'No country found. Try the code, for example 221.';
  @override
  String countryButton(String name, String dialCode) =>
      'Country: $name, +$dialCode. Change';
  @override
  String phoneIssue(PhoneIssue issue, String country) => switch (issue) {
    PhoneIssue.empty => 'Enter your phone number.',
    PhoneIssue.tooShort => 'Some digits are missing.',
    PhoneIssue.notMobile => 'This is not a mobile number ($country).',
  };
  @override
  String codeSentTo(String phone) => 'Sent to $phone';
  @override
  String get codeIncomplete => 'The code has 6 digits.';
  @override
  String resendIn(int seconds) => 'Send the code again in $seconds s';
  @override
  String failure(Failure failure) => switch (failure) {
    Failure.offline => 'No network. Try again in a moment.',
    Failure.invalidPhone => 'This mobile number does not exist.',
    Failure.countryNotSupported => 'We do not send texts to this country yet.',
    Failure.invalidCode => 'This code is wrong, or it has expired.',
    Failure.tooManyRequests => 'Too many attempts. Wait a few minutes.',
    Failure.smsUnavailable => 'The text was not sent. Try again.',
    Failure.signedOut => 'Sign in again with your number.',
    Failure.profileRequired => 'Finish signing up first.',
    Failure.identityRequired => 'Your identity must be verified first.',
    Failure.tooManyExchanges =>
      'You are already talking to two people. That is the maximum.',
    Failure.alreadyExtended => 'The time was already extended once.',
    Failure.exchangeClosed => 'This conversation is over.',
    Failure.invalidMedia =>
      'This file could not be sent. Try another photo or record again.',
    Failure.microphoneDenied =>
      'Warugal cannot use the microphone. Allow it in your phone settings.',
    Failure.notFound => 'This is no longer available.',
    Failure.alreadyVerified => 'Your identity is already verified.',
    Failure.suspended => 'Your account is suspended.',
    Failure.phoneTaken => 'This number already belongs to another account.',
    Failure.unknown => 'Something went wrong. Try again.',
  };
  @override
  String get unreachable => 'No network';
  @override
  String get unreachableBody =>
      'Your profiles and messages will appear when it returns.';
  @override
  String get retry => 'Try again';
  @override
  String get seeAgain => 'See the passed profile again';
  @override
  String get swipeHint => 'Slide the card: right if interested, left to pass.';
  @override
  String get confirmDelete => 'Tap again: everything will be erased';
  @override
  String closedBy(String name) => '$name ended the conversation.';
  @override
  String asksPhoto(String name) => '$name would like to see your photo';
  @override
  String waitingAgreement(String name) =>
      'You said yes. $name has yet to agree.';
  @override
  String partnerAgreed(String name) => '$name agrees to the next step.';
  @override
  String get firstNameNeeded => 'Enter your first name.';
  @override
  String get newMessage => 'New message';
  @override
  String get noNews => 'Nothing new for now.';
}
