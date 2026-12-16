import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/board_painter.dart';
import 'package:courier_bot/game/presentation/board_sprites.dart';
import 'package:courier_bot/theme/courier_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Proving the sprite path works before any art exists.
///
/// The tiles are being drawn elsewhere and will arrive as files dropped into
/// `assets/art/floor/`. If the pipeline is only exercised on the day they land,
/// that day becomes debugging instead of looking. So it is exercised now, with
/// a tile this test paints itself.
LevelDefinition _level() => LevelDefinition(
  schemaVersion: 2,
  id: 'sprite-pipeline',
  packId: 'test',
  title: 'Sprite pipeline',
  instruction: 'Test.',
  width: 3,
  height: 3,
  robotStart: const GridPosition(0, 0),
  robotDirection: Direction.east,
  parcelPosition: const GridPosition(1, 1),
  dockPosition: const GridPosition(2, 2),
  walls: const {},
  allowedCommands: const {RobotCommand.forward, RobotCommand.action},
  instructionLimit: 6,
  procedureSlots: 0,
  parCommands: 6,
);

/// A tile that could not be mistaken for anything the painter draws.
Future<ui.Image> _magentaTile() async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    const Rect.fromLTWH(0, 0, 64, 64),
    Paint()..color = const Color(0xFFFF00FF),
  );
  return recorder.endRecording().toImage(64, 64);
}

Future<ui.Image> _transparentAtlas(int width, int height) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawCircle(
    const Offset(100, 100),
    20,
    Paint()..color = const Color(0xFFFF00FF),
  );
  return recorder.endRecording().toImage(width, height);
}

Future<Uint8List> _render(BoardSprites sprites) async {
  final recorder = ui.PictureRecorder();
  BoardPainter(
    palette: CourierColors.standard.board,
    sprites: sprites,
    frame: BoardFrame(
      level: _level(),
      pose: const RobotPose(x: 0, y: 0, angle: 0, carrying: false),
      parcelPosition: const GridPosition(1, 1),
      delivered: false,
      trail: const [GridPosition(0, 0)],
    ),
  ).paint(Canvas(recorder), const Size(300, 300));
  final image = await recorder.endRecording().toImage(300, 300);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

void main() {
  // Rasterising a Picture is real engine work, so it only completes outside
  // the fake async zone the widget tester installs.
  testWidgets('a drawn tile actually reaches the board', (tester) async {
    await tester.runAsync(() async {
      final tile = await _magentaTile();
      final withArt = BoardSprites.forTest({
        'assets/art/floor/floor-1.png': tile,
        'assets/art/floor/floor-2.png': tile,
      });

      expect(withArt.hasFloor, isTrue);
      expect(BoardSprites.empty.hasFloor, isFalse);

      final painted = await _render(BoardSprites.empty);
      final drawn = await _render(withArt);

      // The proof is that the two renders differ. Asserting the painter "called
      // drawImage" would pass on a painter that drew it off-screen.
      expect(drawn, isNot(equals(painted)));
    });
  });

  testWidgets('accepted material atlas exposes all seven regions', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final atlas = await _transparentAtlas(1254, 1254);
      final withArt = BoardSprites.forTest({
        'assets/art/props/material-atlas.png': atlas,
      });

      expect(withArt.hasMaterials, isTrue);
      for (final material in BoardMaterialSprite.values) {
        final region = withArt.material(material);
        expect(region, isNotNull, reason: material.name);
        expect(region!.source.width, greaterThan(0), reason: material.name);
        expect(region.source.height, greaterThan(0), reason: material.name);
        expect(region.source.right, lessThanOrEqualTo(atlas.width));
        expect(region.source.bottom, lessThanOrEqualTo(atlas.height));
      }
      expect(BoardSprites.empty.hasMaterials, isFalse);
    });
  });

  testWidgets('compact material atlas exposes all seven regions', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final atlas = await _transparentAtlas(1024, 768);
      final withArt = BoardSprites.forTest({
        'assets/art/props/material-atlas-compact.png': atlas,
      });

      expect(withArt.hasCompactMaterials, isTrue);
      for (final material in BoardMaterialSprite.values) {
        final region = withArt.material(material, compact: true);
        expect(region, isNotNull, reason: material.name);
        expect(region!.source.width, greaterThan(0), reason: material.name);
        expect(region.source.height, greaterThan(0), reason: material.name);
        expect(region.source.right, lessThanOrEqualTo(atlas.width));
        expect(region.source.bottom, lessThanOrEqualTo(atlas.height));
      }
      final steel = withArt.material(BoardMaterialSprite.steel, compact: true)!;
      final balloon = withArt.material(
        BoardMaterialSprite.balloon,
        compact: true,
      )!;
      expect(steel.source.width, greaterThan(steel.source.height));
      expect(balloon.source.height, greaterThan(balloon.source.width));
      expect(BoardSprites.empty.hasCompactMaterials, isFalse);
    });
  });

  testWidgets('small objects select a near-1:1 prefiltered mip', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final atlas = await _transparentAtlas(864, 864);
      final withArt = BoardSprites.forTest({
        'assets/art/props/material-mips.png': atlas,
      });

      expect(withArt.hasMaterialMips, isTrue);
      final parcel = withArt.materialMip(
        BoardMaterialSprite.parcel,
        physicalSize: 29,
      )!;
      expect(parcel.source.width, 32);
      expect(parcel.source.height, 32);

      final paper = withArt.materialMip(
        BoardMaterialSprite.paper,
        physicalSize: 47,
      )!;
      expect(paper.source.width, 48);
      expect(paper.source.height, 48);

      final steel = withArt.materialMip(
        BoardMaterialSprite.steel,
        physicalSize: 63,
      )!;
      expect(steel.source.width, 76);
      expect(steel.source.height, 64);
      expect(steel.source.left, steel.source.left.roundToDouble());
      expect(steel.source.top, steel.source.top.roundToDouble());
      expect(steel.source.right, lessThanOrEqualTo(atlas.width));
      expect(steel.source.bottom, lessThanOrEqualTo(atlas.height));

      final ice = withArt.materialMip(
        BoardMaterialSprite.ice,
        physicalSize: 31,
      )!;
      expect(ice.source.width, 32);
      expect(ice.source.height, 32);
      expect(ice.source.top, greaterThanOrEqualTo(432));
      expect(ice.source.bottom, lessThanOrEqualTo(atlas.height));

      expect(
        withArt.materialMip(BoardMaterialSprite.wall, physicalSize: 32),
        isNull,
      );
      expect(
        withArt.materialMip(BoardMaterialSprite.parcel, physicalSize: 129),
        isNull,
      );
      expect(BoardSprites.empty.hasMaterialMips, isFalse);
    });
  });

  testWidgets('turntable atlas exposes a base and one disc per turn sense', (
    tester,
  ) async {
    await tester.runAsync(() async {
      // The shipped sizes: one row of three 512 px layers, and three rows of
      // six 144 px mip cells. A taller stand-in would let a layer read from
      // below the real sheet pass the bounds checks.
      final detailed = await _transparentAtlas(1536, 512);
      final mips = await _transparentAtlas(864, 432);
      final withArt = BoardSprites.forTest({
        'assets/art/props/turntable-atlas.png': detailed,
        'assets/art/props/turntable-mips.png': mips,
      });

      expect(withArt.hasTurntables, isTrue);
      for (final sprite in BoardTurntableSprite.values) {
        final full = withArt.turntable(sprite, physicalSize: 256)!;
        expect(full.image, same(detailed), reason: sprite.name);
        expect(full.source.width, 512, reason: sprite.name);
        expect(full.source.height, 512, reason: sprite.name);
        expect(full.source.right, lessThanOrEqualTo(detailed.width));
        expect(full.source.bottom, lessThanOrEqualTo(detailed.height));

        final phone = withArt.turntable(sprite, physicalSize: 29)!;
        expect(phone.image, same(mips), reason: sprite.name);
        expect(phone.source.width, 32, reason: sprite.name);
        expect(phone.source.height, 32, reason: sprite.name);
        expect(phone.source.right, lessThanOrEqualTo(mips.width));
        expect(phone.source.bottom, lessThanOrEqualTo(mips.height));
      }
      expect(BoardSprites.empty.hasTurntables, isFalse);
    });
  });

  testWidgets('dock and flattened paper select their own physical-size mips', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final dockAtlas = await _transparentAtlas(1728, 288);
      final paperAtlas = await _transparentAtlas(864, 144);
      final withArt = BoardSprites.forTest({
        'assets/art/props/dock-mips.png': dockAtlas,
        'assets/art/props/paper-flat-mips.png': paperAtlas,
      });

      expect(withArt.hasDock, isTrue);
      expect(withArt.hasFlattenedPaper, isTrue);

      final phoneDock = withArt.dock(physicalSize: 53)!;
      expect(phoneDock.source.width, 64);
      expect(phoneDock.source.height, 64);
      expect(phoneDock.source.right, lessThanOrEqualTo(dockAtlas.width));
      expect(phoneDock.source.bottom, lessThanOrEqualTo(dockAtlas.height));

      final largeDock = withArt.dock(physicalSize: 400)!;
      expect(largeDock.source.width, 256);
      expect(largeDock.source.height, 256);

      final phonePaper = withArt.flattenedPaper(physicalSize: 31)!;
      expect(phonePaper.source.width, 32);
      expect(phonePaper.source.height, 32);
      expect(phonePaper.source.right, lessThanOrEqualTo(paperAtlas.width));
      expect(phonePaper.source.bottom, lessThanOrEqualTo(paperAtlas.height));

      expect(BoardSprites.empty.hasDock, isFalse);
      expect(BoardSprites.empty.hasFlattenedPaper, isFalse);
    });
  });

  testWidgets('raster robot selects a physical-size mip', (tester) async {
    await tester.runAsync(() async {
      final atlas = await _transparentAtlas(1728, 288);
      final damagedAtlas = await _transparentAtlas(1728, 288);
      final withArt = BoardSprites.forTest({
        'assets/art/robot/robot-mips.png': atlas,
        'assets/art/robot/robot-damaged-mips.png': damagedAtlas,
      });

      expect(withArt.hasRobot, isTrue);
      expect(withArt.hasDamagedRobot, isTrue);
      final phone = withArt.robot(physicalWidth: 53)!;
      expect(phone.source.width, 64);
      expect(phone.source.height, 65);
      expect(phone.source.left, phone.source.left.roundToDouble());
      expect(phone.source.top, phone.source.top.roundToDouble());
      final enlarged = withArt.robot(physicalWidth: 400)!;
      expect(enlarged.source.width, 256);
      expect(enlarged.source.height, 261);
      expect(enlarged.source.right, lessThanOrEqualTo(atlas.width));
      expect(enlarged.source.bottom, lessThanOrEqualTo(atlas.height));
      final damaged = withArt.damagedRobot(physicalWidth: 53)!;
      expect(damaged.image, same(damagedAtlas));
      expect(damaged.source.width, 64);
      expect(damaged.source.height, 65);
      expect(BoardSprites.empty.hasRobot, isFalse);
      expect(BoardSprites.empty.hasDamagedRobot, isFalse);
    });
  });

  testWidgets('a board with no art still renders', (tester) async {
    // The normal state while the set is being drawn, and the one that must
    // never throw: a half-finished set degrades one cell type at a time.
    await tester.runAsync(() async {
      expect(await _render(BoardSprites.empty), isNotEmpty);
    });
  });
}
