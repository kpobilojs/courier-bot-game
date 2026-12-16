"""The game's interface text, in English, with the metadata gen_l10n needs.

Kept as data rather than hand-written ARB so the ten translations can be
generated, checked and re-checked against one list instead of ten files that
drift.
"""

# key -> (english, description, {placeholder: type})
#
# A string with a count in it is an ICU plural, never "{count} commands":
#
#   "{count, plural, one{{count} command} other{{count} commands}}"
#
# English has two forms, Russian four, Arabic six and Japanese one, and a
# number spliced into a single form is wrong in most of them -- "1 commands",
# "3 ячеек". Whole sentences go inside each branch, so a translator can change
# the words around the noun as well as the noun. check_translations.py holds
# every language to exactly the forms its own plural rule needs, and fails on a
# string given an int that is not a plural here, unless the key is in its
# NOT_A_COUNT with the reason no word agrees with the number ("Level {number}
# of {count}" is a position, not a quantity).
UI = {
    # --- app and level list ---------------------------------------------
    "appTitle": ("Courier Bot", "The game's name. Not translated.", {}),
    "appTagline": ("Program the robot. Deliver the parcel.",
                   "One line under the game's name on the level list.", {}),
    "offlineFooter": ("Progress is saved on this device. The game works offline.",
                      "Footer under the level list.", {}),
    "language": ("Language",
                 "The globe on the level list, and the heading of the list of "
                 "languages it opens. The languages themselves are named in "
                 "their own scripts and are not translated.", {}),
    "progressCount": ("{done} / {total}",
                      "Solved levels out of all of them.",
                      {"done": "int", "total": "int"}),
    "tagSolved": ("Solved", "Badge on a level the player has finished.", {}),
    "tagNotSolved": ("Not solved", "Badge on a level not yet finished.", {}),
    "tagSlots": ("{count, plural, one{{count} slot} other{{count} slots}}",
                 "Badge on a level card: how many commands the level's "
                 "program may hold. Bundled levels have from 3 to 17.",
                 {"count": "int"}),
    "tagProcedure": ("P1 ×{count}",
                     "How many slots the reusable P1 routine has.",
                     {"count": "int"}),
    "opensTomorrow": ("Opens tomorrow", "A locked level that unlocks in a day.", {}),
    "opensInDays": ("{days, plural, "
                    "one{Opens in {days} day} "
                    "other{Opens in {days} days}}",
                    "A locked level that unlocks in more than one day; a "
                    "level one day away says opensTomorrow instead. {days} is "
                    "never 1 but can be 21 or more, so write every branch as "
                    "a sentence a player could read.",
                    {"days": "int"}),
    "levelCardSolved": ("Level {number}, {title}. Solved.",
                        "Screen-reader label for a finished level.",
                        {"number": "int", "title": "String"}),
    "levelCardNotSolved": ("Level {number}, {title}. Not solved.",
                           "Screen-reader label for an unfinished level.",
                           {"number": "int", "title": "String"}),
    "levelCardLocked": ("Level {number}, {title}. Locked. {opens}.",
                        "Screen-reader label for a locked level.",
                        {"number": "int", "title": "String", "opens": "String"}),

    # --- consent card on the level list (extension only) -----------------
    "consentTitle": ("Help find the levels that are unclear?",
                     "Heading of a card at the top of the level list, shown "
                     "only by the Chrome extension, once, before it sends "
                     "anything. It asks whether the game may send anonymous "
                     "counts; the player answers Allow or No thanks. Warm "
                     "and plain, a question between people, not legal "
                     "language.",
                     {}),
    "consentBody": ("The game would like to send a few anonymous counts: "
                    "which levels are started, finished or failed, and how "
                    "many are open. They help find the levels that are "
                    "unclear. Nothing in them says who you are, and nothing "
                    "is sent unless you allow it.",
                    "Under consentTitle. This is what the player agrees to, "
                    "so every fact in it has to survive translation: what is "
                    "sent (which level was started, finished or failed, and "
                    "how many levels are open to the player), why (to find "
                    "the levels that are hard to understand), that nothing "
                    "in it identifies the player, and that nothing at all is "
                    "sent unless they allow it. Say it so that only Allow "
                    "starts the sending: not 'until you choose', which reads "
                    "as if No thanks would start it too. Plain words; the "
                    "Privacy link under it gives the detail.",
                    {}),
    "consentAllow": ("Allow",
                     "Button on the consent card: the game may send the "
                     "anonymous counts. Drawn exactly like consentDecline, "
                     "so neither answer is pushed.",
                     {}),
    "consentDecline": ("No thanks",
                       "Button on the consent card: the game sends nothing. "
                       "The card does not come back, and the player can "
                       "change the answer on the About screen, so this must "
                       "not promise to ask later ('Not now', 'Maybe later').",
                       {}),

    # --- about screen -----------------------------------------------------
    "about": ("About",
              "The i button beside the globe on the level list, and the name "
              "a screen reader gives the screen it opens: the game's version, "
              "its privacy page, an address to write to and the licences.",
              {}),
    "aboutVersion": ("Version {version}",
                     "Under the game's name on the About screen. The number "
                     "is digits and dots, for example 0.1.0.",
                     {"version": "String"}),
    "aboutPrivacy": ("Privacy", "Button: opens the game's privacy page.", {}),
    "aboutPrivacyCounts": ("The game sends a few anonymous counts to help find "
                           "unclear levels.",
                           "Second line of the Privacy button on the About "
                           "screen, and the in-game notice that the game "
                           "reports: which level was started, finished or "
                           "failed, and how many levels are open. Anonymous: "
                           "nothing in them says who the player is. The point "
                           "is finding levels that are hard to understand. "
                           "Plain words, not legal language; the privacy page "
                           "it sits on gives the detail. In the Chrome "
                           "extension, which asks first, it is the line under "
                           "aboutCountsOn instead, shown only while the player "
                           "has the counts on.",
                           {}),
    "aboutCountsOn": ("Anonymous counts: On",
                      "A row on the About screen of the Chrome extension "
                      "that turns the anonymous counts on and off, while they "
                      "are on; pressing it turns them off. The counts are the "
                      "ones consentBody describes. The line under it is "
                      "aboutPrivacyCounts.",
                      {}),
    "aboutCountsOff": ("Anonymous counts: Off",
                       "The same row while the counts are off, including "
                       "before the player has answered the consent card; "
                       "pressing it turns them on. The line under it is "
                       "aboutCountsOffDetail.",
                       {}),
    "aboutCountsOffDetail": ("The game sends nothing. Turn this on to send a "
                             "few anonymous counts that help find unclear "
                             "levels.",
                             "Under aboutCountsOff: while the counts are off, "
                             "no report of any kind leaves the device. The "
                             "second sentence says what pressing the row "
                             "starts, because the row is also a way to allow "
                             "the counts, and a player may press it before "
                             "ever reading the consent card: the same "
                             "anonymous counts as aboutPrivacyCounts, for the "
                             "same reason.",
                             {}),
    "aboutContact": ("Questions, problems or ideas",
                     "Button: opens the player's own email app with a message "
                     "addressed to the developer. An invitation to write about "
                     "anything, not a support desk: it promises no reply time.",
                     {}),
    "aboutLicences": ("Licenses",
                      "Button: lists the open-source licences the game ships "
                      "with, the fonts' among them. Opens Flutter's own page, "
                      "titled \"Licenses\" in English, so spelled to match.",
                      {}),
    "aboutPublisher": ("Published by {publisher}",
                       "Credit line at the foot of the About screen. "
                       "{publisher} is the company's legal name and is never "
                       "translated or transliterated.",
                       {"publisher": "String"}),
    "aboutOpensNewTab": ("Opens in a new tab.",
                         "Screen-reader hint on Privacy, so nobody leaves the "
                         "game without being told.", {}),
    "aboutOpensMail": ("Opens your email app.",
                       "Screen-reader hint on the questions button. The game "
                       "sends nothing itself.", {}),

    # --- game screen chrome ---------------------------------------------
    "backToList": ("Back to the level list", "Screen-reader label for the back arrow.", {}),
    "levelOfCount": ("Level {number} of {count}",
                     "Position of the level being played.",
                     {"number": "int", "count": "int"}),
    "sectionMainShort": ("MAIN", "Heading of the main program row.", {}),
    "sectionMain": ("Main", "The main program row, in a sentence.", {}),
    "sectionProcedure1": ("Procedure 1", "The reusable routine, in a sentence.", {}),
    "slotOfSection": ("Slot {index} of {section}",
                      "Screen-reader label for one program slot.",
                      {"index": "int", "section": "String"}),
    "slotWithCommand": ("Slot {index}, {command}",
                        "Screen-reader label for a filled program slot.",
                        {"index": "int", "command": "String"}),
    "slotStoppedHere": ("{command} — stopped here",
                        "Tooltip on the command a failed run stopped at.",
                        {"command": "String"}),
    "slotEmpty": ("Slot {index}, empty",
                  "Screen-reader label for an unfilled program slot.",
                  {"index": "int"}),
    "slotEmptyTooltip": ("Empty slot {index}",
                         "Tooltip on an unfilled program slot.",
                         {"index": "int"}),
    "slotRunningNow": ("{slot}, running now",
                       "Screen-reader label for the slot being executed.",
                       {"slot": "String"}),
    "slotFailedHere": ("{slot}, failed here",
                       "Screen-reader label for the slot a run stopped at.",
                       {"slot": "String"}),
    "replaceWith": ("Replace with", "Menu heading: swap this slot's command.", {}),
    "insertBefore": ("Insert before", "Menu heading: add a command before this slot.", {}),
    "insertAfter": ("Insert after", "Menu heading: add a command after this slot.", {}),
    "deleteThisCommand": ("Delete this command", "Menu item.", {}),
    "sectionFull": ("{section} is full — edit a slot or free one up.",
                    "Shown when the player adds to a full program row.",
                    {"section": "String"}),
    "callP1Explainer": ("Call P1 runs the whole P1 row, every time.",
                        "Explains the procedure command.", {}),
    "programSlotsUsed": ("{section}: {limit, plural, "
                         "one{{used} of {limit} slot used} "
                         "other{{used} of {limit} slots used}}",
                         "Screen-reader label for a program row: how many of "
                         "its slots hold a command. {section} is the row's "
                         "name in a sentence (Main, Procedure 1). The plural "
                         "may turn on {used} or on {limit}, whichever the noun "
                         "agrees with in the language.",
                         {"section": "String", "used": "int", "limit": "int"}),
    "addCommand": ("Add {command}", "Screen-reader label for a command key.",
                   {"command": "String"}),
    "clearSection": ("Clear {section}", "Tooltip on the erase key.",
                     {"section": "String"}),

    # --- objective and hint ---------------------------------------------
    "objective": ("Objective: {instruction}",
                  "Screen-reader label for the level's line.",
                  {"instruction": "String"}),
    "hintHidden": ("Hint, hidden. Activate to read it.",
                   "Screen-reader label for the folded hint.", {}),
    "hint": ("Hint", "Label on the folded hint panel.", {}),
    "stuckSemantics": ("Stuck? A hint is available below.",
                       "Screen-reader nudge after several failed runs.", {}),
    "stuckText": ("Stuck? There is a hint for this level.",
                  "Nudge after several failed runs.", {}),

    # --- completion ------------------------------------------------------
    "deliveryComplete": ("Delivery complete", "Heading when the level is solved.", {}),
    "deliveryCompleteSemantics":
        ("{count, plural, "
         "one{Delivery complete. {count} command, which is the shortest possible.} "
         "other{Delivery complete. {count} commands, which is the shortest possible.}}",
         "Screen-reader announcement when the level is solved: what "
         "deliveryComplete and completionShortest say on the screen.",
         {"count": "int"}),
    "completionShortest":
        ("{count, plural, "
         "one{{count} command — the shortest there is.} "
         "other{{count} commands — the shortest there is.}}",
         "Second line of the solved-level panel, under deliveryComplete. "
         "{count} is how many commands the solve used. A level has exactly as "
         "many slots as its shortest program, so every solve is the shortest "
         "one and this says so: a small boast, not a score. One line of a "
         "narrow panel on a phone, so short.",
         {"count": "int"}),
    "savingProgress": ("Saving progress…", "While the solve is being written.", {}),
    "saveFailed": ("Progress could not be saved on this device.",
                   "When the solve could not be written.", {}),

    # --- store review invitation (D-052) ----------------------------------
    "reviewInvite": ("Enjoying Courier Bot? A rating helps other players find it.",
                     "Shown in the console under the line that says the "
                     "parcel arrived, at most twice in the life of an install: "
                     "after the player finishes level 29 and level 50. Short "
                     "and warm, and no guilt: no 'please', "
                     "no 'it only takes a second', nothing about the person "
                     "who made the game. The game's name is not translated.",
                     {}),
    "reviewInviteRate": ("Rate it",
                         "Button: opens the game's store page in a new tab, "
                         "where the player can leave a rating.", {}),
    "reviewInviteRateHint": ("Opens the store page in a new tab.",
                             "Screen-reader hint on the rate button, so "
                             "nobody leaves the game without being told.", {}),
    "reviewInviteDismiss": ("No thanks",
                            "Button: closes the invitation. It is not asked "
                            "again for this level, so this must not promise "
                            "a later ('Not now', 'Maybe later').", {}),

    # --- transport controls ----------------------------------------------
    "run": ("Run", "Starts the program.", {}),
    "runAgain": ("Run again", "Starts a finished program over.", {}),
    "resume": ("Resume", "Continues a paused program.", {}),
    "stop": ("Stop", "Halts a running program.", {}),
    "next": ("Next", "Goes to the next level.", {}),
    "done": ("Done", "Returns to the level list.", {}),
    "stepBack": ("Step back one instruction", "Tooltip on the rewind key.", {}),
    "stepForward": ("Step forward one instruction", "Tooltip on the step key.", {}),
    "playbackSpeed": ("Playback speed: {speed}", "Tooltip on the speed key.",
                      {"speed": "String"}),
    "playbackSpeedTap": ("Playback speed {speed}, tap to change",
                         "Screen-reader label for the speed key.",
                         {"speed": "String"}),
    "speedSlow": ("Slow", "Playback speed.", {}),
    "speedNormal": ("Normal", "Playback speed.", {}),
    "speedFast": ("Fast", "Playback speed.", {}),

    # --- commands ---------------------------------------------------------
    "commandForward": ("Forward", "Command: drive one square ahead.", {}),
    "commandLeft": ("Left", "Command: turn a quarter to the left.", {}),
    "commandRight": ("Right", "Command: turn a quarter to the right.", {}),
    "commandAction": ("Pick / Drop",
                      "Command: take the parcel here, or leave it here. The "
                      "single most important label in the game -- a player who "
                      "cannot read it can move but cannot deliver.", {}),
    "commandProcedure1": ("Call P1", "Command: run the whole P1 row.", {}),

    # --- run status -------------------------------------------------------
    "statusDemo": ("Watch one delivery. Touch anything to take over.",
                   "While the game demonstrates the level to a new player.", {}),
    "statusRunning": ("Running…", "While the program runs.", {}),
    "statusPausedStopped": ("Paused. Step through it, edit it, or run it again.",
                            "After the player stops a run.", {}),
    "statusNeedsProcedure": ("Add at least one command to Procedure 1.",
                             "The program calls P1 but P1 is empty.", {}),
    "statusPausedOnStep": ("Paused on step {step} of {total}.",
                           "Stepping through a program by hand.",
                           {"step": "int", "total": "int"}),
    "statusEmpty": ("Tap a command below to start the program.",
                    "No commands written yet.", {}),
    "statusReady": ("Press Run to execute the program.",
                    "The program is written but not run.", {}),
    "outcomeCompleted": ("Delivery complete!", "The run delivered the parcel.", {}),
    "outcomeBlocked": ("Blocked: a wall or the board edge is ahead.",
                       "The run drove into something.", {}),
    "outcomeInvalidAction": ("Nothing to pick up or drop off on this tile.",
                             "Pick / Drop was used on an empty square.", {}),
    "outcomeObjectiveNotMet": ("The program ended before the parcel was delivered.",
                               "The run finished without delivering.", {}),
    "outcomeCarriedInLoop": ("The robot was carried in a loop and never set down.",
                             "Belts fed the robot back into themselves.", {}),
}
