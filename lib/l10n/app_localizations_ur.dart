// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Urdu (`ur`).
class AppLocalizationsUr extends AppLocalizations {
  AppLocalizationsUr([String locale = 'ur']) : super(locale);

  @override
  String get appTitle => 'Courier Bot';

  @override
  String get appTagline => 'روبوٹ کو پروگرام کریں۔ پارسل پہنچائیں۔';

  @override
  String get offlineFooter =>
      'پیش رفت اسی ڈیوائس پر محفوظ ہوتی ہے۔ کھیل انٹرنیٹ کے بغیر چلتا ہے۔';

  @override
  String get language => 'زبان';

  @override
  String progressCount(int done, int total) {
    return '⁦$done / $total⁩';
  }

  @override
  String get tagSolved => 'حل ہو گیا';

  @override
  String get tagNotSolved => 'حل نہیں ہوا';

  @override
  String tagSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count خانے',
      one: '$count خانہ',
    );
    return '$_temp0';
  }

  @override
  String tagProcedure(int count) {
    return 'P1 ×$count';
  }

  @override
  String get opensTomorrow => 'کل کھلے گا';

  @override
  String opensInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن میں کھلے گا',
      one: '$days دن میں کھلے گا',
    );
    return '$_temp0';
  }

  @override
  String levelCardSolved(int number, String title) {
    return 'لیول $number، $title۔ حل ہو گیا۔';
  }

  @override
  String levelCardNotSolved(int number, String title) {
    return 'لیول $number، $title۔ حل نہیں ہوا۔';
  }

  @override
  String levelCardLocked(int number, String title, String opens) {
    return 'لیول $number، $title۔ بند ہے۔ $opens۔';
  }

  @override
  String get consentTitle => 'غیر واضح لیول تلاش کرنے میں مدد کریں گے؟';

  @override
  String get consentBody =>
      'کھیل چند گمنام اعداد و شمار بھیجنا چاہتا ہے: کون سے لیول شروع، مکمل یا ناکام ہوئے، اور کتنے لیول کھلے ہیں۔ ان سے غیر واضح لیول تلاش کرنے میں مدد ملتی ہے۔ ان میں ایسا کچھ نہیں جس سے پتا چلے کہ آپ کون ہیں، اور آپ کی اجازت کے بغیر کچھ نہیں بھیجا جاتا۔';

  @override
  String get consentAllow => 'اجازت دیں';

  @override
  String get consentDecline => 'نہیں، شکریہ';

  @override
  String get about => 'گیم کے بارے میں';

  @override
  String aboutVersion(String version) {
    return 'ورژن $version';
  }

  @override
  String get aboutPrivacy => 'رازداری';

  @override
  String get aboutPrivacyCounts =>
      'کھیل چند گمنام اعداد و شمار بھیجتا ہے تاکہ غیر واضح لیول تلاش کیے جا سکیں۔';

  @override
  String get aboutCountsOn => 'گمنام اعداد و شمار: آن';

  @override
  String get aboutCountsOff => 'گمنام اعداد و شمار: آف';

  @override
  String get aboutCountsOffDetail =>
      'کھیل کچھ نہیں بھیجتا۔ آن کرنے پر کھیل چند گمنام اعداد و شمار بھیجتا ہے تاکہ غیر واضح لیول تلاش کیے جا سکیں۔';

  @override
  String get aboutContact => 'سوالات، مسائل یا تجاویز';

  @override
  String get aboutLicences => 'لائسنس';

  @override
  String aboutPublisher(String publisher) {
    return 'ناشر: ⁨$publisher⁩';
  }

  @override
  String get aboutOpensNewTab => 'نئے ٹیب میں کھلتا ہے۔';

  @override
  String get aboutOpensMail => 'آپ کی ای میل ایپ کھلتی ہے۔';

  @override
  String get backToList => 'لیولوں کی فہرست پر واپس';

  @override
  String levelOfCount(int number, int count) {
    return 'لیول $number از $count';
  }

  @override
  String get sectionMainShort => 'مرکزی';

  @override
  String get sectionMain => 'مرکزی';

  @override
  String get sectionProcedure1 => 'طریقہ 1';

  @override
  String slotOfSection(int index, String section) {
    return '$section کا خانہ $index';
  }

  @override
  String slotWithCommand(int index, String command) {
    return 'خانہ $index، $command';
  }

  @override
  String slotStoppedHere(String command) {
    return '$command — یہیں رک گیا';
  }

  @override
  String slotEmpty(int index) {
    return 'خانہ $index، خالی';
  }

  @override
  String slotEmptyTooltip(int index) {
    return 'خالی خانہ $index';
  }

  @override
  String slotRunningNow(String slot) {
    return '$slot، ابھی چل رہا ہے';
  }

  @override
  String slotFailedHere(String slot) {
    return '$slot، یہاں ناکام';
  }

  @override
  String get replaceWith => 'اس سے بدلیں';

  @override
  String get insertBefore => 'پہلے شامل کریں';

  @override
  String get insertAfter => 'بعد میں شامل کریں';

  @override
  String get deleteThisCommand => 'یہ کمانڈ حذف کریں';

  @override
  String sectionFull(String section) {
    return '$section بھر گیا — کوئی خانہ بدلیں یا خالی کریں۔';
  }

  @override
  String get callP1Explainer => 'P1 چلانے پر ہر بار پوری P1 قطار چلتی ہے۔';

  @override
  String programSlotsUsed(String section, int used, int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      used,
      locale: localeName,
      other: '$limit میں سے $used خانے بھرے ہیں',
      one: '$limit میں سے $used خانہ بھرا ہے',
    );
    return '$section: $_temp0';
  }

  @override
  String addCommand(String command) {
    return '$command شامل کریں';
  }

  @override
  String clearSection(String section) {
    return '$section خالی کریں';
  }

  @override
  String objective(String instruction) {
    return 'ہدف: $instruction';
  }

  @override
  String get hintHidden => 'اشارہ چھپا ہوا ہے۔ پڑھنے کے لیے کھولیں۔';

  @override
  String get hint => 'اشارہ';

  @override
  String get stuckSemantics => 'اٹک گئے؟ نیچے ایک اشارہ موجود ہے۔';

  @override
  String get stuckText => 'اٹک گئے؟ اس لیول کے لیے ایک اشارہ ہے۔';

  @override
  String get deliveryComplete => 'پہنچا دیا';

  @override
  String deliveryCompleteSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'پہنچا دیا۔ $count کمانڈز — یہی سب سے مختصر پروگرام ہے۔',
      one: 'پہنچا دیا۔ $count کمانڈ — یہی سب سے مختصر پروگرام ہے۔',
    );
    return '$_temp0';
  }

  @override
  String completionShortest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کمانڈز — اس سے مختصر ممکن نہیں۔',
      one: '$count کمانڈ — اس سے مختصر ممکن نہیں۔',
    );
    return '$_temp0';
  }

  @override
  String get savingProgress => 'محفوظ کیا جا رہا ہے…';

  @override
  String get saveFailed => 'اس ڈیوائس پر پیش رفت محفوظ نہ ہو سکی۔';

  @override
  String get reviewInvite =>
      'کیا آپ کو Courier Bot پسند آ رہا ہے؟ آپ کی ریٹنگ سے دوسرے کھلاڑی یہ کھیل ڈھونڈ پاتے ہیں۔';

  @override
  String get reviewInviteRate => 'ریٹنگ دیں';

  @override
  String get reviewInviteRateHint => 'اسٹور کا صفحہ نئے ٹیب میں کھلتا ہے۔';

  @override
  String get reviewInviteDismiss => 'نہیں، شکریہ';

  @override
  String get run => 'چلائیں';

  @override
  String get runAgain => 'دوبارہ چلائیں';

  @override
  String get resume => 'جاری رکھیں';

  @override
  String get stop => 'روکیں';

  @override
  String get next => 'اگلا';

  @override
  String get done => 'مکمل';

  @override
  String get stepBack => 'ایک کمانڈ پیچھے';

  @override
  String get stepForward => 'ایک کمانڈ آگے';

  @override
  String playbackSpeed(String speed) {
    return 'رفتار: $speed';
  }

  @override
  String playbackSpeedTap(String speed) {
    return 'رفتار $speed، بدلنے کے لیے ٹیپ کریں';
  }

  @override
  String get speedSlow => 'سست';

  @override
  String get speedNormal => 'معمول';

  @override
  String get speedFast => 'تیز';

  @override
  String get commandForward => 'آگے';

  @override
  String get commandLeft => 'بائیں';

  @override
  String get commandRight => 'دائیں';

  @override
  String get commandAction => 'اٹھائیں / رکھیں';

  @override
  String get commandProcedure1 => 'P1 چلائیں';

  @override
  String get statusDemo =>
      'ایک ترسیل دیکھیں۔ خود کرنے کے لیے اسکرین کو چھوئیں۔';

  @override
  String get statusRunning => 'چل رہا ہے…';

  @override
  String get statusPausedStopped =>
      'رکا ہوا۔ قدم بہ قدم چلائیں، بدلیں یا دوبارہ چلائیں۔';

  @override
  String get statusNeedsProcedure =>
      'طریقہ 1 میں کم از کم ایک کمانڈ شامل کریں۔';

  @override
  String statusPausedOnStep(int step, int total) {
    return 'قدم $step پر رکا، کل $total میں سے۔';
  }

  @override
  String get statusEmpty => 'پروگرام شروع کرنے کے لیے نیچے کوئی کمانڈ دبائیں۔';

  @override
  String get statusReady => 'پروگرام چلانے کے لیے «چلائیں» دبائیں۔';

  @override
  String get outcomeCompleted => 'پارسل پہنچ گیا!';

  @override
  String get outcomeBlocked => 'راستہ بند: آگے دیوار یا بورڈ کا کنارہ ہے۔';

  @override
  String get outcomeInvalidAction =>
      'اس خانے پر نہ کچھ اٹھانے کو ہے، نہ رکھنے کو۔';

  @override
  String get outcomeObjectiveNotMet =>
      'پارسل پہنچنے سے پہلے ہی پروگرام ختم ہو گیا۔';

  @override
  String get outcomeCarriedInLoop =>
      'روبوٹ چکر کاٹتا رہا اور کبھی اترا ہی نہیں۔';

  @override
  String get levelTitleStarter014 => 'جو کچھ ہے، سب لگا دیں';

  @override
  String get levelLineStarter014 =>
      'وہی چار قدم والا حصہ تین مرحلے طے کرتا ہے — اسے رخ دینے کے لیے دو کالوں کے بیچ مڑ جائیں۔';

  @override
  String get levelTitleStarter015 => 'پھسلن والا فرش';

  @override
  String get levelLineStarter015 =>
      'ہلکے رنگ کی ٹائلیں برف ہیں۔ ان پر چڑھتے ہی روبوٹ برف ختم ہونے تک پھسلتا چلا جاتا ہے۔';

  @override
  String get levelTitleStarter016 => 'وقت پر رکیں';

  @override
  String get levelLineStarter016 =>
      'پھسلن وہیں رکتی ہے جہاں برف ختم ہو، یا دیوار آ جائے۔ پہلے سوچیں کہ آپ کہاں رکیں گے۔';

  @override
  String get levelTitleStarter017 => 'دو رخ';

  @override
  String get levelLineStarter017 =>
      'برف وہی رخ برقرار رکھتی ہے جو آپ لے کر آئے۔ ایک حصہ نیچے کی طرف، دوسرا آر پار۔';

  @override
  String get levelTitleStarter018 => 'اپنی لین چنیں';

  @override
  String get levelLineStarter018 =>
      'برف کی دو لینیں، ساتھ ساتھ۔ ان میں سے صرف ایک روبوٹ کو صحیح جگہ پہنچاتی ہے۔';

  @override
  String get levelTitleStarter019 => 'رنک کا چکر';

  @override
  String get levelLineStarter019 =>
      'ایک پھسلن اور ایک موڑ — پورا چکر بس اتنا ہی ہے۔ برف ہر مرحلے کی لمبائی الگ کر دیتی ہے۔';

  @override
  String get levelTitleStarter020 => 'ٹیڑھی برف';

  @override
  String get levelLineStarter020 =>
      'وہ قدم ڈھونڈیں جو ایک پٹی پار کرائے اور اگلی کے سامنے لا کھڑا کرے، پھر اسے دہرائیں۔';

  @override
  String get levelTitleStarter021 => 'لمبا رنک';

  @override
  String get levelLineStarter021 =>
      'تین چکروں میں پورا صحن گھوم جاتا ہے۔ وہاں سے گھر لوٹنے میں ایک کمانڈ اور لگتی ہے۔';

  @override
  String get levelTitleStarter022 => 'غلط لین';

  @override
  String get levelLineStarter022 =>
      'ان پٹیوں میں سے ایک آپ کو وہیں اتارتی ہے جہاں آپ چاہتے ہیں۔ دوسری نہیں۔';

  @override
  String get levelTitleStarter023 => 'بریک کا فاصلہ';

  @override
  String get levelLineStarter023 =>
      'پھسلن دیوار پر جا کر رکتی ہے۔ طے کریں، کون سی دیوار۔';

  @override
  String get levelTitleStarter024 => 'رنک، پھر وہی';

  @override
  String get levelLineStarter024 =>
      'ایک قدم جو ایک پٹی پار کرائے اور اگلی کے سامنے لا کھڑا کرے۔';

  @override
  String get levelTitleStarter025 => 'کنویئر بیلٹ';

  @override
  String get levelLineStarter025 =>
      'بیلٹ روبوٹ کو اپنے رخ پر لے جاتی ہے۔ وہ اسے گھماتی نہیں: روبوٹ اسی رخ پر چلتا ہے جس رخ چڑھا تھا۔';

  @override
  String get levelTitleStarter026 => 'مڑنے والی بیلٹ';

  @override
  String get levelLineStarter026 =>
      'بیلٹ مڑ سکتی ہے، روبوٹ نہیں: سرے پر وہ بالکل اسی رخ پر اترتا ہے جس رخ چڑھا تھا۔';

  @override
  String get levelTitleStarter027 => 'ڈپو';

  @override
  String get levelLineStarter027 =>
      'دو طرف برف، تیسری طرف بیلٹ — اور ایک ہی قدم جو تینوں پر بیٹھتا ہے۔';

  @override
  String get levelTitleStarter028 => 'لمبا رخ';

  @override
  String get levelLineStarter028 =>
      'بیلٹ صحن کے ایک رخ کے ساتھ چلتی ہے۔ اسے پیدل طے کرنا آپ کی کمانڈز سے مہنگا ہے۔';

  @override
  String get levelTitleStarter029 => 'دوراہا';

  @override
  String get levelLineStarter029 =>
      'یہاں سے دو بیلٹیں نکلتی ہیں۔ صحیح رخ سے چڑھیں تو سرے پر مڑنا نہیں پڑے گا۔';

  @override
  String get levelTitleStarter030 => 'مفت سواری';

  @override
  String get levelLineStarter030 =>
      'صحن کا ایک رخ بیلٹ ہے۔ آپ جو قدم دہرائیں گے، اسے صرف باقی اطراف طے کرنی ہیں۔';

  @override
  String get levelTitleStarter031 => 'دو مرحلے';

  @override
  String get levelLineStarter031 =>
      'ایک بیلٹ اگلی میں ڈالتی ہے۔ صحیح جگہ چڑھیں تو دونوں آپ کے لیے کام کریں گی۔';

  @override
  String get levelTitleStarter032 => 'ہاتھوں ہاتھ';

  @override
  String get levelLineStarter032 =>
      'پھسلن بیلٹ پر جا کر ختم ہوتی ہے، اور آپ پہلو کے رخ چڑھتے ہیں۔ اترتے بھی اسی رخ پر ہیں۔';

  @override
  String get levelTitleStarter033 => 'گزرگاہ';

  @override
  String get levelLineStarter033 =>
      'دیوار پورے صحن کی چوڑائی میں پھیلی ہے۔ بیلٹ ہی واحد راستہ ہے۔';

  @override
  String get levelTitleStarter034 => 'صحن میں ردوبدل';

  @override
  String get levelLineStarter034 =>
      'ایک طرف بیلٹ، دوسری طرف برف کا رنک — اور ایک قدم جو دونوں پر بیٹھتا ہے۔';

  @override
  String get levelTitleStarter035 => 'پھٹ';

  @override
  String get levelLineStarter035 =>
      'غبارہ دیوار نہیں ہے۔ اس سے ٹکرائیں، وہ پھٹ جائے گا؛ اگلا قدم آر پار نکل جائے گا۔';

  @override
  String get levelTitleStarter036 => 'پیچھے سے';

  @override
  String get levelLineStarter036 =>
      'اسے پھوڑنا آدھا کام ہے۔ پلیٹ فارم اس راہداری میں نہیں ہے۔';

  @override
  String get levelTitleStarter037 => 'دو غبارے';

  @override
  String get levelLineStarter037 =>
      'فاصلہ خرچ کرانے سے پہلے ہر غبارہ ایک کمانڈ خرچ کراتا ہے۔';

  @override
  String get levelTitleStarter038 => 'برف سے پھوڑیں';

  @override
  String get levelLineStarter038 =>
      'برف روبوٹ کو غبارے تک لے جاتی ہے اور واپس اچھال دیتی ہے۔ ایک ہی بار ہونا کافی ہے۔';

  @override
  String get levelTitleStarter039 => 'لوڈنگ بے';

  @override
  String get levelLineStarter039 =>
      'دوسری طرف ایک بیلٹ ہے۔ اور وہ آپ ہی کے رخ جا رہی ہے۔';

  @override
  String get levelTitleStarter040 => 'پھٹ، پھٹ';

  @override
  String get levelLineStarter040 =>
      'ٹکرائیں، نکل جائیں۔ وہی دو کمانڈز کسی بھی غبارے کو کھول دیتی ہیں۔';

  @override
  String get levelTitleStarter041 => 'گھوم کر اور آر پار';

  @override
  String get levelLineStarter041 =>
      'دو غبارے، بیچ میں ایک کونا، اور ایک قدم جو راستے کا صرف ایک حصہ طے کرتا ہے۔';

  @override
  String get levelTitleStarter042 => 'صحن کے آر پار';

  @override
  String get levelLineStarter042 =>
      'روبوٹ اور پلیٹ فارم کے بیچ برف، ایک بیلٹ اور ایک غبارہ ہے۔';

  @override
  String get levelTitleStarter043 => 'بریک';

  @override
  String get levelLineStarter043 =>
      'بیلٹ وہیں رکتی ہے جہاں غبارہ ہے۔ یہی اس کا واحد بریک ہے، اور وہ ایک ہی بار کام کرتا ہے۔';

  @override
  String get levelTitleStarter044 => 'لگاتار دو بار';

  @override
  String get levelLineStarter044 =>
      'مڑیں، پھوڑیں، بڑھیں۔ وہی تین کمانڈز یہاں ایک خانہ طے کرتی ہیں اور برف پر پانچ۔';

  @override
  String get levelTitleStarter045 => 'گھومنے والی پلیٹ';

  @override
  String get levelLineStarter045 =>
      'لین کے سرے کی پلیٹ روبوٹ کے پہنچتے ہی اسے گھما دیتی ہے۔ اپنی کوئی موڑ کمانڈ خرچ نہ کریں۔';

  @override
  String get levelTitleStarter046 => 'ایک موڑ آپ کے ذمے';

  @override
  String get levelLineStarter046 =>
      'خود مڑنے میں ایک کمانڈ لگتی ہے۔ دوسرا کونا پلیٹ مفت میں کرا دیتی ہے۔';

  @override
  String get levelTitleStarter047 => 'پہلے اِدھر، پھر اُدھر';

  @override
  String get levelLineStarter047 =>
      'ایک پلیٹ دائیں گھماتی ہے اور اگلی بائیں، اس لیے پورا ٹیڑھا راستہ آگے ہی بڑھتا ہے۔';

  @override
  String get levelTitleStarter048 => 'وہی پلیٹ، دو بار';

  @override
  String get levelLineStarter048 =>
      'بیچ میں آنے جانے کا واحد راستہ یہی پلیٹ ہے، اور آپ جو بھی رخ لے کر آئیں، وہ گھما دیتی ہے۔';

  @override
  String get levelTitleStarter049 => 'پھسلن جو گھما دیتی ہے';

  @override
  String get levelLineStarter049 =>
      'برف وہی رخ برقرار رکھتی ہے جو آپ لائے۔ صرف وہی رنک گھماتا ہے جو پلیٹ پر ختم ہوتا ہے۔';

  @override
  String get levelTitleStarter050 => 'چھلے کے گرد';

  @override
  String get levelLineStarter050 =>
      'کونوں کی پلیٹیں اس حصے کو گھما کر واپس دیتی ہیں، اس لیے ہر کال پر وہی جسم ایک الگ رخ چلتا ہے۔';

  @override
  String get levelTitleStarter001 => 'پہلی ترسیل';

  @override
  String get levelLineStarter001 =>
      'نارنجی پارسل تک جائیں۔ «اٹھائیں / رکھیں» اسے اٹھا لیتا ہے اور سبز پلیٹ فارم پر رکھ دیتا ہے۔';

  @override
  String get levelTitleStarter002 => 'موڑ پر';

  @override
  String get levelLineStarter002 =>
      'نارنجی پارسل اٹھائیں۔ موڑ پر دائیں مڑیں، پھر اسے سبز پلیٹ فارم پر رکھ دیں۔';

  @override
  String get levelTitleStarter003 => 'لمبا راستہ';

  @override
  String get levelLineStarter003 =>
      'ہر موڑ ایک کمانڈ ہے۔ جو راستہ سب سے چھوٹا دکھتا ہے، ضروری نہیں کہ پروگرام بھی سب سے چھوٹا ہو۔';

  @override
  String get levelTitleStarter004 => 'گن کر خرچ کریں';

  @override
  String get levelLineStarter004 =>
      'کمانڈز اتنی ہی سماتی ہیں۔ انہیں وہاں خرچ کریں جہاں وہ سب سے دور لے جائیں۔';

  @override
  String get levelTitleStarter005 => 'گھوم کر نکلیں';

  @override
  String get levelLineStarter005 =>
      'سیدھا راستہ بند ہے۔ موڑوں سے پارسل کو دیوار کے گرد لے جائیں۔';

  @override
  String get levelTitleStarter006 => 'دو دروازے';

  @override
  String get levelLineStarter006 =>
      'دیوار میں دو خالی جگہیں ہیں، مگر آپ کے راستے میں صرف ایک ہے۔';

  @override
  String get levelTitleStarter007 => 'دوبارہ کام آنے والا راستہ';

  @override
  String get levelLineStarter007 =>
      'مرکزی میں صرف 5 خانے ہیں۔ طریقہ 1 میں دو «آگے» رکھیں، پھر P1 کو تین بار چلائیں۔';

  @override
  String get levelTitleStarter008 => 'دو گلیاں';

  @override
  String get levelLineStarter008 =>
      'موڑ سے پہلے اور بعد وہی دو قدم والا طریقہ دوبارہ استعمال کریں۔';

  @override
  String get levelTitleStarter009 => 'بلاک کے گرد';

  @override
  String get levelLineStarter009 =>
      'ایک ہی دہرایا جانے والا حصہ پارسل کو بلاک کے تین اطراف تک لے جا سکتا ہے۔';

  @override
  String get levelTitleStarter010 => 'سیڑھی کا زینہ';

  @override
  String get levelLineStarter010 =>
      'چار کمانڈز کا ایسا قدم ڈھونڈیں جو اسی رخ پر ختم ہو جس پر شروع ہوا، پھر اسے تین بار دہرائیں۔';

  @override
  String get levelTitleStarter011 => 'برابر راہداریاں';

  @override
  String get levelLineStarter011 =>
      'ہر کھلی راہداری ایک ہی لمبائی کی ہے۔ موڑوں کے آر پار ایک ہی طریقہ دہرائیں۔';

  @override
  String get levelTitleStarter012 => 'ٹیڑھے موڑ';

  @override
  String get levelLineStarter012 =>
      'ہر لمبی راہداری دو خانوں کی ہے۔ ان موڑوں سے گزرتے راستے کو سکیڑ دیں۔';

  @override
  String get levelTitleStarter013 => 'کونے سے کونے تک';

  @override
  String get levelLineStarter013 =>
      'جو قدم ایک کونا پار کراتا ہے، وہی سارے کونے پار کرا دے گا۔';
}
