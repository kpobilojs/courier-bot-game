import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_bn.dart';
import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_id.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_ur.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('bn'),
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('hi'),
    Locale('id'),
    Locale('ja'),
    Locale('pt'),
    Locale('ru'),
    Locale('ur'),
    Locale('zh'),
  ];

  /// The game's name. Not translated.
  ///
  /// In en, this message translates to:
  /// **'Courier Bot'**
  String get appTitle;

  /// One line under the game's name on the level list.
  ///
  /// In en, this message translates to:
  /// **'Program the robot. Deliver the parcel.'**
  String get appTagline;

  /// Footer under the level list.
  ///
  /// In en, this message translates to:
  /// **'Progress is saved on this device. The game works offline.'**
  String get offlineFooter;

  /// The globe on the level list, and the heading of the list of languages it opens. The languages themselves are named in their own scripts and are not translated.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Solved levels out of all of them.
  ///
  /// In en, this message translates to:
  /// **'⁦{done} / {total}⁩'**
  String progressCount(int done, int total);

  /// Badge on a level the player has finished.
  ///
  /// In en, this message translates to:
  /// **'Solved'**
  String get tagSolved;

  /// Badge on a level not yet finished.
  ///
  /// In en, this message translates to:
  /// **'Not solved'**
  String get tagNotSolved;

  /// Badge on a level card: how many commands the level's program may hold. Bundled levels have from 3 to 17.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} slot} other{{count} slots}}'**
  String tagSlots(int count);

  /// How many slots the reusable P1 routine has.
  ///
  /// In en, this message translates to:
  /// **'P1 ×{count}'**
  String tagProcedure(int count);

  /// A locked level that unlocks in a day.
  ///
  /// In en, this message translates to:
  /// **'Opens tomorrow'**
  String get opensTomorrow;

  /// A locked level that unlocks in more than one day; a level one day away says opensTomorrow instead. {days} is never 1 but can be 21 or more, so write every branch as a sentence a player could read.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{Opens in {days} day} other{Opens in {days} days}}'**
  String opensInDays(int days);

  /// Screen-reader label for a finished level.
  ///
  /// In en, this message translates to:
  /// **'Level {number}, {title}. Solved.'**
  String levelCardSolved(int number, String title);

  /// Screen-reader label for an unfinished level.
  ///
  /// In en, this message translates to:
  /// **'Level {number}, {title}. Not solved.'**
  String levelCardNotSolved(int number, String title);

  /// Screen-reader label for a locked level.
  ///
  /// In en, this message translates to:
  /// **'Level {number}, {title}. Locked. {opens}.'**
  String levelCardLocked(int number, String title, String opens);

  /// Heading of a card at the top of the level list, shown only by the Chrome extension, once, before it sends anything. It asks whether the game may send anonymous counts; the player answers Allow or No thanks. Warm and plain, a question between people, not legal language.
  ///
  /// In en, this message translates to:
  /// **'Help find the levels that are unclear?'**
  String get consentTitle;

  /// Under consentTitle. This is what the player agrees to, so every fact in it has to survive translation: what is sent (which level was started, finished or failed, and how many levels are open to the player), why (to find the levels that are hard to understand), that nothing in it identifies the player, and that nothing at all is sent unless they allow it. Say it so that only Allow starts the sending: not 'until you choose', which reads as if No thanks would start it too. Plain words; the Privacy link under it gives the detail.
  ///
  /// In en, this message translates to:
  /// **'The game would like to send a few anonymous counts: which levels are started, finished or failed, and how many are open. They help find the levels that are unclear. Nothing in them says who you are, and nothing is sent unless you allow it.'**
  String get consentBody;

  /// Button on the consent card: the game may send the anonymous counts. Drawn exactly like consentDecline, so neither answer is pushed.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get consentAllow;

  /// Button on the consent card: the game sends nothing. The card does not come back, and the player can change the answer on the About screen, so this must not promise to ask later ('Not now', 'Maybe later').
  ///
  /// In en, this message translates to:
  /// **'No thanks'**
  String get consentDecline;

  /// The i button beside the globe on the level list, and the name a screen reader gives the screen it opens: the game's version, its privacy page, an address to write to and the licences.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// Under the game's name on the About screen. The number is digits and dots, for example 0.1.0.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String aboutVersion(String version);

  /// Button: opens the game's privacy page.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get aboutPrivacy;

  /// Second line of the Privacy button on the About screen, and the in-game notice that the game reports: which level was started, finished or failed, and how many levels are open. Anonymous: nothing in them says who the player is. The point is finding levels that are hard to understand. Plain words, not legal language; the privacy page it sits on gives the detail. In the Chrome extension, which asks first, it is the line under aboutCountsOn instead, shown only while the player has the counts on.
  ///
  /// In en, this message translates to:
  /// **'The game sends a few anonymous counts to help find unclear levels.'**
  String get aboutPrivacyCounts;

  /// A row on the About screen of the Chrome extension that turns the anonymous counts on and off, while they are on; pressing it turns them off. The counts are the ones consentBody describes. The line under it is aboutPrivacyCounts.
  ///
  /// In en, this message translates to:
  /// **'Anonymous counts: On'**
  String get aboutCountsOn;

  /// The same row while the counts are off, including before the player has answered the consent card; pressing it turns them on. The line under it is aboutCountsOffDetail.
  ///
  /// In en, this message translates to:
  /// **'Anonymous counts: Off'**
  String get aboutCountsOff;

  /// Under aboutCountsOff: while the counts are off, no report of any kind leaves the device. The second sentence says what pressing the row starts, because the row is also a way to allow the counts, and a player may press it before ever reading the consent card: the same anonymous counts as aboutPrivacyCounts, for the same reason.
  ///
  /// In en, this message translates to:
  /// **'The game sends nothing. Turn this on to send a few anonymous counts that help find unclear levels.'**
  String get aboutCountsOffDetail;

  /// Button: opens the player's own email app with a message addressed to the developer. An invitation to write about anything, not a support desk: it promises no reply time.
  ///
  /// In en, this message translates to:
  /// **'Questions, problems or ideas'**
  String get aboutContact;

  /// Button: lists the open-source licences the game ships with, the fonts' among them. Opens Flutter's own page, titled "Licenses" in English, so spelled to match.
  ///
  /// In en, this message translates to:
  /// **'Licenses'**
  String get aboutLicences;

  /// Credit line at the foot of the About screen. {publisher} is the company's legal name and is never translated or transliterated.
  ///
  /// In en, this message translates to:
  /// **'Published by ⁨{publisher}⁩'**
  String aboutPublisher(String publisher);

  /// Screen-reader hint on Privacy, so nobody leaves the game without being told.
  ///
  /// In en, this message translates to:
  /// **'Opens in a new tab.'**
  String get aboutOpensNewTab;

  /// Screen-reader hint on the questions button. The game sends nothing itself.
  ///
  /// In en, this message translates to:
  /// **'Opens your email app.'**
  String get aboutOpensMail;

  /// Screen-reader label for the back arrow.
  ///
  /// In en, this message translates to:
  /// **'Back to the level list'**
  String get backToList;

  /// Position of the level being played.
  ///
  /// In en, this message translates to:
  /// **'Level {number} of {count}'**
  String levelOfCount(int number, int count);

  /// Heading of the main program row.
  ///
  /// In en, this message translates to:
  /// **'MAIN'**
  String get sectionMainShort;

  /// The main program row, in a sentence.
  ///
  /// In en, this message translates to:
  /// **'Main'**
  String get sectionMain;

  /// The reusable routine, in a sentence.
  ///
  /// In en, this message translates to:
  /// **'Procedure 1'**
  String get sectionProcedure1;

  /// Screen-reader label for one program slot.
  ///
  /// In en, this message translates to:
  /// **'Slot {index} of {section}'**
  String slotOfSection(int index, String section);

  /// Screen-reader label for a filled program slot.
  ///
  /// In en, this message translates to:
  /// **'Slot {index}, {command}'**
  String slotWithCommand(int index, String command);

  /// Tooltip on the command a failed run stopped at.
  ///
  /// In en, this message translates to:
  /// **'{command} — stopped here'**
  String slotStoppedHere(String command);

  /// Screen-reader label for an unfilled program slot.
  ///
  /// In en, this message translates to:
  /// **'Slot {index}, empty'**
  String slotEmpty(int index);

  /// Tooltip on an unfilled program slot.
  ///
  /// In en, this message translates to:
  /// **'Empty slot {index}'**
  String slotEmptyTooltip(int index);

  /// Screen-reader label for the slot being executed.
  ///
  /// In en, this message translates to:
  /// **'{slot}, running now'**
  String slotRunningNow(String slot);

  /// Screen-reader label for the slot a run stopped at.
  ///
  /// In en, this message translates to:
  /// **'{slot}, failed here'**
  String slotFailedHere(String slot);

  /// Menu heading: swap this slot's command.
  ///
  /// In en, this message translates to:
  /// **'Replace with'**
  String get replaceWith;

  /// Menu heading: add a command before this slot.
  ///
  /// In en, this message translates to:
  /// **'Insert before'**
  String get insertBefore;

  /// Menu heading: add a command after this slot.
  ///
  /// In en, this message translates to:
  /// **'Insert after'**
  String get insertAfter;

  /// Menu item.
  ///
  /// In en, this message translates to:
  /// **'Delete this command'**
  String get deleteThisCommand;

  /// Shown when the player adds to a full program row.
  ///
  /// In en, this message translates to:
  /// **'{section} is full — edit a slot or free one up.'**
  String sectionFull(String section);

  /// Explains the procedure command.
  ///
  /// In en, this message translates to:
  /// **'Call P1 runs the whole P1 row, every time.'**
  String get callP1Explainer;

  /// Screen-reader label for a program row: how many of its slots hold a command. {section} is the row's name in a sentence (Main, Procedure 1). The plural may turn on {used} or on {limit}, whichever the noun agrees with in the language.
  ///
  /// In en, this message translates to:
  /// **'{section}: {limit, plural, one{{used} of {limit} slot used} other{{used} of {limit} slots used}}'**
  String programSlotsUsed(String section, int used, int limit);

  /// Screen-reader label for a command key.
  ///
  /// In en, this message translates to:
  /// **'Add {command}'**
  String addCommand(String command);

  /// Tooltip on the erase key.
  ///
  /// In en, this message translates to:
  /// **'Clear {section}'**
  String clearSection(String section);

  /// Screen-reader label for the level's line.
  ///
  /// In en, this message translates to:
  /// **'Objective: {instruction}'**
  String objective(String instruction);

  /// Screen-reader label for the folded hint.
  ///
  /// In en, this message translates to:
  /// **'Hint, hidden. Activate to read it.'**
  String get hintHidden;

  /// Label on the folded hint panel.
  ///
  /// In en, this message translates to:
  /// **'Hint'**
  String get hint;

  /// Screen-reader nudge after several failed runs.
  ///
  /// In en, this message translates to:
  /// **'Stuck? A hint is available below.'**
  String get stuckSemantics;

  /// Nudge after several failed runs.
  ///
  /// In en, this message translates to:
  /// **'Stuck? There is a hint for this level.'**
  String get stuckText;

  /// Heading when the level is solved.
  ///
  /// In en, this message translates to:
  /// **'Delivery complete'**
  String get deliveryComplete;

  /// Screen-reader announcement when the level is solved: what deliveryComplete and completionShortest say on the screen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Delivery complete. {count} command, which is the shortest possible.} other{Delivery complete. {count} commands, which is the shortest possible.}}'**
  String deliveryCompleteSemantics(int count);

  /// Second line of the solved-level panel, under deliveryComplete. {count} is how many commands the solve used. A level has exactly as many slots as its shortest program, so every solve is the shortest one and this says so: a small boast, not a score. One line of a narrow panel on a phone, so short.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} command — the shortest there is.} other{{count} commands — the shortest there is.}}'**
  String completionShortest(int count);

  /// While the solve is being written.
  ///
  /// In en, this message translates to:
  /// **'Saving progress…'**
  String get savingProgress;

  /// When the solve could not be written.
  ///
  /// In en, this message translates to:
  /// **'Progress could not be saved on this device.'**
  String get saveFailed;

  /// Shown in the console under the line that says the parcel arrived, at most twice in the life of an install: after the player finishes level 29 and level 50. Short and warm, and no guilt: no 'please', no 'it only takes a second', nothing about the person who made the game. The game's name is not translated.
  ///
  /// In en, this message translates to:
  /// **'Enjoying Courier Bot? A rating helps other players find it.'**
  String get reviewInvite;

  /// Button: opens the game's store page in a new tab, where the player can leave a rating.
  ///
  /// In en, this message translates to:
  /// **'Rate it'**
  String get reviewInviteRate;

  /// Screen-reader hint on the rate button, so nobody leaves the game without being told.
  ///
  /// In en, this message translates to:
  /// **'Opens the store page in a new tab.'**
  String get reviewInviteRateHint;

  /// Button: closes the invitation. It is not asked again for this level, so this must not promise a later ('Not now', 'Maybe later').
  ///
  /// In en, this message translates to:
  /// **'No thanks'**
  String get reviewInviteDismiss;

  /// Starts the program.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get run;

  /// Starts a finished program over.
  ///
  /// In en, this message translates to:
  /// **'Run again'**
  String get runAgain;

  /// Continues a paused program.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// Halts a running program.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// Goes to the next level.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// Returns to the level list.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// Tooltip on the rewind key.
  ///
  /// In en, this message translates to:
  /// **'Step back one instruction'**
  String get stepBack;

  /// Tooltip on the step key.
  ///
  /// In en, this message translates to:
  /// **'Step forward one instruction'**
  String get stepForward;

  /// Tooltip on the speed key.
  ///
  /// In en, this message translates to:
  /// **'Playback speed: {speed}'**
  String playbackSpeed(String speed);

  /// Screen-reader label for the speed key.
  ///
  /// In en, this message translates to:
  /// **'Playback speed {speed}, tap to change'**
  String playbackSpeedTap(String speed);

  /// Playback speed.
  ///
  /// In en, this message translates to:
  /// **'Slow'**
  String get speedSlow;

  /// Playback speed.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get speedNormal;

  /// Playback speed.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get speedFast;

  /// Command: drive one square ahead.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get commandForward;

  /// Command: turn a quarter to the left.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get commandLeft;

  /// Command: turn a quarter to the right.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get commandRight;

  /// Command: take the parcel here, or leave it here. The single most important label in the game -- a player who cannot read it can move but cannot deliver.
  ///
  /// In en, this message translates to:
  /// **'Pick / Drop'**
  String get commandAction;

  /// Command: run the whole P1 row.
  ///
  /// In en, this message translates to:
  /// **'Call P1'**
  String get commandProcedure1;

  /// While the game demonstrates the level to a new player.
  ///
  /// In en, this message translates to:
  /// **'Watch one delivery. Touch anything to take over.'**
  String get statusDemo;

  /// While the program runs.
  ///
  /// In en, this message translates to:
  /// **'Running…'**
  String get statusRunning;

  /// After the player stops a run.
  ///
  /// In en, this message translates to:
  /// **'Paused. Step through it, edit it, or run it again.'**
  String get statusPausedStopped;

  /// The program calls P1 but P1 is empty.
  ///
  /// In en, this message translates to:
  /// **'Add at least one command to Procedure 1.'**
  String get statusNeedsProcedure;

  /// Stepping through a program by hand.
  ///
  /// In en, this message translates to:
  /// **'Paused on step {step} of {total}.'**
  String statusPausedOnStep(int step, int total);

  /// No commands written yet.
  ///
  /// In en, this message translates to:
  /// **'Tap a command below to start the program.'**
  String get statusEmpty;

  /// The program is written but not run.
  ///
  /// In en, this message translates to:
  /// **'Press Run to execute the program.'**
  String get statusReady;

  /// The run delivered the parcel.
  ///
  /// In en, this message translates to:
  /// **'Delivery complete!'**
  String get outcomeCompleted;

  /// The run drove into something.
  ///
  /// In en, this message translates to:
  /// **'Blocked: a wall or the board edge is ahead.'**
  String get outcomeBlocked;

  /// Pick / Drop was used on an empty square.
  ///
  /// In en, this message translates to:
  /// **'Nothing to pick up or drop off on this tile.'**
  String get outcomeInvalidAction;

  /// The run finished without delivering.
  ///
  /// In en, this message translates to:
  /// **'The program ended before the parcel was delivered.'**
  String get outcomeObjectiveNotMet;

  /// Belts fed the robot back into themselves.
  ///
  /// In en, this message translates to:
  /// **'The robot was carried in a loop and never set down.'**
  String get outcomeCarriedInLoop;

  /// Title of level starter-014.
  ///
  /// In en, this message translates to:
  /// **'Everything you have'**
  String get levelTitleStarter014;

  /// The line shown on level starter-014.
  ///
  /// In en, this message translates to:
  /// **'The same four-step block does three of the legs — turn between the calls to aim it.'**
  String get levelLineStarter014;

  /// Title of level starter-015.
  ///
  /// In en, this message translates to:
  /// **'Slick floor'**
  String get levelTitleStarter015;

  /// The line shown on level starter-015.
  ///
  /// In en, this message translates to:
  /// **'The pale tiles are ice. Step onto them and the robot keeps going until the ice runs out.'**
  String get levelLineStarter015;

  /// Title of level starter-016.
  ///
  /// In en, this message translates to:
  /// **'Stop short'**
  String get levelTitleStarter016;

  /// The line shown on level starter-016.
  ///
  /// In en, this message translates to:
  /// **'A slide only ends where the ice does, or where a wall does. Plan for where you land.'**
  String get levelLineStarter016;

  /// Title of level starter-017.
  ///
  /// In en, this message translates to:
  /// **'Two directions'**
  String get levelTitleStarter017;

  /// The line shown on level starter-017.
  ///
  /// In en, this message translates to:
  /// **'Ice keeps whatever direction you brought to it. Use one field going down and one going across.'**
  String get levelLineStarter017;

  /// Title of level starter-018.
  ///
  /// In en, this message translates to:
  /// **'Pick your side'**
  String get levelTitleStarter018;

  /// The line shown on level starter-018.
  ///
  /// In en, this message translates to:
  /// **'Two lanes of ice, running side by side. Only one of them puts the robot where it needs to be.'**
  String get levelLineStarter018;

  /// Title of level starter-019.
  ///
  /// In en, this message translates to:
  /// **'Round the rink'**
  String get levelTitleStarter019;

  /// The line shown on level starter-019.
  ///
  /// In en, this message translates to:
  /// **'One slide and one turn is the whole lap. The ice makes each leg a different length.'**
  String get levelLineStarter019;

  /// Title of level starter-020.
  ///
  /// In en, this message translates to:
  /// **'Zigzag ice'**
  String get levelTitleStarter020;

  /// The line shown on level starter-020.
  ///
  /// In en, this message translates to:
  /// **'Find the step that crosses one patch and lines up for the next, then reuse it.'**
  String get levelLineStarter020;

  /// Title of level starter-021.
  ///
  /// In en, this message translates to:
  /// **'The long rink'**
  String get levelTitleStarter021;

  /// The line shown on level starter-021.
  ///
  /// In en, this message translates to:
  /// **'Three laps get you round the yard. Getting home from there is one command more.'**
  String get levelLineStarter021;

  /// Title of level starter-022.
  ///
  /// In en, this message translates to:
  /// **'Wrong lane'**
  String get levelTitleStarter022;

  /// The line shown on level starter-022.
  ///
  /// In en, this message translates to:
  /// **'One of these fields sets you down where you want to be. The other does not.'**
  String get levelLineStarter022;

  /// Title of level starter-023.
  ///
  /// In en, this message translates to:
  /// **'Braking distance'**
  String get levelTitleStarter023;

  /// The line shown on level starter-023.
  ///
  /// In en, this message translates to:
  /// **'The wall is where the slide ends. Choose which wall.'**
  String get levelLineStarter023;

  /// Title of level starter-024.
  ///
  /// In en, this message translates to:
  /// **'Rink and repeat'**
  String get levelTitleStarter024;

  /// The line shown on level starter-024.
  ///
  /// In en, this message translates to:
  /// **'One step that crosses a field and lines up for the next.'**
  String get levelLineStarter024;

  /// Title of level starter-025.
  ///
  /// In en, this message translates to:
  /// **'Belt drive'**
  String get levelTitleStarter025;

  /// The line shown on level starter-025.
  ///
  /// In en, this message translates to:
  /// **'A conveyor carries the robot its own way. It does not turn it: the robot rides facing however it stepped on.'**
  String get levelLineStarter025;

  /// Title of level starter-026.
  ///
  /// In en, this message translates to:
  /// **'Corner belt'**
  String get levelTitleStarter026;

  /// The line shown on level starter-026.
  ///
  /// In en, this message translates to:
  /// **'Belts can turn. The robot does not: it is put down at the far end facing exactly the way it stepped on.'**
  String get levelLineStarter026;

  /// Title of level starter-027.
  ///
  /// In en, this message translates to:
  /// **'The depot'**
  String get levelTitleStarter027;

  /// The line shown on level starter-027.
  ///
  /// In en, this message translates to:
  /// **'Ice on two sides, a belt down the third, and one step that fits all three.'**
  String get levelLineStarter027;

  /// Title of level starter-028.
  ///
  /// In en, this message translates to:
  /// **'The long side'**
  String get levelTitleStarter028;

  /// The line shown on level starter-028.
  ///
  /// In en, this message translates to:
  /// **'The belt runs one side of the yard. Walking that side costs more than you have.'**
  String get levelLineStarter028;

  /// Title of level starter-029.
  ///
  /// In en, this message translates to:
  /// **'Junction'**
  String get levelTitleStarter029;

  /// The line shown on level starter-029.
  ///
  /// In en, this message translates to:
  /// **'Two belts leave from here. Step on facing the right way and you need no turn at the far end.'**
  String get levelLineStarter029;

  /// Title of level starter-030.
  ///
  /// In en, this message translates to:
  /// **'Free ride'**
  String get levelTitleStarter030;

  /// The line shown on level starter-030.
  ///
  /// In en, this message translates to:
  /// **'One side of the yard is a belt. The step you repeat only has to cover the others.'**
  String get levelLineStarter030;

  /// Title of level starter-031.
  ///
  /// In en, this message translates to:
  /// **'Two stages'**
  String get levelTitleStarter031;

  /// The line shown on level starter-031.
  ///
  /// In en, this message translates to:
  /// **'One belt feeds the next. Step on at the right place and both work for you.'**
  String get levelLineStarter031;

  /// Title of level starter-032.
  ///
  /// In en, this message translates to:
  /// **'Handover'**
  String get levelTitleStarter032;

  /// The line shown on level starter-032.
  ///
  /// In en, this message translates to:
  /// **'The slide ends on the belt, and you board it sideways. You come off still facing that way.'**
  String get levelLineStarter032;

  /// Title of level starter-033.
  ///
  /// In en, this message translates to:
  /// **'The crossing'**
  String get levelTitleStarter033;

  /// The line shown on level starter-033.
  ///
  /// In en, this message translates to:
  /// **'The wall runs the width of the yard. The belt is the only way over.'**
  String get levelLineStarter033;

  /// Title of level starter-034.
  ///
  /// In en, this message translates to:
  /// **'Yard shift'**
  String get levelTitleStarter034;

  /// The line shown on level starter-034.
  ///
  /// In en, this message translates to:
  /// **'A belt down one side, a rink along another, and one step that fits both.'**
  String get levelLineStarter034;

  /// Title of level starter-035.
  ///
  /// In en, this message translates to:
  /// **'Pop'**
  String get levelTitleStarter035;

  /// The line shown on level starter-035.
  ///
  /// In en, this message translates to:
  /// **'The balloon is not a wall. Bump into it and it bursts; the next step goes through.'**
  String get levelLineStarter035;

  /// Title of level starter-036.
  ///
  /// In en, this message translates to:
  /// **'Round the back'**
  String get levelTitleStarter036;

  /// The line shown on level starter-036.
  ///
  /// In en, this message translates to:
  /// **'Bursting it is only half of it. The dock is off the corridor.'**
  String get levelLineStarter036;

  /// Title of level starter-037.
  ///
  /// In en, this message translates to:
  /// **'Two balloons'**
  String get levelTitleStarter037;

  /// The line shown on level starter-037.
  ///
  /// In en, this message translates to:
  /// **'Each one costs a command before it costs any distance.'**
  String get levelLineStarter037;

  /// Title of level starter-038.
  ///
  /// In en, this message translates to:
  /// **'Burst the ice'**
  String get levelTitleStarter038;

  /// The line shown on level starter-038.
  ///
  /// In en, this message translates to:
  /// **'Ice carries the robot to the balloon and throws it back. It only has to happen once.'**
  String get levelLineStarter038;

  /// Title of level starter-039.
  ///
  /// In en, this message translates to:
  /// **'Loading bay'**
  String get levelTitleStarter039;

  /// The line shown on level starter-039.
  ///
  /// In en, this message translates to:
  /// **'There is a belt on the other side. It is going your way.'**
  String get levelLineStarter039;

  /// Title of level starter-040.
  ///
  /// In en, this message translates to:
  /// **'Pop, pop'**
  String get levelTitleStarter040;

  /// The line shown on level starter-040.
  ///
  /// In en, this message translates to:
  /// **'Bump, through. The same two commands open either balloon.'**
  String get levelLineStarter040;

  /// Title of level starter-041.
  ///
  /// In en, this message translates to:
  /// **'Around and through'**
  String get levelTitleStarter041;

  /// The line shown on level starter-041.
  ///
  /// In en, this message translates to:
  /// **'Two balloons, a corner between them, and a step that only covers part of the way.'**
  String get levelLineStarter041;

  /// Title of level starter-042.
  ///
  /// In en, this message translates to:
  /// **'Through the yard'**
  String get levelTitleStarter042;

  /// The line shown on level starter-042.
  ///
  /// In en, this message translates to:
  /// **'Ice, a belt and a balloon between the robot and the dock.'**
  String get levelLineStarter042;

  /// Title of level starter-043.
  ///
  /// In en, this message translates to:
  /// **'The brake'**
  String get levelTitleStarter043;

  /// The line shown on level starter-043.
  ///
  /// In en, this message translates to:
  /// **'The belt stops where the balloon is. That is the only brake it has, and it works once.'**
  String get levelLineStarter043;

  /// Title of level starter-044.
  ///
  /// In en, this message translates to:
  /// **'Twice in a row'**
  String get levelTitleStarter044;

  /// The line shown on level starter-044.
  ///
  /// In en, this message translates to:
  /// **'Turn, burst, go. The same three commands cover one square here and five down the ice.'**
  String get levelLineStarter044;

  /// Title of level starter-045.
  ///
  /// In en, this message translates to:
  /// **'The turning plate'**
  String get levelTitleStarter045;

  /// The line shown on level starter-045.
  ///
  /// In en, this message translates to:
  /// **'The plate at the end of the lane turns the robot as it arrives. Spend no turn of your own.'**
  String get levelLineStarter045;

  /// Title of level starter-046.
  ///
  /// In en, this message translates to:
  /// **'One turn you keep'**
  String get levelTitleStarter046;

  /// The line shown on level starter-046.
  ///
  /// In en, this message translates to:
  /// **'Turning yourself costs a command. The plate does the second corner for nothing.'**
  String get levelLineStarter046;

  /// Title of level starter-047.
  ///
  /// In en, this message translates to:
  /// **'Zig, then zag'**
  String get levelTitleStarter047;

  /// The line shown on level starter-047.
  ///
  /// In en, this message translates to:
  /// **'One plate turns right and the next turns left, so the whole weave is forwards.'**
  String get levelLineStarter047;

  /// Title of level starter-048.
  ///
  /// In en, this message translates to:
  /// **'The same plate twice'**
  String get levelTitleStarter048;

  /// The line shown on level starter-048.
  ///
  /// In en, this message translates to:
  /// **'One plate is the only way in and out of the middle, and it turns whatever facing you bring it.'**
  String get levelLineStarter048;

  /// Title of level starter-049.
  ///
  /// In en, this message translates to:
  /// **'The slide turns'**
  String get levelTitleStarter049;

  /// The line shown on level starter-049.
  ///
  /// In en, this message translates to:
  /// **'Ice keeps the facing you brought it. Only the rink that ends on a plate turns you.'**
  String get levelLineStarter049;

  /// Title of level starter-050.
  ///
  /// In en, this message translates to:
  /// **'Round the ring'**
  String get levelTitleStarter050;

  /// The line shown on level starter-050.
  ///
  /// In en, this message translates to:
  /// **'The corner plates hand the block back rotated, so one body walks a different side each call.'**
  String get levelLineStarter050;

  /// Title of level starter-001.
  ///
  /// In en, this message translates to:
  /// **'First delivery'**
  String get levelTitleStarter001;

  /// The line shown on level starter-001.
  ///
  /// In en, this message translates to:
  /// **'Move to the orange parcel. Pick / Drop collects it and unloads it at the green delivery point.'**
  String get levelLineStarter001;

  /// Title of level starter-002.
  ///
  /// In en, this message translates to:
  /// **'Turn the corner'**
  String get levelTitleStarter002;

  /// The line shown on level starter-002.
  ///
  /// In en, this message translates to:
  /// **'Pick up the orange parcel. Turn right at the corner, then drop the parcel at the green delivery point.'**
  String get levelLineStarter002;

  /// Title of level starter-003.
  ///
  /// In en, this message translates to:
  /// **'The long way'**
  String get levelTitleStarter003;

  /// The line shown on level starter-003.
  ///
  /// In en, this message translates to:
  /// **'Every turn is a command. The route that looks shortest is not always the shortest program.'**
  String get levelLineStarter003;

  /// Title of level starter-004.
  ///
  /// In en, this message translates to:
  /// **'Count them out'**
  String get levelTitleStarter004;

  /// The line shown on level starter-004.
  ///
  /// In en, this message translates to:
  /// **'Only so many commands fit. Spend them where they take you furthest.'**
  String get levelLineStarter004;

  /// Title of level starter-005.
  ///
  /// In en, this message translates to:
  /// **'Route around'**
  String get levelTitleStarter005;

  /// The line shown on level starter-005.
  ///
  /// In en, this message translates to:
  /// **'The direct route is blocked. Use turns to guide the parcel around the wall.'**
  String get levelLineStarter005;

  /// Title of level starter-006.
  ///
  /// In en, this message translates to:
  /// **'Two doors'**
  String get levelTitleStarter006;

  /// The line shown on level starter-006.
  ///
  /// In en, this message translates to:
  /// **'Two gaps in the wall, and only one of them is on your way.'**
  String get levelLineStarter006;

  /// Title of level starter-007.
  ///
  /// In en, this message translates to:
  /// **'Reusable route'**
  String get levelTitleStarter007;

  /// The line shown on level starter-007.
  ///
  /// In en, this message translates to:
  /// **'Main has only 5 slots. Put two Forward commands in Procedure 1, then call P1 three times.'**
  String get levelLineStarter007;

  /// Title of level starter-008.
  ///
  /// In en, this message translates to:
  /// **'Two streets'**
  String get levelTitleStarter008;

  /// The line shown on level starter-008.
  ///
  /// In en, this message translates to:
  /// **'Reuse the same two-step procedure before and after the turn.'**
  String get levelLineStarter008;

  /// Title of level starter-009.
  ///
  /// In en, this message translates to:
  /// **'Around the block'**
  String get levelTitleStarter009;

  /// The line shown on level starter-009.
  ///
  /// In en, this message translates to:
  /// **'One reusable route segment can carry the parcel around three sides of the block.'**
  String get levelLineStarter009;

  /// Title of level starter-010.
  ///
  /// In en, this message translates to:
  /// **'Stair step'**
  String get levelTitleStarter010;

  /// The line shown on level starter-010.
  ///
  /// In en, this message translates to:
  /// **'Find a four-command step that ends facing the way it started, then reuse it three times.'**
  String get levelLineStarter010;

  /// Title of level starter-011.
  ///
  /// In en, this message translates to:
  /// **'Equal corridors'**
  String get levelTitleStarter011;

  /// The line shown on level starter-011.
  ///
  /// In en, this message translates to:
  /// **'Each open corridor has the same length. Reuse one procedure through the turns.'**
  String get levelLineStarter011;

  /// Title of level starter-012.
  ///
  /// In en, this message translates to:
  /// **'Switchbacks'**
  String get levelTitleStarter012;

  /// The line shown on level starter-012.
  ///
  /// In en, this message translates to:
  /// **'Every long corridor is two tiles. Compress the route through the switchbacks.'**
  String get levelLineStarter012;

  /// Title of level starter-013.
  ///
  /// In en, this message translates to:
  /// **'Corner to corner'**
  String get levelTitleStarter013;

  /// The line shown on level starter-013.
  ///
  /// In en, this message translates to:
  /// **'The step that gets you round one corner gets you round all of them.'**
  String get levelLineStarter013;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'ar',
    'bn',
    'de',
    'en',
    'es',
    'fr',
    'hi',
    'id',
    'ja',
    'pt',
    'ru',
    'ur',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'bn':
      return AppLocalizationsBn();
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'hi':
      return AppLocalizationsHi();
    case 'id':
      return AppLocalizationsId();
    case 'ja':
      return AppLocalizationsJa();
    case 'pt':
      return AppLocalizationsPt();
    case 'ru':
      return AppLocalizationsRu();
    case 'ur':
      return AppLocalizationsUr();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
