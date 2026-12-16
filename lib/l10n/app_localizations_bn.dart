// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bengali Bangla (`bn`).
class AppLocalizationsBn extends AppLocalizations {
  AppLocalizationsBn([String locale = 'bn']) : super(locale);

  @override
  String get appTitle => 'Courier Bot';

  @override
  String get appTagline => 'রোবটকে প্রোগ্রাম করুন। পার্সেল পৌঁছে দিন।';

  @override
  String get offlineFooter =>
      'অগ্রগতি এই ডিভাইসেই সংরক্ষিত হয়। খেলাটি ইন্টারনেট ছাড়াই চলে।';

  @override
  String get language => 'ভাষা';

  @override
  String progressCount(int done, int total) {
    return '⁦$done / $total⁩';
  }

  @override
  String get tagSolved => 'সমাধান হয়েছে';

  @override
  String get tagNotSolved => 'সমাধান হয়নি';

  @override
  String tagSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countটি ঘর',
      one: '$countটি ঘর',
    );
    return '$_temp0';
  }

  @override
  String tagProcedure(int count) {
    return 'P1 ×$count';
  }

  @override
  String get opensTomorrow => 'আগামীকাল খুলবে';

  @override
  String opensInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days দিনে খুলবে',
      one: '$days দিনে খুলবে',
    );
    return '$_temp0';
  }

  @override
  String levelCardSolved(int number, String title) {
    return 'স্তর $number, $title। সমাধান হয়েছে।';
  }

  @override
  String levelCardNotSolved(int number, String title) {
    return 'স্তর $number, $title। সমাধান হয়নি।';
  }

  @override
  String levelCardLocked(int number, String title, String opens) {
    return 'স্তর $number, $title। বন্ধ। $opens।';
  }

  @override
  String get consentTitle => 'অস্পষ্ট স্তরগুলো খুঁজে পেতে সাহায্য করবেন?';

  @override
  String get consentBody =>
      'খেলাটি কিছু বেনামি পরিসংখ্যান পাঠাতে চায়: কোন স্তরগুলো শুরু, শেষ বা ব্যর্থ হয়েছে, আর কয়টি স্তর খোলা আছে। এগুলো অস্পষ্ট স্তরগুলো খুঁজে পেতে সাহায্য করে। এতে এমন কিছু থাকে না যা থেকে বোঝা যায় আপনি কে, আর আপনার অনুমতি ছাড়া কিছুই পাঠানো হয় না।';

  @override
  String get consentAllow => 'অনুমতি দিন';

  @override
  String get consentDecline => 'না, ধন্যবাদ';

  @override
  String get about => 'গেম সম্পর্কে';

  @override
  String aboutVersion(String version) {
    return 'সংস্করণ $version';
  }

  @override
  String get aboutPrivacy => 'গোপনীয়তা';

  @override
  String get aboutPrivacyCounts =>
      'খেলাটি কিছু বেনামি পরিসংখ্যান পাঠায়, যাতে অস্পষ্ট স্তরগুলো খুঁজে পাওয়া যায়।';

  @override
  String get aboutCountsOn => 'বেনামি পরিসংখ্যান: চালু';

  @override
  String get aboutCountsOff => 'বেনামি পরিসংখ্যান: বন্ধ';

  @override
  String get aboutCountsOffDetail =>
      'খেলাটি কিছুই পাঠায় না। চালু করলে খেলাটি কিছু বেনামি পরিসংখ্যান পাঠায়, যা অস্পষ্ট স্তরগুলো খুঁজে পেতে সাহায্য করে।';

  @override
  String get aboutContact => 'প্রশ্ন, সমস্যা বা পরামর্শ';

  @override
  String get aboutLicences => 'লাইসেন্স';

  @override
  String aboutPublisher(String publisher) {
    return 'প্রকাশক: ⁨$publisher⁩';
  }

  @override
  String get aboutOpensNewTab => 'নতুন ট্যাবে খোলে।';

  @override
  String get aboutOpensMail => 'আপনার ইমেল অ্যাপ খোলে।';

  @override
  String get backToList => 'স্তরের তালিকায় ফিরুন';

  @override
  String levelOfCount(int number, int count) {
    return 'স্তর $number, মোট $countটির মধ্যে';
  }

  @override
  String get sectionMainShort => 'প্রধান';

  @override
  String get sectionMain => 'প্রধান';

  @override
  String get sectionProcedure1 => 'প্রক্রিয়া ১';

  @override
  String slotOfSection(int index, String section) {
    return '$section-এর ঘর $index';
  }

  @override
  String slotWithCommand(int index, String command) {
    return 'ঘর $index, $command';
  }

  @override
  String slotStoppedHere(String command) {
    return '$command — এখানেই থেমেছে';
  }

  @override
  String slotEmpty(int index) {
    return 'ঘর $index, খালি';
  }

  @override
  String slotEmptyTooltip(int index) {
    return 'খালি ঘর $index';
  }

  @override
  String slotRunningNow(String slot) {
    return '$slot, এখন চলছে';
  }

  @override
  String slotFailedHere(String slot) {
    return '$slot, এখানে ব্যর্থ';
  }

  @override
  String get replaceWith => 'এটি দিয়ে বদলান';

  @override
  String get insertBefore => 'আগে বসান';

  @override
  String get insertAfter => 'পরে বসান';

  @override
  String get deleteThisCommand => 'এই কমান্ড মুছুন';

  @override
  String sectionFull(String section) {
    return '$section ভরে গেছে — একটি ঘর বদলান বা একটি খালি করুন।';
  }

  @override
  String get callP1Explainer => 'P1 ডাকলে প্রতিবারই পুরো P1 সারিটি চলে।';

  @override
  String programSlotsUsed(String section, int used, int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      limit,
      locale: localeName,
      other: '$limitটি ঘরের মধ্যে $usedটি ভরা',
      one: '$limitটি ঘরের মধ্যে $usedটি ভরা',
    );
    return '$section: $_temp0';
  }

  @override
  String addCommand(String command) {
    return '$command যোগ করুন';
  }

  @override
  String clearSection(String section) {
    return '$section খালি করুন';
  }

  @override
  String objective(String instruction) {
    return 'লক্ষ্য: $instruction';
  }

  @override
  String get hintHidden => 'ইঙ্গিত লুকানো। পড়তে চালু করুন।';

  @override
  String get hint => 'ইঙ্গিত';

  @override
  String get stuckSemantics => 'আটকে গেছেন? নিচে একটি ইঙ্গিত আছে।';

  @override
  String get stuckText => 'আটকে গেছেন? এই স্তরের জন্য একটি ইঙ্গিত আছে।';

  @override
  String get deliveryComplete => 'পৌঁছে দেওয়া হয়েছে';

  @override
  String deliveryCompleteSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'পৌঁছে দেওয়া হয়েছে। $countটি কমান্ড — এটিই সবচেয়ে ছোট প্রোগ্রাম।',
      one: 'পৌঁছে দেওয়া হয়েছে। $countটি কমান্ড — এটিই সবচেয়ে ছোট প্রোগ্রাম।',
    );
    return '$_temp0';
  }

  @override
  String completionShortest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countটি কমান্ড — এর চেয়ে ছোট আর হয় না।',
      one: '$countটি কমান্ড — এর চেয়ে ছোট আর হয় না।',
    );
    return '$_temp0';
  }

  @override
  String get savingProgress => 'সংরক্ষণ করা হচ্ছে…';

  @override
  String get saveFailed => 'এই ডিভাইসে অগ্রগতি সংরক্ষণ করা যায়নি।';

  @override
  String get reviewInvite =>
      'Courier Bot ভালো লাগছে? আপনার রেটিং অন্য খেলোয়াড়দের খেলাটি খুঁজে পেতে সাহায্য করে।';

  @override
  String get reviewInviteRate => 'রেটিং দিন';

  @override
  String get reviewInviteRateHint => 'স্টোরের পেজ নতুন ট্যাবে খোলে।';

  @override
  String get reviewInviteDismiss => 'না, ধন্যবাদ';

  @override
  String get run => 'চালান';

  @override
  String get runAgain => 'আবার চালান';

  @override
  String get resume => 'চালিয়ে যান';

  @override
  String get stop => 'থামান';

  @override
  String get next => 'পরবর্তী';

  @override
  String get done => 'সম্পন্ন';

  @override
  String get stepBack => 'এক কমান্ড পিছনে';

  @override
  String get stepForward => 'এক কমান্ড সামনে';

  @override
  String playbackSpeed(String speed) {
    return 'গতি: $speed';
  }

  @override
  String playbackSpeedTap(String speed) {
    return 'গতি $speed, বদলাতে ট্যাপ করুন';
  }

  @override
  String get speedSlow => 'ধীর';

  @override
  String get speedNormal => 'স্বাভাবিক';

  @override
  String get speedFast => 'দ্রুত';

  @override
  String get commandForward => 'সামনে';

  @override
  String get commandLeft => 'বাঁয়ে';

  @override
  String get commandRight => 'ডানে';

  @override
  String get commandAction => 'তোলা / নামানো';

  @override
  String get commandProcedure1 => 'P1 ডাকুন';

  @override
  String get statusDemo =>
      'একবার পৌঁছে দেওয়া দেখুন। নিজে করতে পর্দায় ছোঁয়া দিন।';

  @override
  String get statusRunning => 'চলছে…';

  @override
  String get statusPausedStopped =>
      'থামানো। ধাপে ধাপে চালান, বদলান, বা আবার চালান।';

  @override
  String get statusNeedsProcedure =>
      'প্রক্রিয়া ১-এ অন্তত একটি কমান্ড যোগ করুন।';

  @override
  String statusPausedOnStep(int step, int total) {
    return 'ধাপ $step-এ থেমেছে, মোট $totalটির মধ্যে।';
  }

  @override
  String get statusEmpty => 'প্রোগ্রাম শুরু করতে নিচের কোনো কমান্ডে চাপ দিন।';

  @override
  String get statusReady => 'প্রোগ্রাম চালাতে “চালান” চাপুন।';

  @override
  String get outcomeCompleted => 'পার্সেল পৌঁছে গেছে!';

  @override
  String get outcomeBlocked => 'পথ বন্ধ: সামনে দেয়াল বা বোর্ডের কিনারা।';

  @override
  String get outcomeInvalidAction =>
      'এই ঘরে তোলার কিছু নেই, নামানোরও জায়গা নেই।';

  @override
  String get outcomeObjectiveNotMet =>
      'পার্সেল পৌঁছানোর আগেই প্রোগ্রাম শেষ হয়ে গেছে।';

  @override
  String get outcomeCarriedInLoop =>
      'রোবটটি ঘুরপাক খেয়েই গেল, কখনও নামানো হলো না।';

  @override
  String get levelTitleStarter014 => 'যা আছে সবটুকু';

  @override
  String get levelLineStarter014 =>
      'একই চার-ধাপের অংশ তিনটি পর্ব সারে — লক্ষ্য ঠিক করতে দুই ডাকের মাঝে ঘুরে নিন।';

  @override
  String get levelTitleStarter015 => 'পিচ্ছিল মেঝে';

  @override
  String get levelLineStarter015 =>
      'হালকা রঙের টালিগুলো বরফ। ওতে উঠলে রোবট বরফ শেষ না হওয়া পর্যন্ত পিছলে চলতে থাকে।';

  @override
  String get levelTitleStarter016 => 'সময়মতো থামুন';

  @override
  String get levelLineStarter016 =>
      'পিছলানো তখনই থামে যখন বরফ শেষ হয়, বা দেয়াল আসে। আগে ভাবুন কোথায় গিয়ে থামবেন।';

  @override
  String get levelTitleStarter017 => 'দুই দিক';

  @override
  String get levelLineStarter017 =>
      'বরফ আপনি যে দিক নিয়ে উঠেছেন সেটিই ধরে রাখে। একটি পাত নিচের দিকে, অন্যটি আড়াআড়ি।';

  @override
  String get levelTitleStarter018 => 'লেন বেছে নিন';

  @override
  String get levelLineStarter018 =>
      'পাশাপাশি দুটি বরফের লেন। এর মধ্যে একটিই রোবটকে দরকারি জায়গায় পৌঁছে দেয়।';

  @override
  String get levelTitleStarter019 => 'রিঙ্ক ঘুরে';

  @override
  String get levelLineStarter019 =>
      'একটি পিছলানো আর একটি ঘোরা মিলেই পুরো চক্কর। বরফ প্রতিটি পর্বের দৈর্ঘ্য আলাদা করে দেয়।';

  @override
  String get levelTitleStarter020 => 'আঁকাবাঁকা বরফ';

  @override
  String get levelLineStarter020 =>
      'যে ধাপ এক পাত পেরিয়ে পরেরটির সামনে দাঁড় করায়, সেটি খুঁজে বের করে আবার ব্যবহার করুন।';

  @override
  String get levelTitleStarter021 => 'লম্বা রিঙ্ক';

  @override
  String get levelLineStarter021 =>
      'তিন চক্করে পুরো উঠোন ঘোরা হয়ে যায়। সেখান থেকে ঘরে ফিরতে আরও একটি কমান্ড লাগে।';

  @override
  String get levelTitleStarter022 => 'ভুল লেন';

  @override
  String get levelLineStarter022 =>
      'এই পাতগুলোর একটি আপনাকে ঠিক জায়গায় নামায়। অন্যটি নামায় না।';

  @override
  String get levelTitleStarter023 => 'থামার দূরত্ব';

  @override
  String get levelLineStarter023 =>
      'পিছলানো দেয়ালে গিয়েই থামে। ঠিক করুন কোন দেয়ালে।';

  @override
  String get levelTitleStarter024 => 'রিঙ্ক, আবার রিঙ্ক';

  @override
  String get levelLineStarter024 =>
      'একটি ধাপ, যা এক পাত পেরিয়ে পরেরটির সামনে দাঁড় করায়।';

  @override
  String get levelTitleStarter025 => 'কনভেয়ার বেল্ট';

  @override
  String get levelLineStarter025 =>
      'বেল্ট রোবটকে নিজের মতো করে টেনে নেয়। ঘোরায় না: যেদিকে মুখ করে উঠেছে, সেদিকে মুখ করেই চলে।';

  @override
  String get levelTitleStarter026 => 'বাঁকা বেল্ট';

  @override
  String get levelLineStarter026 =>
      'বেল্ট বাঁক নিতে পারে, রোবট পারে না: শেষ মাথায় সে ঠিক সেই দিকেই মুখ করে নামে যেদিকে উঠেছিল।';

  @override
  String get levelTitleStarter027 => 'ডিপো';

  @override
  String get levelLineStarter027 =>
      'দুই দিকে বরফ, তৃতীয় দিকে বেল্ট — আর একটিই ধাপ যা তিনটিতেই খাটে।';

  @override
  String get levelTitleStarter028 => 'লম্বা দিক';

  @override
  String get levelLineStarter028 =>
      'বেল্টটি উঠোনের এক দিক ধরে চলে। হেঁটে সেটুকু পার হতে আপনার চেয়ে বেশি কমান্ড লাগে।';

  @override
  String get levelTitleStarter029 => 'সংযোগস্থল';

  @override
  String get levelLineStarter029 =>
      'এখান থেকে দুটি বেল্ট বেরোয়। ঠিক মুখ করে উঠলে শেষ মাথায় আর ঘুরতে হবে না।';

  @override
  String get levelTitleStarter030 => 'বিনা খরচে যাত্রা';

  @override
  String get levelLineStarter030 =>
      'উঠোনের এক দিক বেল্ট। আপনি যে ধাপটি বারবার চালাবেন, তাকে কেবল বাকি দিকগুলো সারতে হবে।';

  @override
  String get levelTitleStarter031 => 'দুই ধাপে';

  @override
  String get levelLineStarter031 =>
      'এক বেল্ট পরেরটিতে ফেলে দেয়। ঠিক জায়গায় উঠলে দুটোই আপনার হয়ে খাটবে।';

  @override
  String get levelTitleStarter032 => 'হাতবদল';

  @override
  String get levelLineStarter032 =>
      'পিছলানো শেষ হয় বেল্টের উপর, আর আপনি পাশ ফিরে ওঠেন। নামেনও সেই পাশ ফিরেই।';

  @override
  String get levelTitleStarter033 => 'পারাপার';

  @override
  String get levelLineStarter033 =>
      'দেয়ালটি উঠোনের পুরো চওড়া জুড়ে। বেল্টই একমাত্র পথ।';

  @override
  String get levelTitleStarter034 => 'উঠোনে অদলবদল';

  @override
  String get levelLineStarter034 =>
      'এক দিকে বেল্ট, অন্য দিকে বরফের রিঙ্ক — আর একটি ধাপ যা দুটোতেই খাটে।';

  @override
  String get levelTitleStarter035 => 'ফট';

  @override
  String get levelLineStarter035 =>
      'বেলুন দেয়াল নয়। ধাক্কা দিলে ফেটে যায়; পরের ধাপেই ওর ভেতর দিয়ে যাওয়া যায়।';

  @override
  String get levelTitleStarter036 => 'পেছন দিক দিয়ে';

  @override
  String get levelLineStarter036 =>
      'ফাটানোটা অর্ধেক কাজ। প্ল্যাটফর্মটি ওই করিডোরে নেই।';

  @override
  String get levelTitleStarter037 => 'দুটি বেলুন';

  @override
  String get levelLineStarter037 =>
      'দূরত্বের খরচ শুরু হওয়ার আগেই প্রতিটি বেলুন একটি করে কমান্ড খরচ করায়।';

  @override
  String get levelTitleStarter038 => 'বরফ থেকে ফাটানো';

  @override
  String get levelLineStarter038 =>
      'বরফ রোবটকে বেলুন পর্যন্ত নিয়ে গিয়ে ছুড়ে ফেরত পাঠায়। একবার ঘটলেই যথেষ্ট।';

  @override
  String get levelTitleStarter039 => 'লোডিং বে';

  @override
  String get levelLineStarter039 =>
      'অন্য পাশে একটি বেল্ট আছে। আর সেটি আপনার দিকেই চলছে।';

  @override
  String get levelTitleStarter040 => 'ফট, ফট';

  @override
  String get levelLineStarter040 =>
      'ধাক্কা, তারপর পার। একই দুটি কমান্ড যেকোনো বেলুন খুলে দেয়।';

  @override
  String get levelTitleStarter041 => 'ঘুরে এবং ভেদ করে';

  @override
  String get levelLineStarter041 =>
      'দুটি বেলুন, মাঝে একটি কোণ, আর এমন একটি ধাপ যা পথের কেবল অংশটুকু সারে।';

  @override
  String get levelTitleStarter042 => 'উঠোন পেরিয়ে';

  @override
  String get levelLineStarter042 =>
      'রোবট আর প্ল্যাটফর্মের মাঝে বরফ, একটি বেল্ট আর একটি বেলুন।';

  @override
  String get levelTitleStarter043 => 'ব্রেক';

  @override
  String get levelLineStarter043 =>
      'বেলুন যেখানে, বেল্ট সেখানেই থামে। ওটাই ওর একমাত্র ব্রেক, আর তা একবারই কাজ করে।';

  @override
  String get levelTitleStarter044 => 'পরপর দুবার';

  @override
  String get levelLineStarter044 =>
      'ঘুরুন, ফাটান, এগোন। একই তিন কমান্ড এখানে এক ঘর সারে, আর বরফে পাঁচ।';

  @override
  String get levelTitleStarter045 => 'ঘূর্ণায়মান পাত';

  @override
  String get levelLineStarter045 =>
      'লেনের শেষ মাথার পাতটি পৌঁছানোমাত্র রোবটকে ঘুরিয়ে দেয়। নিজের কোনো ঘোরা খরচ করবেন না।';

  @override
  String get levelTitleStarter046 => 'একটি ঘোরা আপনার';

  @override
  String get levelLineStarter046 =>
      'নিজে ঘুরতে একটি কমান্ড লাগে। দ্বিতীয় কোণটি পাত বিনা খরচেই সেরে দেয়।';

  @override
  String get levelTitleStarter047 => 'একবার এদিক, একবার ওদিক';

  @override
  String get levelLineStarter047 =>
      'একটি পাত ডানে ঘোরায়, পরেরটি বাঁয়ে, তাই পুরো আঁকাবাঁকা পথটাই সামনে এগোয়।';

  @override
  String get levelTitleStarter048 => 'একই পাত দুবার';

  @override
  String get levelLineStarter048 =>
      'মাঝখানে ঢোকা-বেরোনোর একমাত্র পথ এই পাতটিই, আর যে মুখ নিয়েই যান, সে ঘুরিয়ে দেয়।';

  @override
  String get levelTitleStarter049 => 'পিছলানো ঘুরিয়ে দেয়';

  @override
  String get levelLineStarter049 =>
      'বরফ আপনার নিয়ে আসা মুখই ধরে রাখে। কেবল যে রিঙ্ক পাতের উপর শেষ হয়, সেটিই ঘোরায়।';

  @override
  String get levelTitleStarter050 => 'বলয় ঘুরে';

  @override
  String get levelLineStarter050 =>
      'কোণের পাতগুলো অংশটিকে ঘুরিয়ে ফেরত দেয়, তাই একই শরীর প্রতিবার ডাকে আলাদা দিক ধরে হাঁটে।';

  @override
  String get levelTitleStarter001 => 'প্রথম ডেলিভারি';

  @override
  String get levelLineStarter001 =>
      'কমলা পার্সেলের কাছে যান। “তোলা / নামানো” সেটি তুলে নেয় এবং সবুজ প্ল্যাটফর্মে নামিয়ে দেয়।';

  @override
  String get levelTitleStarter002 => 'বাঁকের মুখে';

  @override
  String get levelLineStarter002 =>
      'কমলা পার্সেলটি তুলুন। বাঁকে ডানে ঘুরুন, তারপর সবুজ প্ল্যাটফর্মে নামিয়ে দিন।';

  @override
  String get levelTitleStarter003 => 'লম্বা পথ';

  @override
  String get levelLineStarter003 =>
      'প্রতিটি ঘোরা একটি কমান্ড। যে পথ সবচেয়ে ছোট দেখায়, সেটিই সবচেয়ে ছোট প্রোগ্রাম নাও হতে পারে।';

  @override
  String get levelTitleStarter004 => 'গুনে খরচ করুন';

  @override
  String get levelLineStarter004 =>
      'কমান্ড এতগুলোই ধরে। সেগুলো সেখানে খরচ করুন যেখানে সবচেয়ে দূর নিয়ে যায়।';

  @override
  String get levelTitleStarter005 => 'ঘুরে যান';

  @override
  String get levelLineStarter005 =>
      'সোজা পথ বন্ধ। ঘোরা দিয়ে পার্সেলটিকে দেয়ালের চারপাশ দিয়ে নিয়ে যান।';

  @override
  String get levelTitleStarter006 => 'দুটি দরজা';

  @override
  String get levelLineStarter006 =>
      'দেয়ালে দুটি ফাঁক, কিন্তু আপনার পথে আছে মাত্র একটি।';

  @override
  String get levelTitleStarter007 => 'পুনরায় ব্যবহারযোগ্য পথ';

  @override
  String get levelLineStarter007 =>
      'প্রধানে মাত্র ৫টি ঘর। প্রক্রিয়া ১-এ দুটি “সামনে” রাখুন, তারপর P1 তিনবার ডাকুন।';

  @override
  String get levelTitleStarter008 => 'দুটি রাস্তা';

  @override
  String get levelLineStarter008 =>
      'বাঁকের আগে ও পরে একই দুই-ধাপের প্রক্রিয়াটি আবার ব্যবহার করুন।';

  @override
  String get levelTitleStarter009 => 'ব্লকের চারপাশে';

  @override
  String get levelLineStarter009 =>
      'একটিমাত্র পুনরায় ব্যবহারযোগ্য অংশই পার্সেলটিকে ব্লকের তিন দিক ঘুরিয়ে আনতে পারে।';

  @override
  String get levelTitleStarter010 => 'ধাপ';

  @override
  String get levelLineStarter010 =>
      'চার কমান্ডের এমন একটি ধাপ খুঁজুন যা শুরু করার দিকেই শেষ হয়, তারপর তিনবার ব্যবহার করুন।';

  @override
  String get levelTitleStarter011 => 'সমান করিডোর';

  @override
  String get levelLineStarter011 =>
      'প্রতিটি খোলা করিডোরের দৈর্ঘ্য এক। বাঁকগুলোর ভেতর দিয়ে একটিই প্রক্রিয়া চালান।';

  @override
  String get levelTitleStarter012 => 'আঁকাবাঁকা পথ';

  @override
  String get levelLineStarter012 =>
      'প্রতিটি লম্বা করিডোর দুই ঘরের। আঁকাবাঁকা পথটুকু সংক্ষিপ্ত করুন।';

  @override
  String get levelTitleStarter013 => 'কোণ থেকে কোণে';

  @override
  String get levelLineStarter013 =>
      'যে ধাপ আপনাকে এক কোণ পার করায়, সেটিই সব কোণ পার করাবে।';
}
