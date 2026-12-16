// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Courier Bot';

  @override
  String get appTagline => 'Запрограммируйте робота. Доставьте посылку.';

  @override
  String get offlineFooter =>
      'Прогресс сохраняется на этом устройстве. Игра работает без интернета.';

  @override
  String get language => 'Язык';

  @override
  String progressCount(int done, int total) {
    return '⁦$done / $total⁩';
  }

  @override
  String get tagSolved => 'Пройден';

  @override
  String get tagNotSolved => 'Не пройден';

  @override
  String tagSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ячейки',
      many: '$count ячеек',
      few: '$count ячейки',
      one: '$count ячейка',
    );
    return '$_temp0';
  }

  @override
  String tagProcedure(int count) {
    return 'P1 ×$count';
  }

  @override
  String get opensTomorrow => 'Откроется завтра';

  @override
  String opensInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Откроется через $days дня',
      many: 'Откроется через $days дней',
      few: 'Откроется через $days дня',
      one: 'Откроется через $days день',
    );
    return '$_temp0';
  }

  @override
  String levelCardSolved(int number, String title) {
    return 'Уровень $number, $title. Пройден.';
  }

  @override
  String levelCardNotSolved(int number, String title) {
    return 'Уровень $number, $title. Не пройден.';
  }

  @override
  String levelCardLocked(int number, String title, String opens) {
    return 'Уровень $number, $title. Закрыт. $opens.';
  }

  @override
  String get consentTitle => 'Поможете найти непонятные уровни?';

  @override
  String get consentBody =>
      'Игра хотела бы отправлять немного анонимной статистики: какие уровни начаты, пройдены или провалены и сколько из них открыто. Она помогает находить непонятные уровни. По ней нельзя узнать, кто вы, и без вашего разрешения ничего не отправляется.';

  @override
  String get consentAllow => 'Разрешить';

  @override
  String get consentDecline => 'Нет, спасибо';

  @override
  String get about => 'Об игре';

  @override
  String aboutVersion(String version) {
    return 'Версия $version';
  }

  @override
  String get aboutPrivacy => 'Конфиденциальность';

  @override
  String get aboutPrivacyCounts =>
      'Игра отправляет немного анонимной статистики, чтобы находить непонятные уровни.';

  @override
  String get aboutCountsOn => 'Анонимная статистика: вкл.';

  @override
  String get aboutCountsOff => 'Анонимная статистика: выкл.';

  @override
  String get aboutCountsOffDetail =>
      'Игра ничего не отправляет. Включите, чтобы отправлять немного анонимной статистики, которая помогает находить непонятные уровни.';

  @override
  String get aboutContact => 'Вопросы, проблемы или идеи';

  @override
  String get aboutLicences => 'Лицензии';

  @override
  String aboutPublisher(String publisher) {
    return 'Издатель: ⁨$publisher⁩';
  }

  @override
  String get aboutOpensNewTab => 'Откроется в новой вкладке.';

  @override
  String get aboutOpensMail => 'Откроется ваше почтовое приложение.';

  @override
  String get backToList => 'Назад к списку уровней';

  @override
  String levelOfCount(int number, int count) {
    return 'Уровень $number из $count';
  }

  @override
  String get sectionMainShort => 'ОСНОВНАЯ';

  @override
  String get sectionMain => 'Основная';

  @override
  String get sectionProcedure1 => 'Процедура 1';

  @override
  String slotOfSection(int index, String section) {
    return 'Ячейка $index, $section';
  }

  @override
  String slotWithCommand(int index, String command) {
    return 'Ячейка $index, $command';
  }

  @override
  String slotStoppedHere(String command) {
    return '$command — здесь остановилось';
  }

  @override
  String slotEmpty(int index) {
    return 'Ячейка $index, пусто';
  }

  @override
  String slotEmptyTooltip(int index) {
    return 'Пустая ячейка $index';
  }

  @override
  String slotRunningNow(String slot) {
    return '$slot, выполняется сейчас';
  }

  @override
  String slotFailedHere(String slot) {
    return '$slot, здесь сбой';
  }

  @override
  String get replaceWith => 'Заменить на';

  @override
  String get insertBefore => 'Вставить перед';

  @override
  String get insertAfter => 'Вставить после';

  @override
  String get deleteThisCommand => 'Удалить эту команду';

  @override
  String sectionFull(String section) {
    return '$section заполнена — измените ячейку или освободите одну.';
  }

  @override
  String get callP1Explainer =>
      '«Вызвать P1» каждый раз выполняет всю строку P1.';

  @override
  String programSlotsUsed(String section, int used, int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      limit,
      locale: localeName,
      other: 'занято $used из $limit ячейки',
      many: 'занято $used из $limit ячеек',
      few: 'занято $used из $limit ячеек',
      one: 'занято $used из $limit ячейки',
    );
    return '$section: $_temp0';
  }

  @override
  String addCommand(String command) {
    return 'Добавить: $command';
  }

  @override
  String clearSection(String section) {
    return 'Очистить: $section';
  }

  @override
  String objective(String instruction) {
    return 'Задача: $instruction';
  }

  @override
  String get hintHidden => 'Подсказка скрыта. Нажмите, чтобы прочитать.';

  @override
  String get hint => 'Подсказка';

  @override
  String get stuckSemantics => 'Застряли? Ниже есть подсказка.';

  @override
  String get stuckText => 'Застряли? Для этого уровня есть подсказка.';

  @override
  String get deliveryComplete => 'Доставлено';

  @override
  String deliveryCompleteSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Доставлено. $count команды — это самая короткая программа.',
      many: 'Доставлено. $count команд — это самая короткая программа.',
      few: 'Доставлено. $count команды — это самая короткая программа.',
      one: 'Доставлено. $count команда — это самая короткая программа.',
    );
    return '$_temp0';
  }

  @override
  String completionShortest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count команды — короче не бывает.',
      many: '$count команд — короче не бывает.',
      few: '$count команды — короче не бывает.',
      one: '$count команда — короче не бывает.',
    );
    return '$_temp0';
  }

  @override
  String get savingProgress => 'Сохранение…';

  @override
  String get saveFailed => 'Не удалось сохранить прогресс на этом устройстве.';

  @override
  String get reviewInvite =>
      'Нравится Courier Bot? Ваша оценка поможет другим игрокам найти игру.';

  @override
  String get reviewInviteRate => 'Оценить';

  @override
  String get reviewInviteRateHint =>
      'Откроет страницу игры в магазине в новой вкладке.';

  @override
  String get reviewInviteDismiss => 'Нет, спасибо';

  @override
  String get run => 'Запуск';

  @override
  String get runAgain => 'Ещё раз';

  @override
  String get resume => 'Продолжить';

  @override
  String get stop => 'Стоп';

  @override
  String get next => 'Далее';

  @override
  String get done => 'Готово';

  @override
  String get stepBack => 'На одну команду назад';

  @override
  String get stepForward => 'На одну команду вперёд';

  @override
  String playbackSpeed(String speed) {
    return 'Скорость: $speed';
  }

  @override
  String playbackSpeedTap(String speed) {
    return 'Скорость $speed, нажмите, чтобы изменить';
  }

  @override
  String get speedSlow => 'Медленно';

  @override
  String get speedNormal => 'Обычно';

  @override
  String get speedFast => 'Быстро';

  @override
  String get commandForward => 'Вперёд';

  @override
  String get commandLeft => 'Влево';

  @override
  String get commandRight => 'Вправо';

  @override
  String get commandAction => 'Взять / Положить';

  @override
  String get commandProcedure1 => 'Вызвать P1';

  @override
  String get statusDemo =>
      'Посмотрите одну доставку. Коснитесь экрана, чтобы взять управление.';

  @override
  String get statusRunning => 'Выполняется…';

  @override
  String get statusPausedStopped =>
      'Пауза. Пройдите по шагам, измените программу или запустите снова.';

  @override
  String get statusNeedsProcedure =>
      'Добавьте хотя бы одну команду в Процедуру 1.';

  @override
  String statusPausedOnStep(int step, int total) {
    return 'Пауза на шаге $step из $total.';
  }

  @override
  String get statusEmpty => 'Нажмите команду внизу, чтобы начать программу.';

  @override
  String get statusReady => 'Нажмите «Запуск», чтобы выполнить программу.';

  @override
  String get outcomeCompleted => 'Посылка доставлена!';

  @override
  String get outcomeBlocked => 'Путь закрыт: впереди стена или край поля.';

  @override
  String get outcomeInvalidAction =>
      'На этой клетке нечего взять и некуда положить.';

  @override
  String get outcomeObjectiveNotMet =>
      'Программа закончилась, а посылка не доставлена.';

  @override
  String get outcomeCarriedInLoop =>
      'Робота возило по кругу, и он так и не остановился.';

  @override
  String get levelTitleStarter014 => 'Всё, что есть';

  @override
  String get levelLineStarter014 =>
      'Один и тот же блок из четырёх шагов проходит три отрезка — поворачивайте между вызовами, чтобы нацелить его.';

  @override
  String get levelTitleStarter015 => 'Скользкий пол';

  @override
  String get levelLineStarter015 =>
      'Светлые плиты — лёд. Заедете на них — робот поедет дальше, пока лёд не кончится.';

  @override
  String get levelTitleStarter016 => 'Остановиться вовремя';

  @override
  String get levelLineStarter016 =>
      'Скольжение кончается там, где кончается лёд, или у стены. Рассчитайте, где вы окажетесь.';

  @override
  String get levelTitleStarter017 => 'Два направления';

  @override
  String get levelLineStarter017 =>
      'Лёд сохраняет то направление, с которым вы на него въехали. Одно поле — вниз, другое — поперёк.';

  @override
  String get levelTitleStarter018 => 'Выберите полосу';

  @override
  String get levelLineStarter018 =>
      'Две полосы льда рядом. Только одна из них приведёт робота куда нужно.';

  @override
  String get levelTitleStarter019 => 'Круг по катку';

  @override
  String get levelLineStarter019 =>
      'Одно скольжение и один поворот — весь круг. Лёд делает каждый отрезок разной длины.';

  @override
  String get levelTitleStarter020 => 'Зигзаг по льду';

  @override
  String get levelLineStarter020 =>
      'Найдите шаг, который пересекает одно поле и выставляет вас на следующее, и повторите его.';

  @override
  String get levelTitleStarter021 => 'Длинный каток';

  @override
  String get levelLineStarter021 =>
      'Три круга обходят двор. Вернуться оттуда домой — ещё одна команда.';

  @override
  String get levelTitleStarter022 => 'Не та полоса';

  @override
  String get levelLineStarter022 =>
      'Одно из этих полей ссаживает вас там, где нужно. Другое — нет.';

  @override
  String get levelTitleStarter023 => 'Тормозной путь';

  @override
  String get levelLineStarter023 =>
      'Скольжение кончается у стены. Выберите, у какой.';

  @override
  String get levelTitleStarter024 => 'Каток и снова';

  @override
  String get levelLineStarter024 =>
      'Один шаг, который пересекает поле и выставляет вас на следующее.';

  @override
  String get levelTitleStarter025 => 'Транспортёр';

  @override
  String get levelLineStarter025 =>
      'Транспортёр везёт робота по-своему. Он его не разворачивает: робот едет так, как заехал.';

  @override
  String get levelTitleStarter026 => 'Поворот транспортёра';

  @override
  String get levelLineStarter026 =>
      'Транспортёры умеют поворачивать. Робот — нет: его ссаживают в конце ровно тем боком, каким он заехал.';

  @override
  String get levelTitleStarter027 => 'Депо';

  @override
  String get levelLineStarter027 =>
      'Лёд с двух сторон, транспортёр с третьей — и один шаг, подходящий ко всем трём.';

  @override
  String get levelTitleStarter028 => 'Длинная сторона';

  @override
  String get levelLineStarter028 =>
      'Транспортёр идёт вдоль одной стороны двора. Пройти её пешком дороже, чем у вас есть команд.';

  @override
  String get levelTitleStarter029 => 'Развилка';

  @override
  String get levelLineStarter029 =>
      'Отсюда уходят два транспортёра. Заедьте нужным боком — и в конце поворот не понадобится.';

  @override
  String get levelTitleStarter030 => 'Бесплатный проезд';

  @override
  String get levelLineStarter030 =>
      'Одна сторона двора — транспортёр. Повторяемый шаг должен покрыть только остальные.';

  @override
  String get levelTitleStarter031 => 'Две ступени';

  @override
  String get levelLineStarter031 =>
      'Один транспортёр подаёт на другой. Заедьте в нужном месте — и оба сработают на вас.';

  @override
  String get levelTitleStarter032 => 'Передача';

  @override
  String get levelLineStarter032 =>
      'Скольжение кончается на транспортёре, и вы заезжаете боком. Так боком и сойдёте.';

  @override
  String get levelTitleStarter033 => 'Переправа';

  @override
  String get levelLineStarter033 =>
      'Стена пересекает двор во всю ширину. Транспортёр — единственный путь через неё.';

  @override
  String get levelTitleStarter034 => 'Перестановка во дворе';

  @override
  String get levelLineStarter034 =>
      'Транспортёр вдоль одной стороны, каток вдоль другой — и один шаг, подходящий к обоим.';

  @override
  String get levelTitleStarter035 => 'Хлоп';

  @override
  String get levelLineStarter035 =>
      'Шарик — не стена. Ткнитесь в него, он лопнет, и следующий шаг пройдёт насквозь.';

  @override
  String get levelTitleStarter036 => 'С той стороны';

  @override
  String get levelLineStarter036 =>
      'Лопнуть его — только полдела. Площадка не в этом коридоре.';

  @override
  String get levelTitleStarter037 => 'Два шарика';

  @override
  String get levelLineStarter037 =>
      'Каждый стоит одну команду ещё до того, как начнёт стоить расстояние.';

  @override
  String get levelTitleStarter038 => 'Лопнуть со льда';

  @override
  String get levelLineStarter038 =>
      'Лёд несёт робота на шарик и отбрасывает назад. Хватит одного раза.';

  @override
  String get levelTitleStarter039 => 'Погрузочная';

  @override
  String get levelLineStarter039 =>
      'С той стороны есть транспортёр. И он идёт вам по пути.';

  @override
  String get levelTitleStarter040 => 'Хлоп, хлоп';

  @override
  String get levelLineStarter040 =>
      'Ткнуться, пройти. Те же две команды открывают любой из шариков.';

  @override
  String get levelTitleStarter041 => 'Вокруг и насквозь';

  @override
  String get levelLineStarter041 =>
      'Два шарика, угол между ними и шаг, который покрывает лишь часть пути.';

  @override
  String get levelTitleStarter042 => 'Через двор';

  @override
  String get levelLineStarter042 =>
      'Между роботом и площадкой лёд, транспортёр и шарик.';

  @override
  String get levelTitleStarter043 => 'Тормоз';

  @override
  String get levelLineStarter043 =>
      'Транспортёр кончается там, где шарик. Это его единственный тормоз, и он срабатывает один раз.';

  @override
  String get levelTitleStarter044 => 'Дважды подряд';

  @override
  String get levelLineStarter044 =>
      'Повернуть, лопнуть, ехать. Те же три команды проходят здесь одну клетку, а по льду — пять.';

  @override
  String get levelTitleStarter045 => 'Поворотный стол';

  @override
  String get levelLineStarter045 =>
      'Стол в конце полосы разворачивает робота при въезде. Своего поворота не тратьте.';

  @override
  String get levelTitleStarter046 => 'Один поворот остаётся вам';

  @override
  String get levelLineStarter046 =>
      'Повернуть самому стоит команду. Второй угол стол делает бесплатно.';

  @override
  String get levelTitleStarter047 => 'Зиг, потом заг';

  @override
  String get levelLineStarter047 =>
      'Один стол поворачивает направо, следующий — налево, так что вся змейка идёт вперёд.';

  @override
  String get levelTitleStarter048 => 'Один стол дважды';

  @override
  String get levelLineStarter048 =>
      'Через этот стол — единственный вход в середину и выход из неё, и он разворачивает с любым направлением.';

  @override
  String get levelTitleStarter049 => 'Скольжение с поворотом';

  @override
  String get levelLineStarter049 =>
      'Лёд сохраняет направление, с которым вы заехали. Развернёт только тот каток, что кончается на столе.';

  @override
  String get levelTitleStarter050 => 'По кольцу';

  @override
  String get levelLineStarter050 =>
      'Угловые столы отдают блок развёрнутым, поэтому одно и то же тело идёт по новой стороне на каждом вызове.';

  @override
  String get levelTitleStarter001 => 'Первая доставка';

  @override
  String get levelLineStarter001 =>
      'Доедьте до оранжевой посылки. «Взять / Положить» подбирает её и выгружает на зелёной площадке.';

  @override
  String get levelTitleStarter002 => 'За угол';

  @override
  String get levelLineStarter002 =>
      'Возьмите оранжевую посылку. Поверните направо на углу и положите её на зелёной площадке.';

  @override
  String get levelTitleStarter003 => 'Длинный путь';

  @override
  String get levelLineStarter003 =>
      'Каждый поворот — это команда. Самый короткий на вид маршрут не всегда самая короткая программа.';

  @override
  String get levelTitleStarter004 => 'Считайте команды';

  @override
  String get levelLineStarter004 =>
      'Команд помещается немного. Тратьте их там, где они дают больше всего.';

  @override
  String get levelTitleStarter005 => 'В обход';

  @override
  String get levelLineStarter005 =>
      'Прямой путь перекрыт. Поворотами проведите посылку вокруг стены.';

  @override
  String get levelTitleStarter006 => 'Две двери';

  @override
  String get levelLineStarter006 =>
      'В стене два прохода, но по пути вам только один из них.';

  @override
  String get levelTitleStarter007 => 'Маршрут заново';

  @override
  String get levelLineStarter007 =>
      'В основной строке всего 5 ячеек. Положите два «Вперёд» в Процедуру 1 и вызовите P1 трижды.';

  @override
  String get levelTitleStarter008 => 'Две улицы';

  @override
  String get levelLineStarter008 =>
      'Используйте одну и ту же процедуру из двух шагов до поворота и после него.';

  @override
  String get levelTitleStarter009 => 'Вокруг квартала';

  @override
  String get levelLineStarter009 =>
      'Один повторяемый отрезок проведёт посылку по трём сторонам квартала.';

  @override
  String get levelTitleStarter010 => 'Ступенька';

  @override
  String get levelLineStarter010 =>
      'Найдите шаг из четырёх команд, который заканчивается тем же направлением, и повторите его трижды.';

  @override
  String get levelTitleStarter011 => 'Равные коридоры';

  @override
  String get levelLineStarter011 =>
      'Все открытые коридоры одной длины. Проведите одну процедуру через повороты.';

  @override
  String get levelTitleStarter012 => 'Змейка';

  @override
  String get levelLineStarter012 =>
      'Каждый длинный коридор — это две клетки. Сожмите маршрут по змейке.';

  @override
  String get levelTitleStarter013 => 'Из угла в угол';

  @override
  String get levelLineStarter013 =>
      'Шаг, который проводит вас за один угол, проведёт и за все остальные.';
}
