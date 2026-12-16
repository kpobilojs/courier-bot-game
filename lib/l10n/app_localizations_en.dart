// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Courier Bot';

  @override
  String get appTagline => 'Program the robot. Deliver the parcel.';

  @override
  String get offlineFooter =>
      'Progress is saved on this device. The game works offline.';

  @override
  String get language => 'Language';

  @override
  String progressCount(int done, int total) {
    return '⁦$done / $total⁩';
  }

  @override
  String get tagSolved => 'Solved';

  @override
  String get tagNotSolved => 'Not solved';

  @override
  String tagSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count slots',
      one: '$count slot',
    );
    return '$_temp0';
  }

  @override
  String tagProcedure(int count) {
    return 'P1 ×$count';
  }

  @override
  String get opensTomorrow => 'Opens tomorrow';

  @override
  String opensInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Opens in $days days',
      one: 'Opens in $days day',
    );
    return '$_temp0';
  }

  @override
  String levelCardSolved(int number, String title) {
    return 'Level $number, $title. Solved.';
  }

  @override
  String levelCardNotSolved(int number, String title) {
    return 'Level $number, $title. Not solved.';
  }

  @override
  String levelCardLocked(int number, String title, String opens) {
    return 'Level $number, $title. Locked. $opens.';
  }

  @override
  String get consentTitle => 'Help find the levels that are unclear?';

  @override
  String get consentBody =>
      'The game would like to send a few anonymous counts: which levels are started, finished or failed, and how many are open. They help find the levels that are unclear. Nothing in them says who you are, and nothing is sent unless you allow it.';

  @override
  String get consentAllow => 'Allow';

  @override
  String get consentDecline => 'No thanks';

  @override
  String get about => 'About';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutPrivacy => 'Privacy';

  @override
  String get aboutPrivacyCounts =>
      'The game sends a few anonymous counts to help find unclear levels.';

  @override
  String get aboutCountsOn => 'Anonymous counts: On';

  @override
  String get aboutCountsOff => 'Anonymous counts: Off';

  @override
  String get aboutCountsOffDetail =>
      'The game sends nothing. Turn this on to send a few anonymous counts that help find unclear levels.';

  @override
  String get aboutContact => 'Questions, problems or ideas';

  @override
  String get aboutLicences => 'Licenses';

  @override
  String aboutPublisher(String publisher) {
    return 'Published by ⁨$publisher⁩';
  }

  @override
  String get aboutOpensNewTab => 'Opens in a new tab.';

  @override
  String get aboutOpensMail => 'Opens your email app.';

  @override
  String get backToList => 'Back to the level list';

  @override
  String levelOfCount(int number, int count) {
    return 'Level $number of $count';
  }

  @override
  String get sectionMainShort => 'MAIN';

  @override
  String get sectionMain => 'Main';

  @override
  String get sectionProcedure1 => 'Procedure 1';

  @override
  String slotOfSection(int index, String section) {
    return 'Slot $index of $section';
  }

  @override
  String slotWithCommand(int index, String command) {
    return 'Slot $index, $command';
  }

  @override
  String slotStoppedHere(String command) {
    return '$command — stopped here';
  }

  @override
  String slotEmpty(int index) {
    return 'Slot $index, empty';
  }

  @override
  String slotEmptyTooltip(int index) {
    return 'Empty slot $index';
  }

  @override
  String slotRunningNow(String slot) {
    return '$slot, running now';
  }

  @override
  String slotFailedHere(String slot) {
    return '$slot, failed here';
  }

  @override
  String get replaceWith => 'Replace with';

  @override
  String get insertBefore => 'Insert before';

  @override
  String get insertAfter => 'Insert after';

  @override
  String get deleteThisCommand => 'Delete this command';

  @override
  String sectionFull(String section) {
    return '$section is full — edit a slot or free one up.';
  }

  @override
  String get callP1Explainer => 'Call P1 runs the whole P1 row, every time.';

  @override
  String programSlotsUsed(String section, int used, int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      limit,
      locale: localeName,
      other: '$used of $limit slots used',
      one: '$used of $limit slot used',
    );
    return '$section: $_temp0';
  }

  @override
  String addCommand(String command) {
    return 'Add $command';
  }

  @override
  String clearSection(String section) {
    return 'Clear $section';
  }

  @override
  String objective(String instruction) {
    return 'Objective: $instruction';
  }

  @override
  String get hintHidden => 'Hint, hidden. Activate to read it.';

  @override
  String get hint => 'Hint';

  @override
  String get stuckSemantics => 'Stuck? A hint is available below.';

  @override
  String get stuckText => 'Stuck? There is a hint for this level.';

  @override
  String get deliveryComplete => 'Delivery complete';

  @override
  String deliveryCompleteSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Delivery complete. $count commands, which is the shortest possible.',
      one: 'Delivery complete. $count command, which is the shortest possible.',
    );
    return '$_temp0';
  }

  @override
  String completionShortest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count commands — the shortest there is.',
      one: '$count command — the shortest there is.',
    );
    return '$_temp0';
  }

  @override
  String get savingProgress => 'Saving progress…';

  @override
  String get saveFailed => 'Progress could not be saved on this device.';

  @override
  String get reviewInvite =>
      'Enjoying Courier Bot? A rating helps other players find it.';

  @override
  String get reviewInviteRate => 'Rate it';

  @override
  String get reviewInviteRateHint => 'Opens the store page in a new tab.';

  @override
  String get reviewInviteDismiss => 'No thanks';

  @override
  String get run => 'Run';

  @override
  String get runAgain => 'Run again';

  @override
  String get resume => 'Resume';

  @override
  String get stop => 'Stop';

  @override
  String get next => 'Next';

  @override
  String get done => 'Done';

  @override
  String get stepBack => 'Step back one instruction';

  @override
  String get stepForward => 'Step forward one instruction';

  @override
  String playbackSpeed(String speed) {
    return 'Playback speed: $speed';
  }

  @override
  String playbackSpeedTap(String speed) {
    return 'Playback speed $speed, tap to change';
  }

  @override
  String get speedSlow => 'Slow';

  @override
  String get speedNormal => 'Normal';

  @override
  String get speedFast => 'Fast';

  @override
  String get commandForward => 'Forward';

  @override
  String get commandLeft => 'Left';

  @override
  String get commandRight => 'Right';

  @override
  String get commandAction => 'Pick / Drop';

  @override
  String get commandProcedure1 => 'Call P1';

  @override
  String get statusDemo => 'Watch one delivery. Touch anything to take over.';

  @override
  String get statusRunning => 'Running…';

  @override
  String get statusPausedStopped =>
      'Paused. Step through it, edit it, or run it again.';

  @override
  String get statusNeedsProcedure => 'Add at least one command to Procedure 1.';

  @override
  String statusPausedOnStep(int step, int total) {
    return 'Paused on step $step of $total.';
  }

  @override
  String get statusEmpty => 'Tap a command below to start the program.';

  @override
  String get statusReady => 'Press Run to execute the program.';

  @override
  String get outcomeCompleted => 'Delivery complete!';

  @override
  String get outcomeBlocked => 'Blocked: a wall or the board edge is ahead.';

  @override
  String get outcomeInvalidAction =>
      'Nothing to pick up or drop off on this tile.';

  @override
  String get outcomeObjectiveNotMet =>
      'The program ended before the parcel was delivered.';

  @override
  String get outcomeCarriedInLoop =>
      'The robot was carried in a loop and never set down.';

  @override
  String get levelTitleStarter014 => 'Everything you have';

  @override
  String get levelLineStarter014 =>
      'The same four-step block does three of the legs — turn between the calls to aim it.';

  @override
  String get levelTitleStarter015 => 'Slick floor';

  @override
  String get levelLineStarter015 =>
      'The pale tiles are ice. Step onto them and the robot keeps going until the ice runs out.';

  @override
  String get levelTitleStarter016 => 'Stop short';

  @override
  String get levelLineStarter016 =>
      'A slide only ends where the ice does, or where a wall does. Plan for where you land.';

  @override
  String get levelTitleStarter017 => 'Two directions';

  @override
  String get levelLineStarter017 =>
      'Ice keeps whatever direction you brought to it. Use one field going down and one going across.';

  @override
  String get levelTitleStarter018 => 'Pick your side';

  @override
  String get levelLineStarter018 =>
      'Two lanes of ice, running side by side. Only one of them puts the robot where it needs to be.';

  @override
  String get levelTitleStarter019 => 'Round the rink';

  @override
  String get levelLineStarter019 =>
      'One slide and one turn is the whole lap. The ice makes each leg a different length.';

  @override
  String get levelTitleStarter020 => 'Zigzag ice';

  @override
  String get levelLineStarter020 =>
      'Find the step that crosses one patch and lines up for the next, then reuse it.';

  @override
  String get levelTitleStarter021 => 'The long rink';

  @override
  String get levelLineStarter021 =>
      'Three laps get you round the yard. Getting home from there is one command more.';

  @override
  String get levelTitleStarter022 => 'Wrong lane';

  @override
  String get levelLineStarter022 =>
      'One of these fields sets you down where you want to be. The other does not.';

  @override
  String get levelTitleStarter023 => 'Braking distance';

  @override
  String get levelLineStarter023 =>
      'The wall is where the slide ends. Choose which wall.';

  @override
  String get levelTitleStarter024 => 'Rink and repeat';

  @override
  String get levelLineStarter024 =>
      'One step that crosses a field and lines up for the next.';

  @override
  String get levelTitleStarter025 => 'Belt drive';

  @override
  String get levelLineStarter025 =>
      'A conveyor carries the robot its own way. It does not turn it: the robot rides facing however it stepped on.';

  @override
  String get levelTitleStarter026 => 'Corner belt';

  @override
  String get levelLineStarter026 =>
      'Belts can turn. The robot does not: it is put down at the far end facing exactly the way it stepped on.';

  @override
  String get levelTitleStarter027 => 'The depot';

  @override
  String get levelLineStarter027 =>
      'Ice on two sides, a belt down the third, and one step that fits all three.';

  @override
  String get levelTitleStarter028 => 'The long side';

  @override
  String get levelLineStarter028 =>
      'The belt runs one side of the yard. Walking that side costs more than you have.';

  @override
  String get levelTitleStarter029 => 'Junction';

  @override
  String get levelLineStarter029 =>
      'Two belts leave from here. Step on facing the right way and you need no turn at the far end.';

  @override
  String get levelTitleStarter030 => 'Free ride';

  @override
  String get levelLineStarter030 =>
      'One side of the yard is a belt. The step you repeat only has to cover the others.';

  @override
  String get levelTitleStarter031 => 'Two stages';

  @override
  String get levelLineStarter031 =>
      'One belt feeds the next. Step on at the right place and both work for you.';

  @override
  String get levelTitleStarter032 => 'Handover';

  @override
  String get levelLineStarter032 =>
      'The slide ends on the belt, and you board it sideways. You come off still facing that way.';

  @override
  String get levelTitleStarter033 => 'The crossing';

  @override
  String get levelLineStarter033 =>
      'The wall runs the width of the yard. The belt is the only way over.';

  @override
  String get levelTitleStarter034 => 'Yard shift';

  @override
  String get levelLineStarter034 =>
      'A belt down one side, a rink along another, and one step that fits both.';

  @override
  String get levelTitleStarter035 => 'Pop';

  @override
  String get levelLineStarter035 =>
      'The balloon is not a wall. Bump into it and it bursts; the next step goes through.';

  @override
  String get levelTitleStarter036 => 'Round the back';

  @override
  String get levelLineStarter036 =>
      'Bursting it is only half of it. The dock is off the corridor.';

  @override
  String get levelTitleStarter037 => 'Two balloons';

  @override
  String get levelLineStarter037 =>
      'Each one costs a command before it costs any distance.';

  @override
  String get levelTitleStarter038 => 'Burst the ice';

  @override
  String get levelLineStarter038 =>
      'Ice carries the robot to the balloon and throws it back. It only has to happen once.';

  @override
  String get levelTitleStarter039 => 'Loading bay';

  @override
  String get levelLineStarter039 =>
      'There is a belt on the other side. It is going your way.';

  @override
  String get levelTitleStarter040 => 'Pop, pop';

  @override
  String get levelLineStarter040 =>
      'Bump, through. The same two commands open either balloon.';

  @override
  String get levelTitleStarter041 => 'Around and through';

  @override
  String get levelLineStarter041 =>
      'Two balloons, a corner between them, and a step that only covers part of the way.';

  @override
  String get levelTitleStarter042 => 'Through the yard';

  @override
  String get levelLineStarter042 =>
      'Ice, a belt and a balloon between the robot and the dock.';

  @override
  String get levelTitleStarter043 => 'The brake';

  @override
  String get levelLineStarter043 =>
      'The belt stops where the balloon is. That is the only brake it has, and it works once.';

  @override
  String get levelTitleStarter044 => 'Twice in a row';

  @override
  String get levelLineStarter044 =>
      'Turn, burst, go. The same three commands cover one square here and five down the ice.';

  @override
  String get levelTitleStarter045 => 'The turning plate';

  @override
  String get levelLineStarter045 =>
      'The plate at the end of the lane turns the robot as it arrives. Spend no turn of your own.';

  @override
  String get levelTitleStarter046 => 'One turn you keep';

  @override
  String get levelLineStarter046 =>
      'Turning yourself costs a command. The plate does the second corner for nothing.';

  @override
  String get levelTitleStarter047 => 'Zig, then zag';

  @override
  String get levelLineStarter047 =>
      'One plate turns right and the next turns left, so the whole weave is forwards.';

  @override
  String get levelTitleStarter048 => 'The same plate twice';

  @override
  String get levelLineStarter048 =>
      'One plate is the only way in and out of the middle, and it turns whatever facing you bring it.';

  @override
  String get levelTitleStarter049 => 'The slide turns';

  @override
  String get levelLineStarter049 =>
      'Ice keeps the facing you brought it. Only the rink that ends on a plate turns you.';

  @override
  String get levelTitleStarter050 => 'Round the ring';

  @override
  String get levelLineStarter050 =>
      'The corner plates hand the block back rotated, so one body walks a different side each call.';

  @override
  String get levelTitleStarter001 => 'First delivery';

  @override
  String get levelLineStarter001 =>
      'Move to the orange parcel. Pick / Drop collects it and unloads it at the green delivery point.';

  @override
  String get levelTitleStarter002 => 'Turn the corner';

  @override
  String get levelLineStarter002 =>
      'Pick up the orange parcel. Turn right at the corner, then drop the parcel at the green delivery point.';

  @override
  String get levelTitleStarter003 => 'The long way';

  @override
  String get levelLineStarter003 =>
      'Every turn is a command. The route that looks shortest is not always the shortest program.';

  @override
  String get levelTitleStarter004 => 'Count them out';

  @override
  String get levelLineStarter004 =>
      'Only so many commands fit. Spend them where they take you furthest.';

  @override
  String get levelTitleStarter005 => 'Route around';

  @override
  String get levelLineStarter005 =>
      'The direct route is blocked. Use turns to guide the parcel around the wall.';

  @override
  String get levelTitleStarter006 => 'Two doors';

  @override
  String get levelLineStarter006 =>
      'Two gaps in the wall, and only one of them is on your way.';

  @override
  String get levelTitleStarter007 => 'Reusable route';

  @override
  String get levelLineStarter007 =>
      'Main has only 5 slots. Put two Forward commands in Procedure 1, then call P1 three times.';

  @override
  String get levelTitleStarter008 => 'Two streets';

  @override
  String get levelLineStarter008 =>
      'Reuse the same two-step procedure before and after the turn.';

  @override
  String get levelTitleStarter009 => 'Around the block';

  @override
  String get levelLineStarter009 =>
      'One reusable route segment can carry the parcel around three sides of the block.';

  @override
  String get levelTitleStarter010 => 'Stair step';

  @override
  String get levelLineStarter010 =>
      'Find a four-command step that ends facing the way it started, then reuse it three times.';

  @override
  String get levelTitleStarter011 => 'Equal corridors';

  @override
  String get levelLineStarter011 =>
      'Each open corridor has the same length. Reuse one procedure through the turns.';

  @override
  String get levelTitleStarter012 => 'Switchbacks';

  @override
  String get levelLineStarter012 =>
      'Every long corridor is two tiles. Compress the route through the switchbacks.';

  @override
  String get levelTitleStarter013 => 'Corner to corner';

  @override
  String get levelLineStarter013 =>
      'The step that gets you round one corner gets you round all of them.';
}
