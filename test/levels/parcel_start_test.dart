import 'dart:io';

import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:flutter_test/flutter_test.dart';

/// A level should not start with the robot standing on the parcel.
///
/// The robot is drawn over the parcel, so a level that starts them on one cell
/// starts with the parcel invisible. The player is told to collect something
/// they cannot see, and the first Pick has no visible cause.
///
/// It was true of 38 of the 42 levels. The owner's repair is the reason only
/// three are left: rather than move the *robot* -- which changes the route and
/// so changes par -- move the *parcel* forward along the route the robot
/// already walks. The cells it passes are the same, the commands are the same,
/// and only where Pick happens moves. `tool/move_parcels.dart` did it and
/// checked every one against the solver: par is unchanged on all 42.
///
/// The three that remain are the ones where it cannot work. Their whole route
/// is ice or belt, so the robot never comes to rest on plain floor between its
/// start and the dock, and there is nowhere on the way to put a parcel it
/// could stop to collect.
///
/// A ratchet rather than a wall, because those three are legitimate and a
/// future level might have its own reason. The count can only go down: a new
/// level cannot join the list, and fixing one of the three makes this fail
/// until the number is corrected downward. An "at most" assertion would let a
/// fix be undone silently, which is what a ratchet exists to prevent.
const _startOnParcel = 3;

void main() {
  const loader = LevelLoader();

  test('no new level starts with the robot on the parcel', () async {
    final offenders = <String>[];
    for (final path in LevelCatalog.allPaths) {
      final level = loader.decode(
        await File(path).readAsString(),
        sourceName: path,
      );
      if (level.robotStart == level.parcelPosition) {
        offenders.add('${level.id} at ${level.robotStart}');
      }
    }

    expect(
      offenders,
      hasLength(_startOnParcel),
      reason: offenders.length > _startOnParcel
          ? 'a level was added or changed to start with the robot on the '
                'parcel, which hides it:\n${offenders.join('\n')}'
          : 'good news, but the count above must come down to '
                '${offenders.length} so it cannot drift back up',
    );
  });
}
