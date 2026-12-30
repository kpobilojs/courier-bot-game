/// The width the game is drawn at, however wide the window is.
///
/// The game often opens in a full desktop tab, and a phone layout stretched
/// across 1280 points reads as broken rather than as roomy: the run button
/// becomes a metre wide and the board floats in a field of nothing (D-025). So
/// the game keeps a phone-shaped column and centres it.
///
/// This used to be applied once, around the whole application, in
/// `MaterialApp.builder`. It is applied per screen instead because of what
/// that cost on the level list: the scroll view lived *inside* the column, so
/// the two-thirds of a wide window either side of it had nothing under the
/// pointer that could scroll, and the wheel did nothing out there (#43). A
/// list that ignores the wheel over most of the screen is a fault a first-time
/// visitor notices without being able to name.
///
/// So a scrolling screen makes the scroll view full width and pads its slivers
/// to this, and a screen that does not scroll centres itself in it. Same
/// picture, and the whole window scrolls.
///
/// The game screen keeps its header, hint and console to this width and lets
/// the board out of it: on a window with room, the column and the board stand
/// side by side, centred together (D-070, `GameArrangement`).
const double courierColumnWidth = 640;
