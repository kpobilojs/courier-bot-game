// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'Courier Bot';

  @override
  String get appTagline => 'برمِج الروبوت. وصِّل الطرد.';

  @override
  String get offlineFooter =>
      'يُحفظ التقدم على هذا الجهاز. تعمل اللعبة دون اتصال.';

  @override
  String get language => 'اللغة';

  @override
  String progressCount(int done, int total) {
    return '⁦$done / $total⁩';
  }

  @override
  String get tagSolved => 'تم الحل';

  @override
  String get tagNotSolved => 'لم يُحل';

  @override
  String tagSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count خانة',
      many: '$count خانة',
      few: '$count خانات',
      two: 'خانتان',
      one: 'خانة واحدة',
      zero: '$count خانة',
    );
    return '$_temp0';
  }

  @override
  String tagProcedure(int count) {
    return 'P1 ×$count';
  }

  @override
  String get opensTomorrow => 'يفتح غدًا';

  @override
  String opensInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'يفتح بعد $days يوم',
      many: 'يفتح بعد $days يومًا',
      few: 'يفتح بعد $days أيام',
      two: 'يفتح بعد يومين',
      one: 'يفتح بعد يوم واحد',
      zero: 'يفتح بعد $days يوم',
    );
    return '$_temp0';
  }

  @override
  String levelCardSolved(int number, String title) {
    return 'المستوى $number، $title. تم الحل.';
  }

  @override
  String levelCardNotSolved(int number, String title) {
    return 'المستوى $number، $title. لم يُحل.';
  }

  @override
  String levelCardLocked(int number, String title, String opens) {
    return 'المستوى $number، $title. مقفل. $opens.';
  }

  @override
  String get consentTitle => 'هل تساعدنا في العثور على المستويات غير الواضحة؟';

  @override
  String get consentBody =>
      'ترغب اللعبة في إرسال بعض الإحصاءات مجهولة الهوية: أي المستويات بُدئت أو أُكملت أو فشلت، وعدد المستويات المفتوحة. تساعد هذه الإحصاءات في العثور على المستويات غير الواضحة. لا شيء فيها يدل على هويتك، ولا يُرسل أي شيء إلا إذا سمحت بذلك.';

  @override
  String get consentAllow => 'السماح';

  @override
  String get consentDecline => 'لا، شكرًا';

  @override
  String get about => 'حول اللعبة';

  @override
  String aboutVersion(String version) {
    return 'الإصدار $version';
  }

  @override
  String get aboutPrivacy => 'الخصوصية';

  @override
  String get aboutPrivacyCounts =>
      'ترسل اللعبة بعض الإحصاءات مجهولة الهوية للمساعدة في العثور على المستويات غير الواضحة.';

  @override
  String get aboutCountsOn => 'الإحصاءات مجهولة الهوية: مفعّلة';

  @override
  String get aboutCountsOff => 'الإحصاءات مجهولة الهوية: متوقفة';

  @override
  String get aboutCountsOffDetail =>
      'لا ترسل اللعبة أي شيء. عند التفعيل، ترسل بعض الإحصاءات مجهولة الهوية للمساعدة في العثور على المستويات غير الواضحة.';

  @override
  String get aboutContact => 'أسئلة أو مشكلات أو أفكار';

  @override
  String get aboutLicences => 'التراخيص';

  @override
  String aboutPublisher(String publisher) {
    return 'الناشر: ⁨$publisher⁩';
  }

  @override
  String get aboutOpensNewTab => 'تُفتح في علامة تبويب جديدة.';

  @override
  String get aboutOpensMail => 'يفتح تطبيق البريد لديك.';

  @override
  String get backToList => 'العودة إلى قائمة المستويات';

  @override
  String levelOfCount(int number, int count) {
    return 'المستوى $number من $count';
  }

  @override
  String get sectionMainShort => 'الرئيسي';

  @override
  String get sectionMain => 'الرئيسي';

  @override
  String get sectionProcedure1 => 'الإجراء 1';

  @override
  String slotOfSection(int index, String section) {
    return 'الخانة $index من $section';
  }

  @override
  String slotWithCommand(int index, String command) {
    return 'الخانة $index، $command';
  }

  @override
  String slotStoppedHere(String command) {
    return '$command — توقف هنا';
  }

  @override
  String slotEmpty(int index) {
    return 'الخانة $index، فارغة';
  }

  @override
  String slotEmptyTooltip(int index) {
    return 'خانة فارغة $index';
  }

  @override
  String slotRunningNow(String slot) {
    return '$slot، قيد التنفيذ الآن';
  }

  @override
  String slotFailedHere(String slot) {
    return '$slot، فشل هنا';
  }

  @override
  String get replaceWith => 'استبدال بـ';

  @override
  String get insertBefore => 'إدراج قبل';

  @override
  String get insertAfter => 'إدراج بعد';

  @override
  String get deleteThisCommand => 'حذف هذا الأمر';

  @override
  String sectionFull(String section) {
    return '$section ممتلئ — غيّر خانة أو أفرِغ واحدة.';
  }

  @override
  String get callP1Explainer => 'استدعاء P1 ينفّذ صف P1 كاملًا في كل مرة.';

  @override
  String programSlotsUsed(String section, int used, int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      limit,
      locale: localeName,
      other: 'تم استخدام $used من $limit خانة',
      many: 'تم استخدام $used من $limit خانة',
      few: 'تم استخدام $used من $limit خانات',
      two: 'تم استخدام $used من خانتين',
      one: 'تم استخدام $used من خانة واحدة',
      zero: 'تم استخدام $used من $limit خانة',
    );
    return '$section: $_temp0';
  }

  @override
  String addCommand(String command) {
    return 'إضافة $command';
  }

  @override
  String clearSection(String section) {
    return 'إفراغ $section';
  }

  @override
  String objective(String instruction) {
    return 'الهدف: $instruction';
  }

  @override
  String get hintHidden => 'التلميح مخفي. فعِّله لقراءته.';

  @override
  String get hint => 'تلميح';

  @override
  String get stuckSemantics => 'تعثرت؟ يوجد تلميح بالأسفل.';

  @override
  String get stuckText => 'تعثرت؟ يوجد تلميح لهذا المستوى.';

  @override
  String get deliveryComplete => 'تم التوصيل';

  @override
  String deliveryCompleteSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم التوصيل. $count أمر، وهو أقصر برنامج ممكن.',
      many: 'تم التوصيل. $count أمرًا، وهو أقصر برنامج ممكن.',
      few: 'تم التوصيل. $count أوامر، وهو أقصر برنامج ممكن.',
      two: 'تم التوصيل. أمران، وهو أقصر برنامج ممكن.',
      one: 'تم التوصيل. أمر واحد، وهو أقصر برنامج ممكن.',
      zero: 'تم التوصيل. $count أمر، وهو أقصر برنامج ممكن.',
    );
    return '$_temp0';
  }

  @override
  String completionShortest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count أمر — أقصر ما يمكن.',
      many: '$count أمرًا — أقصر ما يمكن.',
      few: '$count أوامر — أقصر ما يمكن.',
      two: 'أمران — أقصر ما يمكن.',
      one: 'أمر واحد — أقصر ما يمكن.',
      zero: '$count أمر — أقصر ما يمكن.',
    );
    return '$_temp0';
  }

  @override
  String get savingProgress => 'جارٍ الحفظ…';

  @override
  String get saveFailed => 'تعذّر حفظ التقدم على هذا الجهاز.';

  @override
  String get reviewInvite =>
      'هل تستمتع بلعبة Courier Bot؟ تقييمك يساعد لاعبين آخرين على العثور عليها.';

  @override
  String get reviewInviteRate => 'قيِّم اللعبة';

  @override
  String get reviewInviteRateHint => 'يفتح صفحة المتجر في علامة تبويب جديدة.';

  @override
  String get reviewInviteDismiss => 'لا، شكرًا';

  @override
  String get run => 'تشغيل';

  @override
  String get runAgain => 'تشغيل مرة أخرى';

  @override
  String get resume => 'متابعة';

  @override
  String get stop => 'إيقاف';

  @override
  String get next => 'التالي';

  @override
  String get done => 'تم';

  @override
  String get stepBack => 'رجوع أمرًا واحدًا';

  @override
  String get stepForward => 'تقدّم أمرًا واحدًا';

  @override
  String playbackSpeed(String speed) {
    return 'السرعة: $speed';
  }

  @override
  String playbackSpeedTap(String speed) {
    return 'السرعة $speed، انقر للتغيير';
  }

  @override
  String get speedSlow => 'بطيئة';

  @override
  String get speedNormal => 'عادية';

  @override
  String get speedFast => 'سريعة';

  @override
  String get commandForward => 'إلى الأمام';

  @override
  String get commandLeft => 'يسار';

  @override
  String get commandRight => 'يمين';

  @override
  String get commandAction => 'التقاط / إنزال';

  @override
  String get commandProcedure1 => 'استدعاء P1';

  @override
  String get statusDemo =>
      'شاهد عملية توصيل واحدة. المس الشاشة لتتولى القيادة.';

  @override
  String get statusRunning => 'قيد التشغيل…';

  @override
  String get statusPausedStopped =>
      'متوقف مؤقتًا. تقدّم خطوة بخطوة، أو عدِّل، أو شغّل من جديد.';

  @override
  String get statusNeedsProcedure =>
      'أضف أمرًا واحدًا على الأقل إلى الإجراء 1.';

  @override
  String statusPausedOnStep(int step, int total) {
    return 'متوقف عند الخطوة $step من $total.';
  }

  @override
  String get statusEmpty => 'انقر أمرًا بالأسفل لبدء البرنامج.';

  @override
  String get statusReady => 'اضغط «تشغيل» لتنفيذ البرنامج.';

  @override
  String get outcomeCompleted => 'تم التوصيل!';

  @override
  String get outcomeBlocked => 'الطريق مسدود: أمامك جدار أو حافة اللوحة.';

  @override
  String get outcomeInvalidAction =>
      'لا شيء لالتقاطه ولا مكان لإنزاله في هذه الخانة.';

  @override
  String get outcomeObjectiveNotMet => 'انتهى البرنامج قبل توصيل الطرد.';

  @override
  String get outcomeCarriedInLoop =>
      'ظل الروبوت يدور في حلقة ولم يُنزَل أبدًا.';

  @override
  String get levelTitleStarter014 => 'كل ما لديك';

  @override
  String get levelLineStarter014 =>
      'الكتلة نفسها المكوّنة من أربع خطوات تقطع ثلاثة مقاطع — انعطف بين الاستدعاءات لتوجّهها.';

  @override
  String get levelTitleStarter015 => 'أرضية زلقة';

  @override
  String get levelLineStarter015 =>
      'البلاطات الفاتحة جليد. ادخل عليها وسيواصل الروبوت الانزلاق حتى ينتهي الجليد.';

  @override
  String get levelTitleStarter016 => 'قف في الوقت المناسب';

  @override
  String get levelLineStarter016 =>
      'الانزلاق لا ينتهي إلا حيث ينتهي الجليد، أو عند جدار. احسب أين ستقف.';

  @override
  String get levelTitleStarter017 => 'اتجاهان';

  @override
  String get levelLineStarter017 =>
      'الجليد يحتفظ بالاتجاه الذي دخلت به. استخدم حقلًا نزولًا وآخر عرضًا.';

  @override
  String get levelTitleStarter018 => 'اختر مسارك';

  @override
  String get levelLineStarter018 =>
      'مساران من الجليد، جنبًا إلى جنب. واحد منهما فقط يضع الروبوت حيث يجب.';

  @override
  String get levelTitleStarter019 => 'دورة حول الحلبة';

  @override
  String get levelLineStarter019 =>
      'انزلاق واحد وانعطاف واحد هما الدورة كلها. الجليد يجعل طول كل مقطع مختلفًا.';

  @override
  String get levelTitleStarter020 => 'جليد متعرّج';

  @override
  String get levelLineStarter020 =>
      'ابحث عن الخطوة التي تعبر رقعة وتصطف على التالية، ثم أعد استخدامها.';

  @override
  String get levelTitleStarter021 => 'الحلبة الطويلة';

  @override
  String get levelLineStarter021 =>
      'ثلاث دورات تُتمّ الطواف بالساحة. والعودة من هناك تكلّف أمرًا إضافيًا.';

  @override
  String get levelTitleStarter022 => 'المسار الخطأ';

  @override
  String get levelLineStarter022 =>
      'أحد هذين الحقلين يُنزلك حيث تريد. والآخر لا.';

  @override
  String get levelTitleStarter023 => 'مسافة التوقف';

  @override
  String get levelLineStarter023 =>
      'الجدار هو حيث ينتهي الانزلاق. اختر أي جدار.';

  @override
  String get levelTitleStarter024 => 'حلبة ثم أخرى';

  @override
  String get levelLineStarter024 => 'خطوة واحدة تعبر حقلًا وتصطف على التالي.';

  @override
  String get levelTitleStarter025 => 'سير ناقل';

  @override
  String get levelLineStarter025 =>
      'السير ينقل الروبوت في اتجاهه هو. لا يُديره: يسير الروبوت مواجهًا الجهة التي صعد بها.';

  @override
  String get levelTitleStarter026 => 'سير منعطف';

  @override
  String get levelLineStarter026 =>
      'السيور تنعطف، أما الروبوت فلا: يُنزَل في الطرف مواجهًا تمامًا الجهة التي صعد بها.';

  @override
  String get levelTitleStarter027 => 'المستودع';

  @override
  String get levelLineStarter027 =>
      'جليد على جانبين، وسير على الثالث، وخطوة واحدة تناسب الثلاثة.';

  @override
  String get levelTitleStarter028 => 'الضلع الطويل';

  @override
  String get levelLineStarter028 =>
      'السير يمتد على أحد أضلاع الساحة. قطعه سيرًا يكلّف أكثر مما لديك.';

  @override
  String get levelTitleStarter029 => 'المفترق';

  @override
  String get levelLineStarter029 =>
      'من هنا يخرج سيران. اصعد بالاتجاه الصحيح فلن تحتاج إلى انعطاف في الطرف.';

  @override
  String get levelTitleStarter030 => 'توصيلة مجانية';

  @override
  String get levelLineStarter030 =>
      'أحد أضلاع الساحة سير. الخطوة التي تكرّرها لا تحتاج إلا إلى تغطية البقية.';

  @override
  String get levelTitleStarter031 => 'مرحلتان';

  @override
  String get levelLineStarter031 =>
      'سير يغذّي الذي يليه. اصعد في المكان الصحيح فيعمل كلاهما لصالحك.';

  @override
  String get levelTitleStarter032 => 'تسليم';

  @override
  String get levelLineStarter032 =>
      'ينتهي الانزلاق على السير، وتصعد إليه جانبيًا. وتنزل عنه جانبيًا كما أنت.';

  @override
  String get levelTitleStarter033 => 'العبور';

  @override
  String get levelLineStarter033 =>
      'الجدار يمتد بعرض الساحة كلها. والسير هو المعبر الوحيد.';

  @override
  String get levelTitleStarter034 => 'إعادة ترتيب الساحة';

  @override
  String get levelLineStarter034 =>
      'سير على جانب، وحلبة جليد على آخر، وخطوة واحدة تناسبهما معًا.';

  @override
  String get levelTitleStarter035 => 'طقّ';

  @override
  String get levelLineStarter035 =>
      'البالون ليس جدارًا. اصطدم به فينفجر؛ والخطوة التالية تمرّ من مكانه.';

  @override
  String get levelTitleStarter036 => 'من الخلف';

  @override
  String get levelLineStarter036 =>
      'تفجيره نصف المهمة. المنصة ليست في ذلك الممر.';

  @override
  String get levelTitleStarter037 => 'بالونان';

  @override
  String get levelLineStarter037 =>
      'كل واحد منهما يكلّفك أمرًا قبل أن يكلّفك أي مسافة.';

  @override
  String get levelTitleStarter038 => 'فجّره من فوق الجليد';

  @override
  String get levelLineStarter038 =>
      'الجليد يحمل الروبوت إلى البالون ويقذفه راجعًا. يكفي أن يحدث ذلك مرة واحدة.';

  @override
  String get levelTitleStarter039 => 'رصيف التحميل';

  @override
  String get levelLineStarter039 => 'على الجهة الأخرى سير. وهو ذاهب في اتجاهك.';

  @override
  String get levelTitleStarter040 => 'طقّ، طقّ';

  @override
  String get levelLineStarter040 =>
      'اصطدم ثم اعبر. الأمران نفسهما يفتحان أيًّا من البالونين.';

  @override
  String get levelTitleStarter041 => 'حوله ومن خلاله';

  @override
  String get levelLineStarter041 =>
      'بالونان، بينهما زاوية، وخطوة لا تغطي إلا جزءًا من الطريق.';

  @override
  String get levelTitleStarter042 => 'عبر الساحة';

  @override
  String get levelLineStarter042 => 'جليد وسير وبالون بين الروبوت والمنصة.';

  @override
  String get levelTitleStarter043 => 'المكبح';

  @override
  String get levelLineStarter043 =>
      'السير يتوقف حيث البالون. هذا مكبحه الوحيد، ويعمل مرة واحدة.';

  @override
  String get levelTitleStarter044 => 'مرتين متتاليتين';

  @override
  String get levelLineStarter044 =>
      'انعطف، فجّر، تقدّم. الأوامر الثلاثة نفسها تقطع مربعًا واحدًا هنا وخمسة على الجليد.';

  @override
  String get levelTitleStarter045 => 'القرص الدوّار';

  @override
  String get levelLineStarter045 =>
      'القرص في نهاية المسار يُدير الروبوت عند وصوله. لا تنفق انعطافًا من عندك.';

  @override
  String get levelTitleStarter046 => 'انعطاف يبقى لك';

  @override
  String get levelLineStarter046 =>
      'أن تنعطف بنفسك يكلّف أمرًا. أما الزاوية الثانية فيتكفّل بها القرص مجانًا.';

  @override
  String get levelTitleStarter047 => 'يمنة ثم يسرة';

  @override
  String get levelLineStarter047 =>
      'قرص يُدير يمينًا والذي يليه يُدير يسارًا، فيمضي التعرّج كله إلى الأمام.';

  @override
  String get levelTitleStarter048 => 'القرص نفسه مرتين';

  @override
  String get levelLineStarter048 =>
      'هذا القرص هو المدخل والمخرج الوحيد إلى الوسط، وهو يُدير أي اتجاه تأتيه به.';

  @override
  String get levelTitleStarter049 => 'الانزلاق يُدير';

  @override
  String get levelLineStarter049 =>
      'الجليد يحتفظ بالاتجاه الذي جئت به. ولا يُديرك إلا الحلبة التي تنتهي على قرص.';

  @override
  String get levelTitleStarter050 => 'حول الحلقة';

  @override
  String get levelLineStarter050 =>
      'أقراص الزوايا تُعيد الكتلة مُدارة، فيسير الجسم نفسه على ضلع مختلف في كل استدعاء.';

  @override
  String get levelTitleStarter001 => 'أول توصيلة';

  @override
  String get levelLineStarter001 =>
      'تحرّك إلى الطرد البرتقالي. «التقاط / إنزال» يلتقطه ويُنزله عند المنصة الخضراء.';

  @override
  String get levelTitleStarter002 => 'عند المنعطف';

  @override
  String get levelLineStarter002 =>
      'التقط الطرد البرتقالي. انعطف يمينًا عند الزاوية، ثم أنزله عند المنصة الخضراء.';

  @override
  String get levelTitleStarter003 => 'الطريق الطويل';

  @override
  String get levelLineStarter003 =>
      'كل انعطاف أمر. الطريق الذي يبدو الأقصر ليس دائمًا البرنامج الأقصر.';

  @override
  String get levelTitleStarter004 => 'احسبها جيدًا';

  @override
  String get levelLineStarter004 =>
      'لا تتسع إلا لعدد قليل من الأوامر. أنفقها حيث تأخذك أبعد ما يمكن.';

  @override
  String get levelTitleStarter005 => 'التفّ حولها';

  @override
  String get levelLineStarter005 =>
      'الطريق المباشر مسدود. استخدم الانعطافات لتقود الطرد حول الجدار.';

  @override
  String get levelTitleStarter006 => 'بابان';

  @override
  String get levelLineStarter006 =>
      'في الجدار فتحتان، وواحدة فقط تقع على طريقك.';

  @override
  String get levelTitleStarter007 => 'مسار قابل لإعادة الاستخدام';

  @override
  String get levelLineStarter007 =>
      'الصف الرئيسي فيه 5 خانات فقط. ضع أمرَي «إلى الأمام» في الإجراء 1، ثم استدعِ P1 ثلاث مرات.';

  @override
  String get levelTitleStarter008 => 'شارعان';

  @override
  String get levelLineStarter008 =>
      'أعد استخدام الإجراء نفسه المكوّن من خطوتين قبل الانعطاف وبعده.';

  @override
  String get levelTitleStarter009 => 'حول المربع السكني';

  @override
  String get levelLineStarter009 =>
      'مقطع واحد قابل لإعادة الاستخدام يكفي لحمل الطرد على ثلاثة أضلاع من المربع.';

  @override
  String get levelTitleStarter010 => 'درجة سُلّم';

  @override
  String get levelLineStarter010 =>
      'ابحث عن خطوة من أربعة أوامر تنتهي بالاتجاه الذي بدأت به، ثم كرّرها ثلاث مرات.';

  @override
  String get levelTitleStarter011 => 'ممرات متساوية';

  @override
  String get levelLineStarter011 =>
      'كل ممر مفتوح له الطول نفسه. أعد استخدام إجراء واحد عبر الانعطافات.';

  @override
  String get levelTitleStarter012 => 'تعرّجات';

  @override
  String get levelLineStarter012 =>
      'كل ممر طويل مربعان. اضغط المسار عبر التعرّجات.';

  @override
  String get levelTitleStarter013 => 'من زاوية إلى زاوية';

  @override
  String get levelLineStarter013 =>
      'الخطوة التي تُدير بك زاوية واحدة تُدير بك كل الزوايا.';
}
