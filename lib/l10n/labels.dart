import 'package:flutter/widgets.dart';

import '../game/application/game_session.dart';
import '../game/domain/command.dart';
import '../game/domain/level_definition.dart';
import '../game/domain/program.dart';
import 'app_localizations.dart';
import 'level_text.dart';

export 'app_localizations.dart' show AppLocalizations;

/// The words for things the game models as values.
///
/// A command, a program row, a playback speed and the console's state are all
/// facts about the game, and facts have no language. These give them one, at
/// the only layer that has a [BuildContext] to ask.
extension CourierText on AppLocalizations {
  String command(RobotCommand command) => switch (command) {
    RobotCommand.forward => commandForward,
    RobotCommand.left => commandLeft,
    RobotCommand.right => commandRight,
    RobotCommand.action => commandAction,
    RobotCommand.procedure1 => commandProcedure1,
  };

  String section(ProgramSection section) => switch (section) {
    ProgramSection.main => sectionMain,
    ProgramSection.procedure1 => sectionProcedure1,
  };

  String speed(PlaybackSpeed speed) => switch (speed) {
    PlaybackSpeed.slow => speedSlow,
    PlaybackSpeed.normal => speedNormal,
    PlaybackSpeed.fast => speedFast,
  };

  /// The console's state as a line of text.
  ///
  /// [step] and [total] are only read for [SessionStatus.pausedOnStep]; the
  /// caller has them anyway and passing them costs less than a second lookup.
  String status(SessionStatus status, {int step = 0, int total = 0}) =>
      switch (status) {
        SessionStatus.demonstrating => statusDemo,
        SessionStatus.running => statusRunning,
        SessionStatus.stopped => statusPausedStopped,
        SessionStatus.needsProcedure => statusNeedsProcedure,
        SessionStatus.pausedOnStep => statusPausedOnStep(step, total),
        SessionStatus.delivered => outcomeCompleted,
        SessionStatus.blocked => outcomeBlocked,
        SessionStatus.invalidAction => outcomeInvalidAction,
        SessionStatus.objectiveNotMet => outcomeObjectiveNotMet,
        SessionStatus.carriedInLoop => outcomeCarriedInLoop,
        SessionStatus.empty => statusEmpty,
        SessionStatus.ready => statusReady,
      };
}

/// Shorthand for the reader's language at a point in the tree.
AppLocalizations courierText(BuildContext context) =>
    AppLocalizations.of(context);

/// A level's name in the reader's language.
///
/// Falls back to the English in the level file, which is the source the ARB
/// was built from: a level authored since the last translation pass shows in
/// English rather than showing nothing.
String levelTitleOf(BuildContext context, LevelDefinition level) =>
    localisedLevelTitle(courierText(context), level.id) ?? level.title;

/// A level's line in the reader's language, with the same fallback.
String levelLineOf(BuildContext context, LevelDefinition level) =>
    localisedLevelLine(courierText(context), level.id) ?? level.instruction;
