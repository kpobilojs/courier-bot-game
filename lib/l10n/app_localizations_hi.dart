// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'Courier Bot';

  @override
  String get appTagline => 'रोबोट को प्रोग्राम करें। पार्सल पहुँचाएँ।';

  @override
  String get offlineFooter =>
      'प्रगति इसी डिवाइस पर सहेजी जाती है। खेल बिना इंटरनेट के चलता है।';

  @override
  String get language => 'भाषा';

  @override
  String progressCount(int done, int total) {
    return '⁦$done / $total⁩';
  }

  @override
  String get tagSolved => 'हल हुआ';

  @override
  String get tagNotSolved => 'हल नहीं हुआ';

  @override
  String tagSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count खाने',
      one: '$count खाना',
    );
    return '$_temp0';
  }

  @override
  String tagProcedure(int count) {
    return 'P1 ×$count';
  }

  @override
  String get opensTomorrow => 'कल खुलेगा';

  @override
  String opensInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days दिन में खुलेगा',
      one: '$days दिन में खुलेगा',
    );
    return '$_temp0';
  }

  @override
  String levelCardSolved(int number, String title) {
    return 'स्तर $number, $title. हल हुआ.';
  }

  @override
  String levelCardNotSolved(int number, String title) {
    return 'स्तर $number, $title. हल नहीं हुआ.';
  }

  @override
  String levelCardLocked(int number, String title, String opens) {
    return 'स्तर $number, $title. बंद है. $opens.';
  }

  @override
  String get consentTitle => 'अस्पष्ट स्तर ढूँढने में मदद करेंगे?';

  @override
  String get consentBody =>
      'खेल कुछ गुमनाम आँकड़े भेजना चाहता है: कौन-से स्तर शुरू हुए, पूरे हुए या असफल रहे, और कितने स्तर खुले हैं। इनसे अस्पष्ट स्तरों का पता लगाने में मदद मिलती है। इनमें ऐसा कुछ नहीं होता जिससे पता चले कि आप कौन हैं, और आपकी अनुमति के बिना कुछ भी नहीं भेजा जाता।';

  @override
  String get consentAllow => 'अनुमति दें';

  @override
  String get consentDecline => 'नहीं, धन्यवाद';

  @override
  String get about => 'गेम के बारे में';

  @override
  String aboutVersion(String version) {
    return 'संस्करण $version';
  }

  @override
  String get aboutPrivacy => 'गोपनीयता';

  @override
  String get aboutPrivacyCounts =>
      'खेल कुछ गुमनाम आँकड़े भेजता है, ताकि अस्पष्ट स्तरों का पता लगाया जा सके।';

  @override
  String get aboutCountsOn => 'गुमनाम आँकड़े: चालू';

  @override
  String get aboutCountsOff => 'गुमनाम आँकड़े: बंद';

  @override
  String get aboutCountsOffDetail =>
      'खेल कुछ नहीं भेजता। इसे चालू करने पर खेल कुछ गुमनाम आँकड़े भेजता है, जिनसे अस्पष्ट स्तरों का पता लगाने में मदद मिलती है।';

  @override
  String get aboutContact => 'सवाल, समस्याएँ या सुझाव';

  @override
  String get aboutLicences => 'लाइसेंस';

  @override
  String aboutPublisher(String publisher) {
    return 'प्रकाशक: ⁨$publisher⁩';
  }

  @override
  String get aboutOpensNewTab => 'नए टैब में खुलता है।';

  @override
  String get aboutOpensMail => 'आपका ईमेल ऐप खुलता है।';

  @override
  String get backToList => 'स्तरों की सूची पर वापस';

  @override
  String levelOfCount(int number, int count) {
    return 'स्तर $number, कुल $count में से';
  }

  @override
  String get sectionMainShort => 'मुख्य';

  @override
  String get sectionMain => 'मुख्य';

  @override
  String get sectionProcedure1 => 'प्रक्रिया 1';

  @override
  String slotOfSection(int index, String section) {
    return '$section का खाना $index';
  }

  @override
  String slotWithCommand(int index, String command) {
    return 'खाना $index, $command';
  }

  @override
  String slotStoppedHere(String command) {
    return '$command — यहीं रुक गया';
  }

  @override
  String slotEmpty(int index) {
    return 'खाना $index, खाली';
  }

  @override
  String slotEmptyTooltip(int index) {
    return 'खाली खाना $index';
  }

  @override
  String slotRunningNow(String slot) {
    return '$slot, अभी चल रहा है';
  }

  @override
  String slotFailedHere(String slot) {
    return '$slot, यहाँ विफल';
  }

  @override
  String get replaceWith => 'इससे बदलें';

  @override
  String get insertBefore => 'पहले जोड़ें';

  @override
  String get insertAfter => 'बाद में जोड़ें';

  @override
  String get deleteThisCommand => 'यह कमांड हटाएँ';

  @override
  String sectionFull(String section) {
    return '$section भर गया है — किसी खाने को बदलें या एक खाली करें।';
  }

  @override
  String get callP1Explainer => 'P1 चलाएँ हर बार पूरी P1 पंक्ति चलाता है।';

  @override
  String programSlotsUsed(String section, int used, int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      used,
      locale: localeName,
      other: '$limit में से $used खाने भरे',
      one: '$limit में से $used खाना भरा',
    );
    return '$section: $_temp0';
  }

  @override
  String addCommand(String command) {
    return '$command जोड़ें';
  }

  @override
  String clearSection(String section) {
    return '$section खाली करें';
  }

  @override
  String objective(String instruction) {
    return 'लक्ष्य: $instruction';
  }

  @override
  String get hintHidden => 'संकेत छिपा है। पढ़ने के लिए खोलें।';

  @override
  String get hint => 'संकेत';

  @override
  String get stuckSemantics => 'अटक गए? नीचे एक संकेत है।';

  @override
  String get stuckText => 'अटक गए? इस स्तर के लिए एक संकेत है।';

  @override
  String get deliveryComplete => 'पहुँचा दिया';

  @override
  String deliveryCompleteSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'पहुँचा दिया। $count कमांड — यही सबसे छोटा प्रोग्राम है।',
      one: 'पहुँचा दिया। $count कमांड — यही सबसे छोटा प्रोग्राम है।',
    );
    return '$_temp0';
  }

  @override
  String completionShortest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count कमांड — इससे छोटा हो ही नहीं सकता।',
      one: '$count कमांड — इससे छोटा हो ही नहीं सकता।',
    );
    return '$_temp0';
  }

  @override
  String get savingProgress => 'सहेजा जा रहा है…';

  @override
  String get saveFailed => 'इस डिवाइस पर प्रगति सहेजी नहीं जा सकी।';

  @override
  String get reviewInvite =>
      'Courier Bot पसंद आ रहा है? आपकी रेटिंग से दूसरे खिलाड़ी इस खेल को ढूँढ पाते हैं।';

  @override
  String get reviewInviteRate => 'रेटिंग दें';

  @override
  String get reviewInviteRateHint => 'स्टोर का पेज नए टैब में खुलता है।';

  @override
  String get reviewInviteDismiss => 'नहीं, धन्यवाद';

  @override
  String get run => 'चलाएँ';

  @override
  String get runAgain => 'फिर चलाएँ';

  @override
  String get resume => 'जारी रखें';

  @override
  String get stop => 'रोकें';

  @override
  String get next => 'अगला';

  @override
  String get done => 'पूर्ण';

  @override
  String get stepBack => 'एक कमांड पीछे';

  @override
  String get stepForward => 'एक कमांड आगे';

  @override
  String playbackSpeed(String speed) {
    return 'गति: $speed';
  }

  @override
  String playbackSpeedTap(String speed) {
    return 'गति $speed, बदलने के लिए टैप करें';
  }

  @override
  String get speedSlow => 'धीमी';

  @override
  String get speedNormal => 'सामान्य';

  @override
  String get speedFast => 'तेज़';

  @override
  String get commandForward => 'आगे';

  @override
  String get commandLeft => 'बाएँ';

  @override
  String get commandRight => 'दाएँ';

  @override
  String get commandAction => 'उठाएँ / रखें';

  @override
  String get commandProcedure1 => 'P1 चलाएँ';

  @override
  String get statusDemo =>
      'एक डिलीवरी देखें। नियंत्रण लेने के लिए स्क्रीन छुएँ।';

  @override
  String get statusRunning => 'चल रहा है…';

  @override
  String get statusPausedStopped =>
      'रुका हुआ। कदम-दर-कदम चलाएँ, बदलें, या फिर से चलाएँ।';

  @override
  String get statusNeedsProcedure =>
      'प्रक्रिया 1 में कम से कम एक कमांड जोड़ें।';

  @override
  String statusPausedOnStep(int step, int total) {
    return 'चरण $step पर रुका, कुल $total में से।';
  }

  @override
  String get statusEmpty => 'प्रोग्राम शुरू करने के लिए नीचे कोई कमांड चुनें।';

  @override
  String get statusReady => 'प्रोग्राम चलाने के लिए “चलाएँ” दबाएँ।';

  @override
  String get outcomeCompleted => 'पार्सल पहुँच गया!';

  @override
  String get outcomeBlocked => 'रास्ता बंद: आगे दीवार या बोर्ड का किनारा है।';

  @override
  String get outcomeInvalidAction => 'इस खाने पर न कुछ उठाने को है, न रखने को।';

  @override
  String get outcomeObjectiveNotMet =>
      'पार्सल पहुँचने से पहले ही प्रोग्राम खत्म हो गया।';

  @override
  String get outcomeCarriedInLoop =>
      'रोबोट गोल-गोल घूमता रहा और कभी उतरा ही नहीं।';

  @override
  String get levelTitleStarter014 => 'जो कुछ है, सब लगाइए';

  @override
  String get levelLineStarter014 =>
      'वही चार-कदम वाला हिस्सा तीन चरण पूरे करता है — उसे सही दिशा देने के लिए दो कॉल के बीच मुड़ें।';

  @override
  String get levelTitleStarter015 => 'फिसलन भरा फ़र्श';

  @override
  String get levelLineStarter015 =>
      'हल्के रंग की टाइलें बर्फ़ हैं। उन पर चढ़ते ही रोबोट तब तक फिसलता है जब तक बर्फ़ खत्म न हो।';

  @override
  String get levelTitleStarter016 => 'समय पर रुकें';

  @override
  String get levelLineStarter016 =>
      'फिसलन वहीं रुकती है जहाँ बर्फ़ खत्म हो या दीवार आ जाए। पहले सोचें कि आप कहाँ रुकेंगे।';

  @override
  String get levelTitleStarter017 => 'दो दिशाएँ';

  @override
  String get levelLineStarter017 =>
      'बर्फ़ वही दिशा बनाए रखती है जो आप लेकर आए। एक हिस्सा नीचे की ओर, दूसरा आर-पार।';

  @override
  String get levelTitleStarter018 => 'अपनी लेन चुनें';

  @override
  String get levelLineStarter018 =>
      'बर्फ़ की दो लेन, साथ-साथ। इनमें से सिर्फ़ एक रोबोट को सही जगह पहुँचाती है।';

  @override
  String get levelTitleStarter019 => 'रिंक का चक्कर';

  @override
  String get levelLineStarter019 =>
      'एक फिसलन और एक मोड़ — पूरा चक्कर इतना ही है। बर्फ़ हर चरण की लंबाई अलग कर देती है।';

  @override
  String get levelTitleStarter020 => 'टेढ़ी-मेढ़ी बर्फ़';

  @override
  String get levelLineStarter020 =>
      'वह कदम खोजें जो एक पट्टी पार कराए और अगली के सामने ला खड़ा करे, फिर उसे दोहराएँ।';

  @override
  String get levelTitleStarter021 => 'लंबा रिंक';

  @override
  String get levelLineStarter021 =>
      'तीन चक्कर में पूरा अहाता घूम जाता है। वहाँ से घर लौटने में एक कमांड और लगती है।';

  @override
  String get levelTitleStarter022 => 'गलत लेन';

  @override
  String get levelLineStarter022 =>
      'इनमें से एक पट्टी आपको वहीं उतारती है जहाँ आप चाहते हैं। दूसरी नहीं।';

  @override
  String get levelTitleStarter023 => 'ब्रेक की दूरी';

  @override
  String get levelLineStarter023 =>
      'फिसलन दीवार पर जाकर रुकती है। तय करें, कौन सी दीवार।';

  @override
  String get levelTitleStarter024 => 'रिंक, फिर वही';

  @override
  String get levelLineStarter024 =>
      'एक कदम जो एक पट्टी पार कराए और अगली के सामने ला खड़ा करे।';

  @override
  String get levelTitleStarter025 => 'कन्वेयर बेल्ट';

  @override
  String get levelLineStarter025 =>
      'बेल्ट रोबोट को अपनी दिशा में ले जाती है। वह उसे घुमाती नहीं: रोबोट उसी रुख़ पर चलता है जिस रुख़ चढ़ा था।';

  @override
  String get levelTitleStarter026 => 'मुड़ने वाली बेल्ट';

  @override
  String get levelLineStarter026 =>
      'बेल्ट मुड़ सकती है, रोबोट नहीं: सिरे पर वह ठीक उसी दिशा में उतरता है जिस दिशा में चढ़ा था।';

  @override
  String get levelTitleStarter027 => 'डिपो';

  @override
  String get levelLineStarter027 =>
      'दो ओर बर्फ़, तीसरी ओर बेल्ट — और एक ही कदम जो तीनों पर बैठता है।';

  @override
  String get levelTitleStarter028 => 'लंबी भुजा';

  @override
  String get levelLineStarter028 =>
      'बेल्ट अहाते की एक भुजा के साथ चलती है। उसे पैदल तय करना आपकी कमांडों से ज़्यादा महँगा है।';

  @override
  String get levelTitleStarter029 => 'दोराहा';

  @override
  String get levelLineStarter029 =>
      'यहाँ से दो बेल्ट निकलती हैं। सही रुख़ से चढ़ें, तो सिरे पर मुड़ना नहीं पड़ेगा।';

  @override
  String get levelTitleStarter030 => 'मुफ़्त सवारी';

  @override
  String get levelLineStarter030 =>
      'अहाते की एक भुजा बेल्ट है। आप जो कदम दोहराएँगे, उसे बाकी भुजाएँ ही तय करनी हैं।';

  @override
  String get levelTitleStarter031 => 'दो चरण';

  @override
  String get levelLineStarter031 =>
      'एक बेल्ट अगली में डालती है। सही जगह चढ़ें, तो दोनों आपके लिए काम करेंगी।';

  @override
  String get levelTitleStarter032 => 'हाथोंहाथ';

  @override
  String get levelLineStarter032 =>
      'फिसलन बेल्ट पर जाकर रुकती है, और आप बग़ल के रुख़ से चढ़ते हैं। उतरते भी उसी रुख़ पर हैं।';

  @override
  String get levelTitleStarter033 => 'पार करना';

  @override
  String get levelLineStarter033 =>
      'दीवार पूरे अहाते की चौड़ाई में फैली है। बेल्ट ही एकमात्र रास्ता है।';

  @override
  String get levelTitleStarter034 => 'अहाते में फेरबदल';

  @override
  String get levelLineStarter034 =>
      'एक ओर बेल्ट, दूसरी ओर बर्फ़ का रिंक — और एक कदम जो दोनों पर बैठता है।';

  @override
  String get levelTitleStarter035 => 'फट';

  @override
  String get levelLineStarter035 =>
      'गुब्बारा दीवार नहीं है। उससे टकराएँ, वह फूट जाएगा; अगला कदम आर-पार निकल जाएगा।';

  @override
  String get levelTitleStarter036 => 'पीछे से';

  @override
  String get levelLineStarter036 =>
      'उसे फोड़ना आधा काम है। प्लेटफ़ॉर्म उस गलियारे में नहीं है।';

  @override
  String get levelTitleStarter037 => 'दो गुब्बारे';

  @override
  String get levelLineStarter037 =>
      'हर गुब्बारा दूरी खर्च कराने से पहले एक कमांड खर्च कराता है।';

  @override
  String get levelTitleStarter038 => 'बर्फ़ से फोड़ें';

  @override
  String get levelLineStarter038 =>
      'बर्फ़ रोबोट को गुब्बारे तक ले जाती है और वापस उछाल देती है। यह एक ही बार होना काफ़ी है।';

  @override
  String get levelTitleStarter039 => 'लोडिंग बे';

  @override
  String get levelLineStarter039 =>
      'दूसरी ओर एक बेल्ट है। और वह आपकी ही दिशा में जा रही है।';

  @override
  String get levelTitleStarter040 => 'फट, फट';

  @override
  String get levelLineStarter040 =>
      'टकराएँ, निकल जाएँ। वही दो कमांड किसी भी गुब्बारे को खोल देती हैं।';

  @override
  String get levelTitleStarter041 => 'घूमकर और आर-पार';

  @override
  String get levelLineStarter041 =>
      'दो गुब्बारे, बीच में एक कोना, और एक कदम जो रास्ते का सिर्फ़ एक हिस्सा तय करता है।';

  @override
  String get levelTitleStarter042 => 'अहाते के आर-पार';

  @override
  String get levelLineStarter042 =>
      'रोबोट और प्लेटफ़ॉर्म के बीच बर्फ़, एक बेल्ट और एक गुब्बारा है।';

  @override
  String get levelTitleStarter043 => 'ब्रेक';

  @override
  String get levelLineStarter043 =>
      'बेल्ट वहीं रुकती है जहाँ गुब्बारा है। यही उसका इकलौता ब्रेक है, और वह एक बार ही काम करता है।';

  @override
  String get levelTitleStarter044 => 'लगातार दो बार';

  @override
  String get levelLineStarter044 =>
      'मुड़ें, फोड़ें, बढ़ें। वही तीन कमांड यहाँ एक खाना तय करती हैं और बर्फ़ पर पाँच।';

  @override
  String get levelTitleStarter045 => 'घूमने वाली प्लेट';

  @override
  String get levelLineStarter045 =>
      'लेन के सिरे की प्लेट रोबोट के पहुँचते ही उसे घुमा देती है। अपनी कोई मोड़-कमांड खर्च न करें।';

  @override
  String get levelTitleStarter046 => 'एक मोड़ आपके ज़िम्मे';

  @override
  String get levelLineStarter046 =>
      'खुद मुड़ने में एक कमांड लगती है। दूसरा कोना प्लेट मुफ़्त में करा देती है।';

  @override
  String get levelTitleStarter047 => 'पहले इधर, फिर उधर';

  @override
  String get levelLineStarter047 =>
      'एक प्लेट दाएँ घुमाती है और अगली बाएँ, इसलिए पूरा टेढ़ा रास्ता आगे ही बढ़ता है।';

  @override
  String get levelTitleStarter048 => 'वही प्लेट, दो बार';

  @override
  String get levelLineStarter048 =>
      'बीच में आने-जाने का इकलौता रास्ता यही प्लेट है, और आप जो भी रुख़ लेकर आएँ, वह घुमा देती है।';

  @override
  String get levelTitleStarter049 => 'फिसलन जो घुमा देती है';

  @override
  String get levelLineStarter049 =>
      'बर्फ़ वही रुख़ बनाए रखती है जो आप लाए। सिर्फ़ वही रिंक घुमाता है जो प्लेट पर खत्म होता है।';

  @override
  String get levelTitleStarter050 => 'छल्ले के चारों ओर';

  @override
  String get levelLineStarter050 =>
      'कोनों की प्लेटें उस हिस्से को घुमाकर लौटाती हैं, इसलिए हर कॉल पर वही शरीर एक अलग भुजा चलता है।';

  @override
  String get levelTitleStarter001 => 'पहली डिलीवरी';

  @override
  String get levelLineStarter001 =>
      'नारंगी पार्सल तक जाएँ। “उठाएँ / रखें” उसे उठाता है और हरे प्लेटफ़ॉर्म पर उतार देता है।';

  @override
  String get levelTitleStarter002 => 'मोड़ पर मुड़ें';

  @override
  String get levelLineStarter002 =>
      'नारंगी पार्सल उठाएँ। मोड़ पर दाएँ मुड़ें, फिर उसे हरे प्लेटफ़ॉर्म पर रख दें।';

  @override
  String get levelTitleStarter003 => 'लंबा रास्ता';

  @override
  String get levelLineStarter003 =>
      'हर मोड़ एक कमांड है। जो रास्ता सबसे छोटा दिखता है, ज़रूरी नहीं कि प्रोग्राम भी सबसे छोटा हो।';

  @override
  String get levelTitleStarter004 => 'गिनकर खर्च करें';

  @override
  String get levelLineStarter004 =>
      'कमांड इतनी ही समाती हैं। उन्हें वहाँ खर्च करें जहाँ वे सबसे दूर ले जाएँ।';

  @override
  String get levelTitleStarter005 => 'घूमकर निकलें';

  @override
  String get levelLineStarter005 =>
      'सीधा रास्ता बंद है। मोड़ों से पार्सल को दीवार के चारों ओर ले जाएँ।';

  @override
  String get levelTitleStarter006 => 'दो दरवाज़े';

  @override
  String get levelLineStarter006 =>
      'दीवार में दो खाली जगहें हैं, पर आपके रास्ते में सिर्फ़ एक है।';

  @override
  String get levelTitleStarter007 => 'दोबारा काम आने वाला रास्ता';

  @override
  String get levelLineStarter007 =>
      'मुख्य में सिर्फ़ 5 खाने हैं। प्रक्रिया 1 में दो “आगे” रखें, फिर P1 को तीन बार चलाएँ।';

  @override
  String get levelTitleStarter008 => 'दो गलियाँ';

  @override
  String get levelLineStarter008 =>
      'मोड़ से पहले और बाद में वही दो-कदम वाली प्रक्रिया दोहराएँ।';

  @override
  String get levelTitleStarter009 => 'ब्लॉक के चारों ओर';

  @override
  String get levelLineStarter009 =>
      'एक ही दोहराई जाने वाली कड़ी पार्सल को ब्लॉक की तीन भुजाओं तक ले जा सकती है।';

  @override
  String get levelTitleStarter010 => 'सीढ़ी';

  @override
  String get levelLineStarter010 =>
      'चार कमांड का ऐसा कदम खोजें जो उसी दिशा में खत्म हो जिसमें शुरू हुआ, फिर उसे तीन बार दोहराएँ।';

  @override
  String get levelTitleStarter011 => 'बराबर गलियारे';

  @override
  String get levelLineStarter011 =>
      'हर खुला गलियारा बराबर लंबाई का है। मोड़ों के आर-पार एक ही प्रक्रिया दोहराएँ।';

  @override
  String get levelTitleStarter012 => 'आड़ी-तिरछी चालें';

  @override
  String get levelLineStarter012 =>
      'हर लंबा गलियारा दो खाने का है। इन घुमावों से गुज़रते रास्ते को छोटा करें।';

  @override
  String get levelTitleStarter013 => 'कोने से कोने तक';

  @override
  String get levelLineStarter013 =>
      'जो कदम एक कोना पार कराता है, वही सारे कोने पार करा देगा।';
}
