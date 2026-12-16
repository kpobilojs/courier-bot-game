// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Courier Bot';

  @override
  String get appTagline => '给机器人编程，把包裹送到。';

  @override
  String get offlineFooter => '进度保存在本设备上。游戏可离线运行。';

  @override
  String get language => '语言';

  @override
  String progressCount(int done, int total) {
    return '⁦$done / $total⁩';
  }

  @override
  String get tagSolved => '已通关';

  @override
  String get tagNotSolved => '未通关';

  @override
  String tagSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 格',
    );
    return '$_temp0';
  }

  @override
  String tagProcedure(int count) {
    return 'P1 ×$count';
  }

  @override
  String get opensTomorrow => '明天开放';

  @override
  String opensInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天后开放',
    );
    return '$_temp0';
  }

  @override
  String levelCardSolved(int number, String title) {
    return '第 $number 关，$title。已通关。';
  }

  @override
  String levelCardNotSolved(int number, String title) {
    return '第 $number 关，$title。未通关。';
  }

  @override
  String levelCardLocked(int number, String title, String opens) {
    return '第 $number 关，$title。已锁定。$opens。';
  }

  @override
  String get consentTitle => '帮忙找出不够清楚的关卡？';

  @override
  String get consentBody =>
      '游戏希望发送少量匿名统计：哪些关卡被开始、完成或失败，以及开放了多少关。这些统计用来找出不够清楚的关卡。其中没有任何能看出你是谁的信息；除非你允许，否则不会发送任何内容。';

  @override
  String get consentAllow => '允许';

  @override
  String get consentDecline => '不用了';

  @override
  String get about => '关于';

  @override
  String aboutVersion(String version) {
    return '版本 $version';
  }

  @override
  String get aboutPrivacy => '隐私';

  @override
  String get aboutPrivacyCounts => '游戏会发送少量匿名统计，用来找出不够清楚的关卡。';

  @override
  String get aboutCountsOn => '匿名统计：开';

  @override
  String get aboutCountsOff => '匿名统计：关';

  @override
  String get aboutCountsOffDetail => '游戏不发送任何内容。打开后，会发送少量匿名统计，用来找出不够清楚的关卡。';

  @override
  String get aboutContact => '疑问、问题或想法';

  @override
  String get aboutLicences => '许可证';

  @override
  String aboutPublisher(String publisher) {
    return '发行方：⁨$publisher⁩';
  }

  @override
  String get aboutOpensNewTab => '在新标签页中打开。';

  @override
  String get aboutOpensMail => '打开你的邮件应用。';

  @override
  String get backToList => '返回关卡列表';

  @override
  String levelOfCount(int number, int count) {
    return '第 $number 关，共 $count 关';
  }

  @override
  String get sectionMainShort => '主程序';

  @override
  String get sectionMain => '主程序';

  @override
  String get sectionProcedure1 => '子程序 1';

  @override
  String slotOfSection(int index, String section) {
    return '$section 第 $index 格';
  }

  @override
  String slotWithCommand(int index, String command) {
    return '第 $index 格，$command';
  }

  @override
  String slotStoppedHere(String command) {
    return '$command — 在此停下';
  }

  @override
  String slotEmpty(int index) {
    return '第 $index 格，空';
  }

  @override
  String slotEmptyTooltip(int index) {
    return '空格 $index';
  }

  @override
  String slotRunningNow(String slot) {
    return '$slot，正在执行';
  }

  @override
  String slotFailedHere(String slot) {
    return '$slot，在此出错';
  }

  @override
  String get replaceWith => '替换为';

  @override
  String get insertBefore => '在前面插入';

  @override
  String get insertAfter => '在后面插入';

  @override
  String get deleteThisCommand => '删除此指令';

  @override
  String sectionFull(String section) {
    return '$section 已满 — 请修改某一格或腾出一格。';
  }

  @override
  String get callP1Explainer => '调用 P1 每次都会执行整行 P1。';

  @override
  String programSlotsUsed(String section, int used, int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      limit,
      locale: localeName,
      other: '已用 $used 格，共 $limit 格',
    );
    return '$section：$_temp0';
  }

  @override
  String addCommand(String command) {
    return '添加 $command';
  }

  @override
  String clearSection(String section) {
    return '清空 $section';
  }

  @override
  String objective(String instruction) {
    return '目标：$instruction';
  }

  @override
  String get hintHidden => '提示已隐藏。点按可阅读。';

  @override
  String get hint => '提示';

  @override
  String get stuckSemantics => '卡住了？下方有提示。';

  @override
  String get stuckText => '卡住了？这一关有提示。';

  @override
  String get deliveryComplete => '送达';

  @override
  String deliveryCompleteSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '送达。共 $count 条指令，这是最短的程序。',
    );
    return '$_temp0';
  }

  @override
  String completionShortest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条指令，没有更短的了。',
    );
    return '$_temp0';
  }

  @override
  String get savingProgress => '正在保存…';

  @override
  String get saveFailed => '无法在此设备上保存进度。';

  @override
  String get reviewInvite => '喜欢 Courier Bot 吗？你的评分能帮更多玩家发现它。';

  @override
  String get reviewInviteRate => '去评分';

  @override
  String get reviewInviteRateHint => '在新标签页中打开商店页面。';

  @override
  String get reviewInviteDismiss => '不用了';

  @override
  String get run => '运行';

  @override
  String get runAgain => '再运行一次';

  @override
  String get resume => '继续';

  @override
  String get stop => '停止';

  @override
  String get next => '下一关';

  @override
  String get done => '完成';

  @override
  String get stepBack => '后退一条指令';

  @override
  String get stepForward => '前进一条指令';

  @override
  String playbackSpeed(String speed) {
    return '播放速度：$speed';
  }

  @override
  String playbackSpeedTap(String speed) {
    return '播放速度 $speed，点按可更改';
  }

  @override
  String get speedSlow => '慢';

  @override
  String get speedNormal => '正常';

  @override
  String get speedFast => '快';

  @override
  String get commandForward => '前进';

  @override
  String get commandLeft => '左转';

  @override
  String get commandRight => '右转';

  @override
  String get commandAction => '拿起 / 放下';

  @override
  String get commandProcedure1 => '调用 P1';

  @override
  String get statusDemo => '先看一次送货。触摸屏幕即可自己来。';

  @override
  String get statusRunning => '运行中…';

  @override
  String get statusPausedStopped => '已暂停。可单步执行、修改，或重新运行。';

  @override
  String get statusNeedsProcedure => '请至少给子程序 1 添加一条指令。';

  @override
  String statusPausedOnStep(int step, int total) {
    return '暂停在第 $step 步，共 $total 步。';
  }

  @override
  String get statusEmpty => '点按下方的指令开始编写程序。';

  @override
  String get statusReady => '按“运行”执行程序。';

  @override
  String get outcomeCompleted => '送达！';

  @override
  String get outcomeBlocked => '前方受阻：有墙或已到棋盘边缘。';

  @override
  String get outcomeInvalidAction => '这一格没有可拿的东西，也无处可放。';

  @override
  String get outcomeObjectiveNotMet => '程序结束了，包裹还没送到。';

  @override
  String get outcomeCarriedInLoop => '机器人被一直带着绕圈，始终没有停下。';

  @override
  String get levelTitleStarter014 => '把家底都用上';

  @override
  String get levelLineStarter014 => '同一个四步块跑完其中三段——在两次调用之间转向，给它对准方向。';

  @override
  String get levelTitleStarter015 => '滑地板';

  @override
  String get levelLineStarter015 => '浅色的砖是冰。踏上去，机器人会一直滑到冰面结束为止。';

  @override
  String get levelTitleStarter016 => '及时停住';

  @override
  String get levelLineStarter016 => '滑行只在冰面尽头或撞墙时才停。先算好你会停在哪儿。';

  @override
  String get levelTitleStarter017 => '两个方向';

  @override
  String get levelLineStarter017 => '冰面保持你带上去的方向。一片往下滑，一片横着滑。';

  @override
  String get levelTitleStarter018 => '选一条道';

  @override
  String get levelLineStarter018 => '两条冰道并排。只有一条能把机器人送到该去的地方。';

  @override
  String get levelTitleStarter019 => '绕场一周';

  @override
  String get levelLineStarter019 => '一次滑行加一次转向就是一整圈。冰面让每一段的长度都不一样。';

  @override
  String get levelTitleStarter020 => '之字形冰面';

  @override
  String get levelLineStarter020 => '找出那个能穿过一片冰、又正好对准下一片的步子，然后重复它。';

  @override
  String get levelTitleStarter021 => '长冰场';

  @override
  String get levelLineStarter021 => '三圈能绕完这个院子。从那里回家还要再加一条指令。';

  @override
  String get levelTitleStarter022 => '走错道';

  @override
  String get levelLineStarter022 => '这两片冰里，有一片会把你放在该待的地方，另一片不会。';

  @override
  String get levelTitleStarter023 => '刹车距离';

  @override
  String get levelLineStarter023 => '滑行到墙才停。选好是哪堵墙。';

  @override
  String get levelTitleStarter024 => '滑完再滑';

  @override
  String get levelLineStarter024 => '一个步子，穿过一片冰，并对准下一片。';

  @override
  String get levelTitleStarter025 => '传送带';

  @override
  String get levelLineStarter025 => '传送带按自己的方向送机器人。它不会转动机器人：上去时朝哪边，一路就朝哪边。';

  @override
  String get levelTitleStarter026 => '拐弯的传送带';

  @override
  String get levelLineStarter026 => '传送带会拐弯，机器人不会：到了尽头，它朝的还是上带时的那个方向。';

  @override
  String get levelTitleStarter027 => '车库';

  @override
  String get levelLineStarter027 => '两边是冰，第三边是传送带，而一个步子对这三者都合用。';

  @override
  String get levelTitleStarter028 => '长的那一边';

  @override
  String get levelLineStarter028 => '传送带沿着院子的一边走。靠走的话，指令不够。';

  @override
  String get levelTitleStarter029 => '岔口';

  @override
  String get levelLineStarter029 => '两条传送带从这里出发。上带时朝对方向，尽头就不必再转。';

  @override
  String get levelTitleStarter030 => '免费的一程';

  @override
  String get levelLineStarter030 => '院子有一边是传送带。你重复的那个步子，只需覆盖其余几边。';

  @override
  String get levelTitleStarter031 => '两段接力';

  @override
  String get levelLineStarter031 => '一条传送带接着另一条。在对的地方上带，两条都替你干活。';

  @override
  String get levelTitleStarter032 => '交接';

  @override
  String get levelLineStarter032 => '滑行终点正好在传送带上，你是侧着上去的，下来时也还是侧着。';

  @override
  String get levelTitleStarter033 => '过桥';

  @override
  String get levelLineStarter033 => '墙横贯整个院子。传送带是唯一的通路。';

  @override
  String get levelTitleStarter034 => '院里调度';

  @override
  String get levelLineStarter034 => '一边是传送带，另一边是冰场，而一个步子对两者都合用。';

  @override
  String get levelTitleStarter035 => '啪';

  @override
  String get levelLineStarter035 => '气球不是墙。撞上去它就破了，下一步就能穿过去。';

  @override
  String get levelTitleStarter036 => '绕到后面';

  @override
  String get levelLineStarter036 => '扎破它只是一半。平台不在那条走廊上。';

  @override
  String get levelTitleStarter037 => '两个气球';

  @override
  String get levelLineStarter037 => '每一个在花掉距离之前，先花掉你一条指令。';

  @override
  String get levelTitleStarter038 => '从冰上撞破';

  @override
  String get levelLineStarter038 => '冰把机器人送到气球上再弹回来。这只需要发生一次。';

  @override
  String get levelTitleStarter039 => '装货区';

  @override
  String get levelLineStarter039 => '另一边有条传送带，而且正朝你要去的方向。';

  @override
  String get levelTitleStarter040 => '啪，啪';

  @override
  String get levelLineStarter040 => '撞一下，穿过去。同样两条指令能打开任何一个气球。';

  @override
  String get levelTitleStarter041 => '绕过去再穿过去';

  @override
  String get levelLineStarter041 => '两个气球，中间隔着一个拐角，而那个步子只覆盖一部分路。';

  @override
  String get levelTitleStarter042 => '穿过院子';

  @override
  String get levelLineStarter042 => '机器人和平台之间隔着冰、传送带和一个气球。';

  @override
  String get levelTitleStarter043 => '刹车';

  @override
  String get levelLineStarter043 => '传送带在气球那里停住。那是它唯一的刹车，而且只管一次。';

  @override
  String get levelTitleStarter044 => '连着来两回';

  @override
  String get levelLineStarter044 => '转向、扎破、前进。同样三条指令，在这里只走一格，在冰上却走五格。';

  @override
  String get levelTitleStarter045 => '转盘';

  @override
  String get levelLineStarter045 => '车道尽头的转盘会在机器人到达时把它转过来。别再自己花一次转向。';

  @override
  String get levelTitleStarter046 => '留给你的那次转向';

  @override
  String get levelLineStarter046 => '自己转要花一条指令。第二个拐角由转盘白送。';

  @override
  String get levelTitleStarter047 => '一左一右';

  @override
  String get levelLineStarter047 => '一个转盘右转，下一个左转，所以整条折线走的都是前进。';

  @override
  String get levelTitleStarter048 => '同一个转盘用两次';

  @override
  String get levelLineStarter048 => '这个转盘是进出中间区域的唯一通路，而且你带什么朝向来，它都照转。';

  @override
  String get levelTitleStarter049 => '滑行带转向';

  @override
  String get levelLineStarter049 => '冰保持你带上去的朝向。只有终点落在转盘上的那段冰才会转你。';

  @override
  String get levelTitleStarter050 => '绕环一周';

  @override
  String get levelLineStarter050 => '四角的转盘把这段程序转着还给你，所以同一段身子每次调用都走不同的一边。';

  @override
  String get levelTitleStarter001 => '第一单';

  @override
  String get levelLineStarter001 => '走到橙色包裹上。“拿起 / 放下”会把它捡起来，并在绿色平台上卸下。';

  @override
  String get levelTitleStarter002 => '转过弯';

  @override
  String get levelLineStarter002 => '拿起橙色包裹。在拐角右转，然后把它放在绿色平台上。';

  @override
  String get levelTitleStarter003 => '绕远路';

  @override
  String get levelLineStarter003 => '每一次转向都是一条指令。看起来最短的路线，未必是最短的程序。';

  @override
  String get levelTitleStarter004 => '数着用';

  @override
  String get levelLineStarter004 => '指令只放得下这么几条。把它们花在走得最远的地方。';

  @override
  String get levelTitleStarter005 => '绕过去';

  @override
  String get levelLineStarter005 => '直路被挡住了。用转向把包裹带着绕过墙。';

  @override
  String get levelTitleStarter006 => '两道门';

  @override
  String get levelLineStarter006 => '墙上有两个缺口，但只有一个在你的路上。';

  @override
  String get levelTitleStarter007 => '可重复的路线';

  @override
  String get levelLineStarter007 => '主程序只有 5 格。把两个“前进”放进子程序 1，然后调用 P1 三次。';

  @override
  String get levelTitleStarter008 => '两条街';

  @override
  String get levelLineStarter008 => '转弯前后重复使用同一段两步子程序。';

  @override
  String get levelTitleStarter009 => '绕街区一圈';

  @override
  String get levelLineStarter009 => '一段可重复的路线，就能把包裹带过街区的三条边。';

  @override
  String get levelTitleStarter010 => '台阶';

  @override
  String get levelLineStarter010 => '找出一个四条指令的步子，结束时朝向和开始时一样，然后重复三次。';

  @override
  String get levelTitleStarter011 => '等长的走廊';

  @override
  String get levelLineStarter011 => '每条通畅的走廊都一样长。让一个子程序穿过这些拐角。';

  @override
  String get levelTitleStarter012 => '折返';

  @override
  String get levelLineStarter012 => '每条长走廊都是两格。把折返的路线压缩起来。';

  @override
  String get levelTitleStarter013 => '从这角到那角';

  @override
  String get levelLineStarter013 => '能带你过一个拐角的步子，能带你过所有拐角。';
}
