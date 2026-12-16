// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'Courier Bot';

  @override
  String get appTagline => 'ロボットをプログラムして、荷物を届けよう。';

  @override
  String get offlineFooter => '進行状況はこの端末に保存されます。オフラインでも遊べます。';

  @override
  String get language => '言語';

  @override
  String progressCount(int done, int total) {
    return '⁦$done / $total⁩';
  }

  @override
  String get tagSolved => 'クリア済み';

  @override
  String get tagNotSolved => '未クリア';

  @override
  String tagSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'スロット$count個',
    );
    return '$_temp0';
  }

  @override
  String tagProcedure(int count) {
    return 'P1 ×$count';
  }

  @override
  String get opensTomorrow => '明日解放';

  @override
  String opensInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days日後に解放',
    );
    return '$_temp0';
  }

  @override
  String levelCardSolved(int number, String title) {
    return 'レベル$number、$title。クリア済み。';
  }

  @override
  String levelCardNotSolved(int number, String title) {
    return 'レベル$number、$title。未クリア。';
  }

  @override
  String levelCardLocked(int number, String title, String opens) {
    return 'レベル$number、$title。ロック中。$opens。';
  }

  @override
  String get consentTitle => 'わかりにくいレベル探しに協力しませんか？';

  @override
  String get consentBody =>
      'ゲームは匿名の集計を少しだけ送信したいと考えています。送るのは、どのレベルが開始・クリア・失敗されたかと、開いているレベルの数です。わかりにくいレベルを見つけるのに役立ちます。あなたが誰かわかる情報は含まれず、許可しない限り何も送信されません。';

  @override
  String get consentAllow => '許可する';

  @override
  String get consentDecline => 'いいえ、結構です';

  @override
  String get about => 'このゲームについて';

  @override
  String aboutVersion(String version) {
    return 'バージョン $version';
  }

  @override
  String get aboutPrivacy => 'プライバシー';

  @override
  String get aboutPrivacyCounts => 'わかりにくいレベルを見つけるため、ゲームは匿名の集計を少しだけ送信します。';

  @override
  String get aboutCountsOn => '匿名の集計：オン';

  @override
  String get aboutCountsOff => '匿名の集計：オフ';

  @override
  String get aboutCountsOffDetail =>
      'ゲームは何も送信しません。オンにすると、わかりにくいレベルを見つけるための匿名の集計を少しだけ送信します。';

  @override
  String get aboutContact => '質問・不具合・アイデア';

  @override
  String get aboutLicences => 'ライセンス';

  @override
  String aboutPublisher(String publisher) {
    return '発行元：⁨$publisher⁩';
  }

  @override
  String get aboutOpensNewTab => '新しいタブで開きます。';

  @override
  String get aboutOpensMail => 'メールアプリが開きます。';

  @override
  String get backToList => 'レベル一覧に戻る';

  @override
  String levelOfCount(int number, int count) {
    return 'レベル$number／全$count';
  }

  @override
  String get sectionMainShort => 'メイン';

  @override
  String get sectionMain => 'メイン';

  @override
  String get sectionProcedure1 => '手順1';

  @override
  String slotOfSection(int index, String section) {
    return '$sectionのスロット$index';
  }

  @override
  String slotWithCommand(int index, String command) {
    return 'スロット$index、$command';
  }

  @override
  String slotStoppedHere(String command) {
    return '$command — ここで停止しました';
  }

  @override
  String slotEmpty(int index) {
    return 'スロット$index、空';
  }

  @override
  String slotEmptyTooltip(int index) {
    return '空のスロット$index';
  }

  @override
  String slotRunningNow(String slot) {
    return '$slot、実行中';
  }

  @override
  String slotFailedHere(String slot) {
    return '$slot、ここで失敗しました';
  }

  @override
  String get replaceWith => '置き換え';

  @override
  String get insertBefore => '前に挿入';

  @override
  String get insertAfter => '後ろに挿入';

  @override
  String get deleteThisCommand => 'この命令を削除';

  @override
  String sectionFull(String section) {
    return '$sectionはいっぱいです。どれかのスロットを書き換えるか、空けてください。';
  }

  @override
  String get callP1Explainer => '「P1を呼ぶ」は、呼ぶたびにP1の列をまるごと実行します。';

  @override
  String programSlotsUsed(String section, int used, int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      limit,
      locale: localeName,
      other: 'スロット$limit個中$used個を使用',
    );
    return '$section：$_temp0';
  }

  @override
  String addCommand(String command) {
    return '$commandを追加';
  }

  @override
  String clearSection(String section) {
    return '$sectionを消去';
  }

  @override
  String objective(String instruction) {
    return '目標：$instruction';
  }

  @override
  String get hintHidden => 'ヒントは隠れています。開くと読めます。';

  @override
  String get hint => 'ヒント';

  @override
  String get stuckSemantics => '行き詰まりましたか？下にヒントがあります。';

  @override
  String get stuckText => '行き詰まりましたか？このレベルにはヒントがあります。';

  @override
  String get deliveryComplete => '配達完了';

  @override
  String deliveryCompleteSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '配達完了。命令$count個で、これが最短のプログラムです。',
    );
    return '$_temp0';
  }

  @override
  String completionShortest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '命令$count個。これより短くはできません。',
    );
    return '$_temp0';
  }

  @override
  String get savingProgress => '進行状況を保存中…';

  @override
  String get saveFailed => 'この端末に進行状況を保存できませんでした。';

  @override
  String get reviewInvite =>
      'Courier Botを楽しんでいますか？評価をいただけると、ほかのプレイヤーがこのゲームを見つけやすくなります。';

  @override
  String get reviewInviteRate => '評価する';

  @override
  String get reviewInviteRateHint => 'ストアのページを新しいタブで開きます。';

  @override
  String get reviewInviteDismiss => 'いいえ、結構です';

  @override
  String get run => '実行';

  @override
  String get runAgain => 'もう一度実行';

  @override
  String get resume => '再開';

  @override
  String get stop => '停止';

  @override
  String get next => '次へ';

  @override
  String get done => '完了';

  @override
  String get stepBack => '命令を1つ戻る';

  @override
  String get stepForward => '命令を1つ進む';

  @override
  String playbackSpeed(String speed) {
    return '再生速度：$speed';
  }

  @override
  String playbackSpeedTap(String speed) {
    return '再生速度$speed、タップで変更';
  }

  @override
  String get speedSlow => '遅い';

  @override
  String get speedNormal => '標準';

  @override
  String get speedFast => '速い';

  @override
  String get commandForward => '前進';

  @override
  String get commandLeft => '左回転';

  @override
  String get commandRight => '右回転';

  @override
  String get commandAction => '拾う／置く';

  @override
  String get commandProcedure1 => 'P1を呼ぶ';

  @override
  String get statusDemo => 'お手本の配達を見てみましょう。画面に触れると自分で操作できます。';

  @override
  String get statusRunning => '実行中…';

  @override
  String get statusPausedStopped => '一時停止中。1命令ずつ進めるか、書き換えるか、もう一度実行できます。';

  @override
  String get statusNeedsProcedure => '手順1に命令を1つ以上追加してください。';

  @override
  String statusPausedOnStep(int step, int total) {
    return 'ステップ$step／$totalで一時停止中。';
  }

  @override
  String get statusEmpty => '下の命令をタップして、プログラムを書き始めましょう。';

  @override
  String get statusReady => '「実行」を押すとプログラムが動きます。';

  @override
  String get outcomeCompleted => '配達完了！';

  @override
  String get outcomeBlocked => '進めません。前方に壁か盤面の端があります。';

  @override
  String get outcomeInvalidAction => 'このマスには、拾うものも置く場所もありません。';

  @override
  String get outcomeObjectiveNotMet => '荷物を届ける前にプログラムが終わりました。';

  @override
  String get outcomeCarriedInLoop => 'ロボットは運ばれ続けるばかりで、どこにも降ろされませんでした。';

  @override
  String get levelTitleStarter014 => '持ち駒すべて';

  @override
  String get levelLineStarter014 =>
      '同じ4命令のまとまりが、3つの区間をこなします。呼び出しと呼び出しの間に回転して、向きを合わせましょう。';

  @override
  String get levelTitleStarter015 => 'つるつるの床';

  @override
  String get levelLineStarter015 => '白っぽいマスは氷です。乗ると、ロボットは氷が切れるまで滑り続けます。';

  @override
  String get levelTitleStarter016 => '手前で止める';

  @override
  String get levelLineStarter016 =>
      '滑りが止まるのは、氷が途切れたところか、壁にぶつかったところだけです。どこで止まるかを見こしておきましょう。';

  @override
  String get levelTitleStarter017 => '2つの向き';

  @override
  String get levelLineStarter017 =>
      '氷は、乗ったときの向きをそのまま保ちます。1枚は縦に、もう1枚は横に通り抜けましょう。';

  @override
  String get levelTitleStarter018 => 'どちらの列か';

  @override
  String get levelLineStarter018 =>
      '氷の道が2本、となり合って走っています。ロボットを必要な場所に降ろせるのは片方だけです。';

  @override
  String get levelTitleStarter019 => 'リンクを一周';

  @override
  String get levelLineStarter019 => '滑り1回と回転1回で一周ぶんです。氷のせいで、辺ごとに長さが変わります。';

  @override
  String get levelTitleStarter020 => 'ジグザグの氷';

  @override
  String get levelLineStarter020 => '氷を1枚渡って、次の氷に向き合う手順を見つけ、それを使い回しましょう。';

  @override
  String get levelTitleStarter021 => '長いリンク';

  @override
  String get levelLineStarter021 =>
      '3周すると構内をひとまわりできます。そこから配達台にたどり着くには、あと1命令必要です。';

  @override
  String get levelTitleStarter022 => 'まちがった列';

  @override
  String get levelLineStarter022 =>
      'この氷のうち片方は、行きたい場所にロボットを降ろしてくれます。もう片方はちがいます。';

  @override
  String get levelTitleStarter023 => '制動距離';

  @override
  String get levelLineStarter023 => '滑りが止まるのは壁のところです。どの壁で止めるかを選びましょう。';

  @override
  String get levelTitleStarter024 => '滑って、くり返す';

  @override
  String get levelLineStarter024 => '氷を1枚渡って、次の氷に向き合う手順を1つ作りましょう。';

  @override
  String get levelTitleStarter025 => 'ベルトコンベア';

  @override
  String get levelLineStarter025 =>
      'ベルトコンベアは、ロボットをベルトの向きに運びます。ロボットの向きは変えません。乗ったときの向きのまま運ばれます。';

  @override
  String get levelTitleStarter026 => '曲がるベルト';

  @override
  String get levelLineStarter026 =>
      'ベルトは曲がることがあります。でもロボットは回りません。終点では、乗ったときとまったく同じ向きで降ろされます。';

  @override
  String get levelTitleStarter027 => '集配所';

  @override
  String get levelLineStarter027 => '2辺が氷、3辺目がベルト。その3辺すべてに合う手順が1つあります。';

  @override
  String get levelTitleStarter028 => '長いほうの辺';

  @override
  String get levelLineStarter028 => 'ベルトは構内の一辺を走っています。その辺を自力で歩くと、命令が足りません。';

  @override
  String get levelTitleStarter029 => '分かれ道';

  @override
  String get levelLineStarter029 =>
      'ここから2本のベルトが出ています。正しい向きで乗れば、終点で回転する必要はありません。';

  @override
  String get levelTitleStarter030 => 'ただ乗り';

  @override
  String get levelLineStarter030 => '構内の一辺はベルトです。くり返す手順は、残りの辺だけをまかなえば足ります。';

  @override
  String get levelTitleStarter031 => '2段がまえ';

  @override
  String get levelLineStarter031 =>
      '1本目のベルトが次のベルトへ送り出します。正しい場所で乗れば、2本とも働いてくれます。';

  @override
  String get levelTitleStarter032 => '乗り継ぎ';

  @override
  String get levelLineStarter032 =>
      '滑りはベルトの上で止まり、横を向いたまま乗ることになります。降りるときも、その向きのままです。';

  @override
  String get levelTitleStarter033 => '渡り口';

  @override
  String get levelLineStarter033 => '壁が構内を端から端まで横切っています。向こう側へ渡る道はベルトだけです。';

  @override
  String get levelTitleStarter034 => '構内の乗りかえ';

  @override
  String get levelLineStarter034 => '一辺にはベルト、別の辺には氷のリンク。その両方に合う手順が1つあります。';

  @override
  String get levelTitleStarter035 => 'パン！';

  @override
  String get levelLineStarter035 => '風船は壁ではありません。ぶつかると割れます。次の1歩でそのマスを通れます。';

  @override
  String get levelTitleStarter036 => '裏側から';

  @override
  String get levelLineStarter036 => '割るだけでは半分です。配達台は通路から外れたところにあります。';

  @override
  String get levelTitleStarter037 => '風船が2つ';

  @override
  String get levelLineStarter037 => '風船は1つにつき、1マスも進まないうちに1命令かかります。';

  @override
  String get levelTitleStarter038 => '氷から割る';

  @override
  String get levelLineStarter038 => '氷はロボットを風船まで運び、そのまま押し戻します。割るのは1回で足ります。';

  @override
  String get levelTitleStarter039 => '荷さばき場';

  @override
  String get levelLineStarter039 => '向こう側にベルトがあります。しかも、行きたい方向に動いています。';

  @override
  String get levelTitleStarter040 => 'パン、パン';

  @override
  String get levelLineStarter040 => 'ぶつかって、通る。同じ2命令で、どちらの風船も開けられます。';

  @override
  String get levelTitleStarter041 => '回って、抜ける';

  @override
  String get levelLineStarter041 => '風船が2つ、その間に角が1つ。1つの手順でまかなえるのは、道のりの一部だけです。';

  @override
  String get levelTitleStarter042 => '構内を突っ切る';

  @override
  String get levelLineStarter042 => 'ロボットと配達台の間には、氷とベルトと風船があります。';

  @override
  String get levelTitleStarter043 => 'ブレーキ';

  @override
  String get levelLineStarter043 => 'ベルトは風船のところで止まります。ブレーキはそれだけで、しかも1回きりです。';

  @override
  String get levelTitleStarter044 => '2回続けて';

  @override
  String get levelLineStarter044 =>
      '回って、割って、進む。この同じ3命令が、ここでは1マス、氷の上では5マス運んでくれます。';

  @override
  String get levelTitleStarter045 => '回転板';

  @override
  String get levelLineStarter045 =>
      '通路の突き当たりにある回転板が、着いたロボットを回してくれます。自分で回転する命令は使わずにすませましょう。';

  @override
  String get levelTitleStarter046 => '1回ぶんの節約';

  @override
  String get levelLineStarter046 => '自分で回ると1命令かかります。2つ目の角は、回転板がただでやってくれます。';

  @override
  String get levelTitleStarter047 => 'ジグ、そしてザグ';

  @override
  String get levelLineStarter047 =>
      '1枚目の回転板は右へ、次の回転板は左へ回します。だから、ジグザグ全体を「前進」だけで進めます。';

  @override
  String get levelTitleStarter048 => '同じ回転板を2度';

  @override
  String get levelLineStarter048 => '真ん中への出入り口は、この回転板1枚だけ。どんな向きで乗っても回してくれます。';

  @override
  String get levelTitleStarter049 => '滑って向きが変わる';

  @override
  String get levelLineStarter049 =>
      '氷は、乗ったときの向きをそのまま保ちます。向きが変わるのは、回転板で終わるリンクだけです。';

  @override
  String get levelTitleStarter050 => 'リングを一周';

  @override
  String get levelLineStarter050 =>
      '角の回転板が、手順を回転させて返してくれます。だから同じ中身でも、呼ぶたびに別の辺を進みます。';

  @override
  String get levelTitleStarter001 => 'はじめての配達';

  @override
  String get levelLineStarter001 =>
      'オレンジの荷物まで進みましょう。「拾う／置く」で荷物を持ち上げ、緑の配達台で降ろします。';

  @override
  String get levelTitleStarter002 => '角を曲がる';

  @override
  String get levelLineStarter002 => 'オレンジの荷物を拾います。角で右を向き、緑の配達台で荷物を置きましょう。';

  @override
  String get levelTitleStarter003 => '遠回り';

  @override
  String get levelLineStarter003 =>
      '回転も1つの命令です。見た目がいちばん短い道が、いちばん短いプログラムとはかぎりません。';

  @override
  String get levelTitleStarter004 => '命令を数える';

  @override
  String get levelLineStarter004 => '入る命令の数は決まっています。いちばん遠くまで進めるところに使いましょう。';

  @override
  String get levelTitleStarter005 => '壁を回り込む';

  @override
  String get levelLineStarter005 => 'まっすぐな道はふさがれています。回転を使って、荷物を壁の外側から運びましょう。';

  @override
  String get levelTitleStarter006 => '2つの入口';

  @override
  String get levelLineStarter006 => '壁の切れ目は2か所。でも、通り道にあるのは片方だけです。';

  @override
  String get levelTitleStarter007 => '使い回せる道';

  @override
  String get levelLineStarter007 =>
      'メインはスロットが5つだけです。手順1に「前進」を2つ入れて、P1を3回呼びましょう。';

  @override
  String get levelTitleStarter008 => '2本の通り';

  @override
  String get levelLineStarter008 => '同じ2命令の手順を、曲がる前と後の両方で使い回しましょう。';

  @override
  String get levelTitleStarter009 => '街区をひとまわり';

  @override
  String get levelLineStarter009 => '使い回せる区間が1つあれば、荷物を街区の3辺ぶん運べます。';

  @override
  String get levelTitleStarter010 => '階段のぼり';

  @override
  String get levelLineStarter010 => '終わったときに最初と同じ向きになる4命令の手順を見つけて、3回使い回しましょう。';

  @override
  String get levelTitleStarter011 => '同じ長さの通路';

  @override
  String get levelLineStarter011 =>
      '開いている通路はどれも同じ長さです。曲がり角をまたいで、1つの手順を使い回しましょう。';

  @override
  String get levelTitleStarter012 => '折り返しの道';

  @override
  String get levelLineStarter012 => '長い通路はどれも2マスです。折り返しを通るルートを、短くまとめましょう。';

  @override
  String get levelTitleStarter013 => '角から角へ';

  @override
  String get levelLineStarter013 => '1つの角を曲がれる手順は、どの角でもそのまま使えます。';
}
