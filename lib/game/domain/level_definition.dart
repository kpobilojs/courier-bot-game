import 'command.dart';
import 'direction.dart';
import 'grid_position.dart';

class LevelDefinition {
  LevelDefinition({
    required this.schemaVersion,
    required this.id,
    required this.packId,
    required this.title,
    required this.instruction,
    this.instructionPinned = false,
    required this.width,
    required this.height,
    required this.robotStart,
    required this.robotDirection,
    required this.parcelPosition,
    required this.dockPosition,
    required Set<GridPosition> walls,
    required Set<RobotCommand> allowedCommands,
    required this.instructionLimit,
    required this.procedureSlots,
    required this.parCommands,
    Set<GridPosition> ice = const {},
    Map<GridPosition, Direction> conveyors = const {},
    Set<GridPosition> balloons = const {},
    Map<GridPosition, TurnSense> turntables = const {},
    List<RobotCommand> demo = const [],
  }) : walls = Set.unmodifiable(walls),
       allowedCommands = Set.unmodifiable(allowedCommands),
       ice = Set.unmodifiable(ice),
       conveyors = Map.unmodifiable(conveyors),
       balloons = Set.unmodifiable(balloons),
       turntables = Map.unmodifiable(turntables),
       demo = List.unmodifiable(demo) {
    _validate();
  }

  factory LevelDefinition.fromJson(Map<String, Object?> json) {
    final robot = _map(json, 'robot');
    final wallValues = _list(json, 'walls');
    final commandValues = _list(json, 'allowedCommands');
    final iceValues = _optionalList(json, 'ice');
    final conveyorValues = _optionalList(json, 'conveyors');
    final balloonValues = _optionalList(json, 'balloons');
    final turntableValues = _optionalList(json, 'turntables');
    final demoValues = _optionalList(json, 'demo');

    return LevelDefinition(
      schemaVersion: _integer(json, 'schemaVersion'),
      id: _string(json, 'id'),
      packId: _string(json, 'packId'),
      title: _string(json, 'title'),
      instruction: _string(json, 'instruction'),
      instructionPinned: json['instructionPinned'] == true,
      width: _integer(json, 'width'),
      height: _integer(json, 'height'),
      robotStart: _position(robot),
      robotDirection: Direction.parse(_string(robot, 'direction')),
      parcelPosition: _position(_map(json, 'parcel')),
      dockPosition: _position(_map(json, 'dock')),
      walls: wallValues
          .map((value) => _position(_objectMap(value, 'wall')))
          .toSet(),
      allowedCommands: commandValues
          .map((value) => RobotCommand.parse(_stringValue(value, 'command')))
          .toSet(),
      instructionLimit: _integer(json, 'instructionLimit'),
      procedureSlots: _integer(json, 'procedureSlots'),
      parCommands: _integer(json, 'parCommands'),
      ice: iceValues
          .map((value) => _position(_objectMap(value, 'ice')))
          .toSet(),
      conveyors: {
        for (final value in conveyorValues)
          _position(_objectMap(value, 'conveyor')): Direction.parse(
            _string(_objectMap(value, 'conveyor'), 'direction'),
          ),
      },
      balloons: balloonValues
          .map((value) => _position(_objectMap(value, 'balloon')))
          .toSet(),
      demo: demoValues
          .map((value) => RobotCommand.parse(_stringValue(value, 'demo')))
          .toList(),
      turntables: {
        for (final value in turntableValues)
          _position(_objectMap(value, 'turntable')): TurnSense.parse(
            _string(_objectMap(value, 'turntable'), 'turn'),
          ),
      },
    );
  }

  final int schemaVersion;
  final String id;
  final String packId;
  final String title;
  final String instruction;

  /// Whether the instruction is shown without being asked for.
  ///
  /// Almost every line is a hint at the shape of the answer, and reading one
  /// before trying is reading the last page first — so by default it sits
  /// folded behind a control the player opens when they want it. The exception
  /// is a level that teaches the controls themselves, where there is nothing to
  /// work out yet and a folded line is just a hidden manual.
  ///
  /// Presentation only, so it needs no schema bump: a reader that does not know
  /// the field shows the line, which is what every reader did before it
  /// existed.
  final bool instructionPinned;

  /// A worked program the game plays by itself before the player's first
  /// attempt, on a level they have not solved.
  ///
  /// The first level has to teach three things that no sentence teaches
  /// quickly: that commands collect into a strip, that the strip is what runs,
  /// and what `action` does at the parcel and at the dock. Two non-programmers
  /// were handed the build; the one without English could work out how to move
  /// and never found how to deliver, and the other spent five minutes on it.
  /// Both were reading, not thinking. A demonstration costs no words and is
  /// therefore the same length in every language.
  ///
  /// Commands, not cells: every instruction in this game is relative, so a
  /// demo survives [turnedClockwise] untouched, exactly as a solution does.
  ///
  /// Presentation only, so it needs no schema bump — a reader that does not
  /// know the field plays the level with no demonstration, which is what every
  /// reader did before it existed.
  final List<RobotCommand> demo;
  final int width;
  final int height;
  final GridPosition robotStart;
  final Direction robotDirection;
  final GridPosition parcelPosition;
  final GridPosition dockPosition;
  final Set<GridPosition> walls;

  /// Cells the robot slides across. A `forward` that enters one continues in
  /// the same direction until it leaves the ice or something stops it, so one
  /// instruction can cross a whole field.
  final Set<GridPosition> ice;

  /// Belt cells and the direction each one carries. A belt imposes its own
  /// direction regardless of how the robot arrived, which is what separates it
  /// from ice, and it may turn corners.
  final Map<GridPosition, Direction> conveyors;

  /// Balloons. They block like a wall until the robot bumps one, which bursts
  /// it and leaves the robot where it was; the next `forward` goes through.
  /// A separate set rather than a flag on a wall, because a level that lost
  /// this field would play as a hole in the wall.
  final Set<GridPosition> balloons;

  /// Turntables, and which way each one turns what it catches.
  ///
  /// A cell that turns the robot a quarter turn as it drives on, and then lets
  /// it stand there. It is the only cell that changes a facing (D-059): ice
  /// preserves one and a belt carries without rotating (D-057), so a player who
  /// wants to be pointing somewhere else either spends a command on it or
  /// routes through one of these.
  ///
  /// The turn is relative, not absolute — left or right, not "face north".
  /// An absolute one would be a belt that re-aims, which is the thing D-057
  /// deliberately took away, and it would also make the cell useless in a
  /// procedure: the whole point is that the same block, called from two
  /// headings, comes out rotated from each.
  final Map<GridPosition, TurnSense> turntables;

  bool get hasTurntables => turntables.isNotEmpty;

  final Set<RobotCommand> allowedCommands;
  final int instructionLimit;
  final int procedureSlots;
  final int parCommands;

  bool get procedureEnabled => procedureSlots > 0;

  /// Whether the level uses any terrain beyond floor and wall. Terrain needs
  /// schema 3; a level without it stays readable by the schema 2 rules.
  bool get hasTerrain => ice.isNotEmpty || conveyors.isNotEmpty;

  /// Balloons need schema 4 for the same reason terrain needs 3.
  bool get hasBalloons => balloons.isNotEmpty;

  /// Balloons in a fixed order, so anything that has to encode which are burst
  /// — the solver's search key above all — indexes them the same way every
  /// time.
  late final List<GridPosition> orderedBalloons = balloons.toList()
    ..sort((a, b) => a.y == b.y ? a.x - b.x : a.y - b.y);

  /// The same puzzle, turned a quarter clockwise.
  ///
  /// This is an isomorphism of the game, not an approximation of one. Every
  /// command the player has is *relative* -- forward, turn, action -- so
  /// turning the world turns nothing a program can observe: the shortest
  /// solution is the same sequence of tokens, and whatever was true of its
  /// difficulty or its uniqueness is true after. `tool/solve_levels.dart` was
  /// run over the whole catalogue before and after a turn and produced
  /// identical output on all 42 levels, token for token.
  ///
  /// That is what lets the board be *presented* in whichever orientation fits
  /// the screen, while the level is authored in one.
  LevelDefinition turnedClockwise() {
    GridPosition turn(GridPosition p) => GridPosition(height - 1 - p.y, p.x);
    return LevelDefinition(
      schemaVersion: schemaVersion,
      id: id,
      packId: packId,
      title: title,
      instruction: instruction,
      instructionPinned: instructionPinned,
      width: height,
      height: width,
      robotStart: turn(robotStart),
      robotDirection: robotDirection.turnRight(),
      parcelPosition: turn(parcelPosition),
      dockPosition: turn(dockPosition),
      walls: {for (final w in walls) turn(w)},
      allowedCommands: allowedCommands,
      instructionLimit: instructionLimit,
      procedureSlots: procedureSlots,
      parCommands: parCommands,
      ice: {for (final c in ice) turn(c)},
      turntables: {
        for (final entry in turntables.entries)
          turn(entry.key): entry.value.turnedClockwise,
      },
      conveyors: {
        for (final entry in conveyors.entries)
          turn(entry.key): entry.value.turnRight(),
      },
      balloons: {for (final b in balloons) turn(b)},
      // Relative commands, so the turn does not touch them.
      demo: demo,
    );
  }

  bool contains(GridPosition position) {
    return position.x >= 0 &&
        position.y >= 0 &&
        position.x < width &&
        position.y < height;
  }

  void _validate() {
    if (schemaVersion < 2 || schemaVersion > 5) {
      throw FormatException('Unsupported level schema: $schemaVersion');
    }
    if (schemaVersion < 3 && hasTerrain) {
      throw const FormatException(
        'Ice and conveyors need schema 3: a schema 2 reader would load the '
        'level and silently play it as bare floor',
      );
    }
    if (schemaVersion < 5 && hasTurntables) {
      throw const FormatException(
        'Turntables need schema 5: an older reader would load the level with '
        'plain floor where the turntable is, and play a different game',
      );
    }
    if (schemaVersion < 4 && hasBalloons) {
      throw const FormatException(
        'Balloons need schema 4: an older reader would load the level with a '
        'hole where the balloon is',
      );
    }
    if (id.isEmpty || packId.isEmpty) {
      throw const FormatException('Level and pack IDs must not be empty');
    }
    if (title.trim().isEmpty || instruction.trim().isEmpty) {
      throw const FormatException(
        'Level title and instruction must not be empty',
      );
    }
    if (width <= 0 || height <= 0) {
      throw const FormatException('Board dimensions must be positive');
    }
    if (instructionLimit <= 0) {
      throw const FormatException('instructionLimit must be positive');
    }
    if (procedureSlots < 0) {
      throw const FormatException('procedureSlots must not be negative');
    }
    if (parCommands <= 0 || parCommands > instructionLimit + procedureSlots) {
      throw const FormatException(
        'parCommands must fit in the available authored slots',
      );
    }
    final importantPositions = <GridPosition>[
      robotStart,
      parcelPosition,
      dockPosition,
      ...walls,
      ...ice,
      ...conveyors.keys,
      ...balloons,
      ...turntables.keys,
    ];
    if (importantPositions.any((position) => !contains(position))) {
      throw const FormatException('All level positions must be on the board');
    }
    if (walls.contains(robotStart) ||
        walls.contains(parcelPosition) ||
        walls.contains(dockPosition)) {
      throw const FormatException('Walls overlap an interactive position');
    }
    if (allowedCommands.isEmpty) {
      throw const FormatException('At least one command must be allowed');
    }
    if (!allowedCommands.contains(RobotCommand.action)) {
      throw const FormatException(
        'Delivery levels must allow the action command',
      );
    }
    final procedureAllowed = allowedCommands.contains(RobotCommand.procedure1);
    if (procedureAllowed != procedureEnabled) {
      throw const FormatException(
        'procedure1 must be allowed exactly when procedureSlots is positive',
      );
    }
    // A demonstration the player cannot reproduce teaches the wrong game, and
    // one that overflows the strip cannot even be shown. That it also *solves*
    // the level needs a simulation, so the catalogue test carries that half.
    if (demo.any((command) => !allowedCommands.contains(command))) {
      throw const FormatException(
        'A demo may only use commands the level allows',
      );
    }
    if (demo.contains(RobotCommand.procedure1)) {
      throw const FormatException(
        'A demo may not call a procedure: it fills the main strip only',
      );
    }
    if (demo.length > instructionLimit) {
      throw const FormatException('A demo must fit the instruction limit');
    }
    _validateTerrain();
  }

  void _validateTerrain() {
    for (final cell in ice) {
      if (conveyors.containsKey(cell)) {
        throw const FormatException('A cell cannot be both ice and a conveyor');
      }
    }
    final terrain = <GridPosition>{...ice, ...conveyors.keys};
    if (terrain.any(walls.contains) ||
        terrain.any(balloons.contains) ||
        balloons.any(walls.contains)) {
      throw const FormatException('Terrain overlaps a wall');
    }
    // A turntable is a floor the robot stands on, so it cannot also be a thing
    // that carries it, blocks it or bursts.
    for (final cell in turntables.keys) {
      if (terrain.contains(cell) ||
          walls.contains(cell) ||
          balloons.contains(cell)) {
        throw const FormatException(
          'A turntable cannot share a cell with terrain, a wall or a balloon',
        );
      }
    }
    // The robot must be able to stand still where the level says it stands.
    // On ice it would slide off; on a belt it would be carried away before the
    // player pressed anything, and a parcel or a dock the robot cannot stop on
    // is a level that cannot be finished.
    for (final cell in [robotStart, parcelPosition, dockPosition]) {
      if (terrain.contains(cell) ||
          balloons.contains(cell) ||
          turntables.containsKey(cell)) {
        throw const FormatException(
          'The robot start, the parcel and the dock must stand on plain floor',
        );
      }
    }
    _validateNoConveyorLoop();
  }

  /// A belt that feeds back into itself would carry the robot forever. The
  /// simulator stops such a run and says so, but a bundled level must never
  /// reach the player in that state, so it is rejected at load time.
  void _validateNoConveyorLoop() {
    for (final start in conveyors.keys) {
      var cell = start;
      for (var step = 0; step <= conveyors.length; step++) {
        final direction = conveyors[cell];
        if (direction == null) {
          break;
        }
        final next = cell + direction.delta;
        if (!contains(next) || walls.contains(next)) {
          break;
        }
        cell = next;
        if (cell == start) {
          throw const FormatException('Conveyors must not form a loop');
        }
      }
    }
  }

  static GridPosition _position(Map<String, Object?> json) {
    return GridPosition(_integer(json, 'x'), _integer(json, 'y'));
  }

  static Map<String, Object?> _map(Map<String, Object?> json, String key) {
    return _objectMap(json[key], key);
  }

  static Map<String, Object?> _objectMap(Object? value, String key) {
    if (value is! Map) {
      throw FormatException('$key must be an object');
    }
    return value.cast<String, Object?>();
  }

  /// A list that a schema 2 level is allowed to omit entirely.
  static List<Object?> _optionalList(Map<String, Object?> json, String key) {
    if (!json.containsKey(key)) {
      return const [];
    }
    return _list(json, key);
  }

  static List<Object?> _list(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is! List) {
      throw FormatException('$key must be a list');
    }
    return value.cast<Object?>();
  }

  static int _integer(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is! int) {
      throw FormatException('$key must be an integer');
    }
    return value;
  }

  static String _string(Map<String, Object?> json, String key) {
    return _stringValue(json[key], key);
  }

  static String _stringValue(Object? value, String key) {
    if (value is! String) {
      throw FormatException('$key must be a string');
    }
    return value;
  }
}
