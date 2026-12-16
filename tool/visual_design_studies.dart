import 'dart:math' as math;

import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/board_decor.dart';
import 'package:courier_bot/game/presentation/board_painter.dart';
import 'package:courier_bot/game/presentation/board_sprites.dart';
import 'package:courier_bot/theme/courier_colors.dart';
import 'package:flutter/material.dart';

/// Design-only surfaces for future mechanics. They deliberately contain no
/// simulator or level-schema behaviour; their job is to make the 29dp visual
/// contract reviewable before any rule is accepted.
class FutureTileVocabularyStudy extends StatelessWidget {
  const FutureTileVocabularyStudy({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    return _StudyPage(
      eyebrow: '29dp CELL TEST',
      title: 'Shape before colour',
      description:
          'Ice, sand, ×2 and belt share one row at their real narrow-phone '
          'size. The lower rows test fog memory, paired cells and hazards.',
      child: Column(
        children: [
          Center(
            child: SizedBox(
              width: 290,
              height: 87,
              child: CustomPaint(painter: FutureTileVocabularyPainter(colors)),
            ),
          ),
          const SizedBox(height: 14),
          const Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: [
              _StudyLegend('ICE — slick puddle'),
              _StudyLegend('SAND — dune ridge'),
              _StudyLegend('×2 — twin launch chevrons'),
              _StudyLegend('BELT — full roller bed'),
              _StudyLegend('FOG — cloud / corner memory'),
              _StudyLegend('BUTTON + DOOR — same diamond'),
            ],
          ),
        ],
      ),
    );
  }
}

/// The real board painter, forced to show every shipped material and every
/// ambient object in one frame. This is an art-review surface, not a level.
class BoardMaterialInventoryStudy extends StatelessWidget {
  const BoardMaterialInventoryStudy({required this.sprites, super.key});

  final BoardSprites sprites;

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    final level = LevelDefinition(
      schemaVersion: 4,
      id: 'art-material-inventory',
      packId: 'tool',
      title: 'Material inventory',
      instruction: 'Art review only',
      width: 5,
      height: 4,
      robotStart: const GridPosition(1, 3),
      robotDirection: Direction.east,
      parcelPosition: const GridPosition(4, 2),
      dockPosition: const GridPosition(4, 3),
      walls: {const GridPosition(0, 1)},
      allowedCommands: const {RobotCommand.forward, RobotCommand.action},
      instructionLimit: 4,
      procedureSlots: 0,
      parCommands: 4,
      ice: {const GridPosition(0, 0), const GridPosition(1, 0)},
      conveyors: {
        const GridPosition(2, 0): Direction.east,
        const GridPosition(3, 0): Direction.south,
      },
      balloons: {const GridPosition(4, 0)},
    );
    final frame = BoardFrame(
      level: level,
      pose: const RobotPose(
        x: 2.05,
        y: 2.75,
        angle: math.pi / 2,
        carrying: false,
      ),
      parcelPosition: level.parcelPosition,
      delivered: false,
      trail: const [GridPosition(1, 3), GridPosition(2, 3)],
      motion: 0.68,
      moving: true,
      decor: const BoardDecor([
        DecorItem(
          cell: GridPosition(0, 2),
          kind: DecorKind.paper,
          dx: 0.27,
          dy: 0.25,
          variant: 2,
        ),
        DecorItem(
          cell: GridPosition(2, 1),
          kind: DecorKind.bolt,
          dx: 0.25,
          dy: -0.24,
          variant: 1,
        ),
        DecorItem(
          cell: GridPosition(3, 2),
          kind: DecorKind.critter,
          dx: 0.27,
          dy: 0.26,
          variant: 0,
        ),
      ]),
    );
    return _StudyPage(
      eyebrow: 'REAL BOARD PAINTER · MOTION 68%',
      title: 'Generated steel, paper and life',
      description:
          'The accepted floor and light carry the generated steel bolt and '
          'nut, paper ball, ice, belts, balloon, wall and parcel beside the '
          'painted spider and dock.',
      child: AspectRatio(
        aspectRatio: 5 / 4,
        child: CustomPaint(
          painter: BoardPainter(
            palette: colors.board,
            sprites: sprites,
            devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
            frame: frame,
          ),
        ),
      ),
    );
  }
}

/// Comfortable-scale review of the design-only vocabulary. The companion
/// 29dp study remains the legibility gate; this one exposes material detail.
class SpecializedTileDetailStudy extends StatelessWidget {
  const SpecializedTileDetailStudy({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    return _StudyPage(
      eyebrow: 'FUTURE CELLS · MATERIAL STUDY',
      title: 'Every rule has a silhouette',
      description:
          'Ice, sand, charge, belt; turntable, two fog states, one-way floor; '
          'paired portals, button, door and pit. The last row repeats moving '
          'parts at another phase.',
      child: SizedBox(
        width: double.infinity,
        height: 344,
        child: CustomPaint(painter: SpecializedTileDetailPainter(colors)),
      ),
    );
  }
}

class ThreeRowProgramStudy extends StatelessWidget {
  const ThreeRowProgramStudy({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    return _StudyPage(
      eyebrow: '360×640 · TEXT 1.3×',
      title: 'Three rows, still one flat program',
      description:
          'Shared chrome replaces three separate cards. Labels become a '
          '44dp rail, slots become 38–40dp, and only the selected row is tinted.',
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: 142,
            child: CustomPaint(
              painter: ThreeRowProgramPainter(
                colors,
                textScale: MediaQuery.textScalerOf(context).scale(1),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '[2] remains a normal slot in P1. While it runs, that slot keeps '
            'an accent pin and the P2 rail/active slot light up — no tree and '
            'no expanded call stack.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colors.textSecondary,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class DualStatusLineStudy extends StatelessWidget {
  const DualStatusLineStudy({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    return _StudyPage(
      eyebrow: 'SIMULTANEOUS STATE',
      title: 'Parcel and charge stay visible',
      description:
          'The live message remains flexible. Two compact trailing chips own '
          'durable state; charge is numeric because one, two and three pickups '
          'mean ×2, ×4 and ×8.',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.outline),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, size: 18, color: colors.textSecondary),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                'Ready',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 6),
            _StudyChip(
              icon: Icons.inventory_2_outlined,
              label: 'To collect',
              color: colors.parcelAccent,
            ),
            const SizedBox(width: 5),
            _ChargeChip(colors: colors, multiplier: 2),
          ],
        ),
      ),
    );
  }
}

class WideBoardStageStudy extends StatelessWidget {
  const WideBoardStageStudy({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    return _StudyPage(
      eyebrow: '4×3 COMPOSITION',
      title: 'One useful gutter, not two dead bands',
      description:
          'A width-bound board attaches to the objective above. The remaining '
          'height becomes one lower reserve that the P2 console can consume, '
          'instead of making the playable plate float in the middle.',
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: 292,
            child: CustomPaint(painter: WideBoardStagePainter(colors)),
          ),
          const SizedBox(height: 8),
          Text(
            'No scenery is added around the grid: decorative pseudo-cells '
            'would make the board harder to parse.',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _StudyPage extends StatelessWidget {
  const _StudyPage({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.child,
  });

  final String eyebrow;
  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    final theme = Theme.of(context);
    return ColoredBox(
      color: colors.background,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.accent,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 22),
              Expanded(
                child: Align(alignment: Alignment.topCenter, child: child),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudyLegend extends StatelessWidget {
  const _StudyLegend(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    return Text(
      label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: colors.textSecondary,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _StudyChip extends StatelessWidget {
  const _StudyChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChargeChip extends StatelessWidget {
  const _ChargeChip({required this.colors, required this.multiplier});

  final CourierColors colors;
  final int multiplier;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Forward charge times $multiplier',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(5, 3, 7, 3),
        decoration: BoxDecoration(
          color: colors.accentSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.accent),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 15,
              height: 16,
              child: CustomPaint(painter: _ChargeBoltPainter(colors.accent)),
            ),
            const SizedBox(width: 2),
            Text(
              '×$multiplier',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: colors.accent,
                fontWeight: FontWeight.w900,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChargeBoltPainter extends CustomPainter {
  const _ChargeBoltPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.58, 0)
      ..lineTo(size.width * 0.14, size.height * 0.58)
      ..lineTo(size.width * 0.48, size.height * 0.58)
      ..lineTo(size.width * 0.32, size.height)
      ..lineTo(size.width * 0.9, size.height * 0.38)
      ..lineTo(size.width * 0.56, size.height * 0.38)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ChargeBoltPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class FutureTileVocabularyPainter extends CustomPainter {
  const FutureTileVocabularyPainter(this.colors, {this.phase = 0.62});

  final CourierColors colors;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = math.min(size.width / 10, size.height / 3);
    final origin = Offset(
      (size.width - cell * 10) / 2,
      (size.height - cell * 3) / 2,
    );
    final board = Rect.fromLTWH(origin.dx, origin.dy, cell * 10, cell * 3);
    final radius = Radius.circular(cell * 0.12);

    canvas.drawRRect(
      RRect.fromRectAndRadius(board.shift(Offset(0, cell * 0.08)), radius),
      Paint()..color = colors.board.shadow,
    );
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(board, radius));
    for (var y = 0; y < 3; y++) {
      for (var x = 0; x < 10; x++) {
        final rect = _cell(origin, cell, x, y);
        final base = (x + y).isEven ? colors.board.cell : colors.board.cellAlt;
        canvas.drawRect(rect, _gradient(rect, base));
        canvas.drawRect(
          rect,
          Paint()
            ..color = colors.board.gridLine
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(0.8, cell * 0.035),
        );
      }
    }

    _ice(canvas, _cell(origin, cell, 0, 0), cell);
    _sand(canvas, _cell(origin, cell, 1, 0), cell);
    _booster(canvas, _cell(origin, cell, 2, 0), cell);
    _belt(canvas, _cell(origin, cell, 3, 0), cell);
    _turntable(canvas, _cell(origin, cell, 1, 1), cell);
    _fogUnseen(canvas, _cell(origin, cell, 3, 1), cell);
    _fogSeen(canvas, _cell(origin, cell, 4, 1), cell);
    _button(canvas, _cell(origin, cell, 6, 1), cell);
    _oneWay(canvas, _cell(origin, cell, 8, 1), cell);
    _portal(canvas, _cell(origin, cell, 0, 2), cell, turns: 0);
    _pit(canvas, _cell(origin, cell, 4, 2), cell);
    _portal(canvas, _cell(origin, cell, 7, 2), cell, turns: 2);
    _door(canvas, _cell(origin, cell, 9, 2), cell);

    // Route ownership stays in the centre; visited fog is remembered only by
    // corner wisps, so the two states cannot become a pair of competing trails.
    final fog = _cell(origin, cell, 4, 1);
    canvas.drawLine(
      Offset(fog.left - cell * 0.18, fog.center.dy),
      Offset(fog.right + cell * 0.18, fog.center.dy),
      Paint()
        ..color = colors.board.cell
        ..strokeWidth = math.max(3, cell * 0.18)
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(fog.left - cell * 0.18, fog.center.dy),
      Offset(fog.right + cell * 0.18, fog.center.dy),
      Paint()
        ..color = colors.board.trail
        ..strokeWidth = math.max(1.5, cell * 0.07)
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
    canvas.drawRRect(
      RRect.fromRectAndRadius(board, radius),
      Paint()
        ..color = colors.board.plateEdge
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.3, cell * 0.055),
    );
  }

  Rect _cell(Offset origin, double c, int x, int y) {
    return Rect.fromLTWH(origin.dx + x * c, origin.dy + y * c, c, c);
  }

  Paint _gradient(Rect rect, Color color) {
    return Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(color, colors.surface, 0.16)!,
          color,
          Color.lerp(color, colors.outline, 0.1)!,
        ],
      ).createShader(rect);
  }

  void _ice(Canvas canvas, Rect r, double c) {
    final p = Path()
      ..moveTo(r.left + c * 0.08, r.top + c * 0.42)
      ..quadraticBezierTo(
        r.left + c * 0.18,
        r.top + c * 0.12,
        r.left + c * 0.48,
        r.top + c * 0.18,
      )
      ..quadraticBezierTo(
        r.right - c * 0.04,
        r.top + c * 0.16,
        r.right - c * 0.08,
        r.top + c * 0.48,
      )
      ..quadraticBezierTo(
        r.right - c * 0.08,
        r.bottom - c * 0.12,
        r.left + c * 0.38,
        r.bottom - c * 0.08,
      )
      ..quadraticBezierTo(
        r.left + c * 0.04,
        r.bottom - c * 0.16,
        r.left + c * 0.08,
        r.top + c * 0.42,
      )
      ..close();
    canvas
      ..drawPath(
        p,
        Paint()
          ..color = colors.board.iceEdge.withValues(alpha: 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2, c * 0.09)
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(p, _gradient(r, colors.board.iceFill))
      ..drawPath(
        p,
        Paint()
          ..color = colors.board.iceEdge
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, c * 0.055),
      );
    final sheen = Paint()
      ..color = colors.board.iceSheen
      ..strokeWidth = math.max(1.4, c * 0.07)
      ..strokeCap = StrokeCap.round;
    final drift = (phase - 0.5) * c * 0.12;
    canvas
      ..drawLine(
        Offset(r.left + c * 0.19 + drift, r.top + c * 0.35),
        Offset(r.left + c * 0.55 + drift, r.top + c * 0.2),
        sheen,
      )
      ..drawLine(
        Offset(r.left + c * 0.48 + drift, r.bottom - c * 0.2),
        Offset(r.right - c * 0.14 + drift, r.top + c * 0.5),
        sheen,
      )
      ..drawPath(
        Path()
          ..moveTo(r.left + c * 0.36, r.top + c * 0.56)
          ..lineTo(r.left + c * 0.46, r.top + c * 0.48)
          ..lineTo(r.left + c * 0.52, r.top + c * 0.58)
          ..lineTo(r.left + c * 0.63, r.top + c * 0.52)
          ..moveTo(r.left + c * 0.46, r.top + c * 0.48)
          ..lineTo(r.left + c * 0.43, r.top + c * 0.4),
        Paint()
          ..color = colors.board.iceEdge.withValues(alpha: 0.64)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.7, c * 0.025)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
  }

  void _sand(Canvas canvas, Rect r, double c) {
    final sand = Color.lerp(colors.surfaceMuted, colors.parcelAccent, 0.24)!;
    final settle = math.sin(phase * math.pi) * c * 0.018;
    final p = Path()
      ..moveTo(r.left + c * 0.05, r.bottom - c * 0.08)
      ..lineTo(r.left + c * 0.05, r.top + c * 0.56)
      ..quadraticBezierTo(
        r.left + c * 0.2,
        r.top + c * 0.27 + settle,
        r.left + c * 0.42,
        r.top + c * 0.52 + settle,
      )
      ..quadraticBezierTo(
        r.left + c * 0.66,
        r.top + c * 0.8 - settle,
        r.right - c * 0.05,
        r.top + c * 0.45 + settle,
      )
      ..lineTo(r.right - c * 0.05, r.bottom - c * 0.08)
      ..close();
    canvas
      ..drawPath(p, _gradient(r, sand))
      ..drawPath(
        p,
        Paint()
          ..color = colors.outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, c * 0.055)
          ..strokeJoin = StrokeJoin.round,
      );
    final ridge = Rect.fromLTWH(
      r.left + c * 0.15,
      r.top + c * 0.45 + settle,
      c * 0.48,
      c * 0.28,
    );
    canvas
      ..drawArc(
        ridge,
        0.1,
        math.pi * 0.72,
        false,
        Paint()
          ..color = Color.lerp(sand, colors.outline, 0.35)!
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, c * 0.04),
      )
      ..drawArc(
        ridge.shift(Offset(-c * 0.008, -c * 0.025)),
        0.16,
        math.pi * 0.58,
        false,
        Paint()
          ..color = Color.lerp(sand, colors.surface, 0.5)!
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.65, c * 0.018)
          ..strokeCap = StrokeCap.round,
      );
    final grain = Paint()
      ..color = Color.lerp(sand, colors.outline, 0.3)!.withValues(alpha: 0.62);
    for (final point in <Offset>[
      const Offset(0.18, 0.73),
      const Offset(0.29, 0.82),
      const Offset(0.51, 0.7),
      const Offset(0.63, 0.84),
      const Offset(0.76, 0.66),
      const Offset(0.86, 0.81),
    ]) {
      canvas.drawCircle(
        Offset(r.left + c * point.dx, r.top + c * point.dy),
        math.max(0.65, c * 0.012),
        grain,
      );
    }
  }

  void _booster(Canvas canvas, Rect r, double c) {
    final pulse = math.sin(phase * math.pi) * c * 0.026;
    Path chevron(double left) => Path()
      ..moveTo(r.left + c * left, r.top + c * 0.18)
      ..lineTo(r.left + c * (left + 0.32), r.center.dy)
      ..lineTo(r.left + c * left, r.bottom - c * 0.18)
      ..lineTo(r.left + c * (left + 0.17), r.bottom - c * 0.18)
      ..lineTo(r.left + c * (left + 0.49), r.center.dy)
      ..lineTo(r.left + c * (left + 0.17), r.top + c * 0.18)
      ..close();

    // Two physically separate wedges are the accelerator's silhouette. A
    // single thick arrow collapses to the same read as a one-way tile at 29dp.
    for (final left in [0.03, 0.39]) {
      final arrow = chevron(left).shift(Offset(pulse, 0));
      canvas
        ..drawPath(
          arrow,
          Paint()
            ..color = colors.accent.withValues(alpha: 0.16)
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(2.5, c * 0.13)
            ..strokeJoin = StrokeJoin.round,
        )
        ..drawPath(
          arrow.shift(Offset(c * 0.035, c * 0.055)),
          Paint()..color = colors.board.shadow,
        )
        ..drawPath(arrow, _gradient(r, colors.accent))
        ..drawPath(
          arrow,
          Paint()
            ..color = colors.outline
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.1, c * 0.05)
            ..strokeJoin = StrokeJoin.round,
        )
        ..drawLine(
          Offset(r.left + c * (left + 0.055) + pulse, r.top + c * 0.22),
          Offset(r.left + c * (left + 0.17) + pulse, r.top + c * 0.22),
          Paint()
            ..color = Color.lerp(colors.accent, colors.surface, 0.62)!
            ..strokeWidth = math.max(0.65, c * 0.018)
            ..strokeCap = StrokeCap.round,
        );
    }
  }

  void _belt(Canvas canvas, Rect r, double c) {
    final bed = RRect.fromRectAndRadius(
      r.deflate(c * 0.055),
      Radius.circular(c * 0.14),
    );
    final belt = RRect.fromRectAndRadius(
      r.deflate(c * 0.115),
      Radius.circular(c * 0.085),
    );
    canvas
      ..drawRRect(bed, _gradient(r, colors.board.beltEdge))
      ..drawRRect(belt, _gradient(r, colors.board.beltFill))
      ..save()
      ..clipRRect(belt);
    const spacing = 0.18;
    final advance = phase * spacing;
    for (var index = -3; index <= 3; index++) {
      final raw = index * spacing + advance;
      final offset = ((raw + 0.45) % 0.9) - 0.45;
      final x = r.center.dx + c * offset;
      canvas
        ..drawLine(
          Offset(x + c * 0.012, r.top + c * 0.13),
          Offset(x + c * 0.012, r.bottom - c * 0.13),
          Paint()
            ..color = Color.lerp(colors.board.beltSlat, colors.outline, 0.34)!
            ..strokeWidth = math.max(1.3, c * 0.056)
            ..strokeCap = StrokeCap.round,
        )
        ..drawLine(
          Offset(x - c * 0.008, r.top + c * 0.14),
          Offset(x - c * 0.008, r.bottom - c * 0.14),
          Paint()
            ..color = Color.lerp(colors.board.beltSlat, colors.surface, 0.24)!
            ..strokeWidth = math.max(0.65, c * 0.017)
            ..strokeCap = StrokeCap.round,
        );
    }
    canvas.restore();
    final arrow = Path()
      ..moveTo(r.left + c * 0.24, r.center.dy)
      ..lineTo(r.right - c * 0.25, r.center.dy)
      ..moveTo(r.right - c * 0.42, r.top + c * 0.32)
      ..lineTo(r.right - c * 0.22, r.center.dy)
      ..lineTo(r.right - c * 0.42, r.bottom - c * 0.32);
    canvas
      ..drawPath(
        arrow.shift(Offset(c * 0.012, c * 0.018)),
        Paint()
          ..color = colors.outline.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2, c * 0.092)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(
        arrow,
        Paint()
          ..color = colors.board.beltArrow
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.8, c * 0.078)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    for (final point in <Offset>[
      const Offset(0.08, 0.13),
      const Offset(0.92, 0.13),
      const Offset(0.08, 0.87),
      const Offset(0.92, 0.87),
    ]) {
      final center = Offset(r.left + c * point.dx, r.top + c * point.dy);
      canvas
        ..drawCircle(
          center,
          c * 0.025,
          Paint()..color = colors.board.litterMetal,
        )
        ..drawCircle(
          center - Offset(c * 0.005, c * 0.006),
          c * 0.007,
          Paint()..color = colors.surface,
        );
    }
  }

  void _turntable(Canvas canvas, Rect r, double c) {
    final center = r.center;
    final disc = Rect.fromCircle(center: center, radius: c * 0.37);
    canvas
      ..drawCircle(
        center + Offset(0, c * 0.06),
        c * 0.37,
        Paint()..color = colors.board.shadow,
      )
      ..drawCircle(center, c * 0.37, _gradient(disc, colors.board.litterMetal))
      ..drawCircle(
        center,
        c * 0.37,
        Paint()
          ..color = colors.outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, c * 0.055),
      )
      ..drawCircle(
        center,
        c * 0.27,
        Paint()
          ..color = colors.outline.withValues(alpha: 0.32)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.7, c * 0.022),
      )
      ..drawCircle(
        center,
        c * 0.065,
        _gradient(
          Rect.fromCircle(center: center, radius: c * 0.065),
          colors.board.litterBrass,
        ),
      );
    for (var i = 0; i < 4; i++) {
      final angle = i * math.pi / 2;
      final at = center + Offset(math.cos(angle), math.sin(angle)) * c * 0.37;
      canvas.drawCircle(at, c * 0.07, Paint()..color = colors.outline);
    }
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: c * 0.2),
      math.pi * 1.05 + phase * math.pi / 2,
      math.pi * 1.2,
      false,
      Paint()
        ..color = colors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, c * 0.075)
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: c * 0.205),
      math.pi * 1.05 + phase * math.pi / 2,
      math.pi * 0.42,
      false,
      Paint()
        ..color = Color.lerp(colors.accent, colors.surface, 0.58)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.65, c * 0.019)
        ..strokeCap = StrokeCap.round,
    );
  }

  Path _cloud(Rect r, double c) {
    return Path()
      ..moveTo(r.left + c * 0.12, r.bottom - c * 0.28)
      ..quadraticBezierTo(
        r.left + c * 0.02,
        r.center.dy,
        r.left + c * 0.24,
        r.center.dy - c * 0.08,
      )
      ..quadraticBezierTo(
        r.left + c * 0.24,
        r.top + c * 0.14,
        r.left + c * 0.52,
        r.top + c * 0.26,
      )
      ..quadraticBezierTo(
        r.right - c * 0.2,
        r.top + c * 0.14,
        r.right - c * 0.18,
        r.center.dy - c * 0.02,
      )
      ..quadraticBezierTo(
        r.right + c * 0.02,
        r.center.dy + c * 0.02,
        r.right - c * 0.12,
        r.bottom - c * 0.25,
      )
      ..close();
  }

  void _fogUnseen(Canvas canvas, Rect r, double c) {
    final drift = math.sin(phase * math.pi * 2) * c * 0.014;
    final cloud = _cloud(r, c).shift(Offset(drift, -drift * 0.45));
    canvas
      ..drawPath(
        cloud.shift(Offset(c * 0.018, c * 0.045)),
        Paint()..color = colors.board.shadow,
      )
      ..drawPath(cloud, _gradient(r, colors.surface.withValues(alpha: 0.96)))
      ..drawPath(
        cloud,
        Paint()
          ..color = colors.textSecondary
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, c * 0.055),
      )
      ..drawArc(
        Rect.fromLTWH(
          r.left + c * 0.22 + drift,
          r.top + c * 0.22,
          c * 0.34,
          c * 0.24,
        ),
        math.pi * 1.08,
        math.pi * 0.62,
        false,
        Paint()
          ..color = colors.surface
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.7, c * 0.022)
          ..strokeCap = StrokeCap.round,
      );
    canvas.drawCircle(
      r.center,
      c * 0.075,
      Paint()..color = colors.textSecondary,
    );
  }

  void _fogSeen(Canvas canvas, Rect r, double c) {
    final drift = math.sin(phase * math.pi * 2) * c * 0.018;
    final wisps = Paint()
      ..color = colors.textSecondary.withValues(alpha: 0.58)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.1, c * 0.05)
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawArc(
        Rect.fromLTWH(
          r.left + c * 0.08 + drift,
          r.top + c * 0.08,
          c * 0.34,
          c * 0.3,
        ),
        math.pi,
        math.pi * 0.8,
        false,
        wisps,
      )
      ..drawArc(
        Rect.fromLTWH(
          r.right - c * 0.42 - drift,
          r.bottom - c * 0.38,
          c * 0.34,
          c * 0.3,
        ),
        0,
        math.pi * 0.8,
        false,
        wisps,
      )
      ..drawArc(
        Rect.fromLTWH(
          r.left + c * 0.15 + drift,
          r.top + c * 0.13,
          c * 0.22,
          c * 0.18,
        ),
        math.pi * 1.06,
        math.pi * 0.45,
        false,
        Paint()
          ..color = colors.surface.withValues(alpha: 0.78)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.65, c * 0.018)
          ..strokeCap = StrokeCap.round,
      );
  }

  Path _diamond(Rect r, double c, [double scale = 1]) {
    final rx = c * 0.31 * scale;
    final ry = c * 0.27 * scale;
    return Path()
      ..moveTo(r.center.dx, r.center.dy - ry)
      ..lineTo(r.center.dx + rx, r.center.dy)
      ..lineTo(r.center.dx, r.center.dy + ry)
      ..lineTo(r.center.dx - rx, r.center.dy)
      ..close();
  }

  void _button(Canvas canvas, Rect r, double c) {
    final press = math.sin(phase * math.pi) * c * 0.018;
    final base = _diamond(r, c, 1.12);
    final mark = _diamond(r, c, 0.82).shift(Offset(0, press));
    canvas
      ..drawPath(
        base.shift(Offset(0, c * 0.075)),
        Paint()..color = colors.board.shadow,
      )
      ..drawPath(base, _gradient(r, colors.board.litterMetal))
      ..drawPath(
        base,
        Paint()
          ..color = colors.outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, c * 0.055),
      )
      ..drawPath(
        mark.shift(Offset(0, c * 0.026)),
        Paint()..color = Color.lerp(colors.dockAccent, colors.outline, 0.36)!,
      )
      ..drawPath(mark, _gradient(r, colors.dockAccent))
      ..drawPath(
        mark,
        Paint()
          ..color = colors.outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.9, c * 0.032),
      )
      ..drawPath(
        _diamond(r, c, 0.36).shift(Offset(0, press)),
        Paint()..color = colors.surface,
      );
    for (final dx in <double>[-0.31, 0.31]) {
      canvas.drawCircle(
        Offset(r.center.dx + c * dx, r.center.dy),
        c * 0.024,
        Paint()..color = colors.outline.withValues(alpha: 0.7),
      );
    }
  }

  void _door(Canvas canvas, Rect r, double c) {
    final frame = RRect.fromRectAndRadius(
      Rect.fromLTWH(r.left + c * 0.12, r.top + c * 0.04, c * 0.76, c * 0.9),
      Radius.circular(c * 0.08),
    );
    final door = RRect.fromRectAndRadius(
      frame.outerRect.deflate(c * 0.095),
      Radius.circular(c * 0.045),
    );
    canvas
      ..drawRRect(
        frame.shift(Offset(0, c * 0.075)),
        Paint()..color = colors.board.shadow,
      )
      ..drawRRect(frame, _gradient(r, colors.board.litterMetal))
      ..drawRRect(
        frame,
        Paint()
          ..color = colors.outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.3, c * 0.06),
      )
      ..drawRRect(door, _gradient(r, colors.board.wallFront))
      ..drawRRect(
        door,
        Paint()
          ..color = colors.outline.withValues(alpha: 0.74)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.8, c * 0.03),
      )
      ..drawLine(
        Offset(door.left + c * 0.05, door.top + c * 0.04),
        Offset(door.right - c * 0.05, door.top + c * 0.04),
        Paint()
          ..color = Color.lerp(colors.board.wallFront, colors.surface, 0.45)!
          ..strokeWidth = math.max(0.65, c * 0.018)
          ..strokeCap = StrokeCap.round,
      )
      ..drawPath(_diamond(r, c, 0.46), Paint()..color = colors.surface)
      ..drawPath(
        _diamond(r, c, 0.46),
        Paint()
          ..color = colors.outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.75, c * 0.025),
      );
    for (final x in <double>[frame.left + c * 0.055, frame.right - c * 0.055]) {
      for (final y in <double>[frame.top + c * 0.08, frame.bottom - c * 0.08]) {
        canvas.drawCircle(
          Offset(x, y),
          c * 0.021,
          Paint()..color = colors.outline.withValues(alpha: 0.76),
        );
      }
    }
  }

  void _oneWay(Canvas canvas, Rect r, double c) {
    final channel = Path()
      ..moveTo(r.left + c * 0.18, r.top + c * 0.18)
      ..lineTo(r.left + c * 0.18, r.bottom - c * 0.18)
      ..lineTo(r.right - c * 0.18, r.bottom - c * 0.18);
    canvas
      ..drawPath(
        channel.shift(Offset(c * 0.02, c * 0.045)),
        Paint()
          ..color = colors.board.shadow
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2.5, c * 0.15)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(
        channel,
        Paint()
          ..color = colors.outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2.2, c * 0.115)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(
        channel.shift(Offset(-c * 0.014, -c * 0.014)),
        Paint()
          ..color = Color.lerp(colors.board.litterMetal, colors.surface, 0.32)!
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.75, c * 0.027)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    final arrow = Path()
      ..moveTo(r.left + c * 0.33, r.center.dy)
      ..lineTo(r.right - c * 0.2, r.center.dy)
      ..moveTo(r.right - c * 0.4, r.top + c * 0.3)
      ..lineTo(r.right - c * 0.18, r.center.dy)
      ..lineTo(r.right - c * 0.4, r.bottom - c * 0.3);
    canvas
      ..drawPath(
        arrow.shift(Offset(c * 0.012, c * 0.018)),
        Paint()
          ..color = colors.outline.withValues(alpha: 0.62)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.9, c * 0.09)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(
        arrow,
        Paint()
          ..color = colors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.6, c * 0.071)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
  }

  void _portal(Canvas canvas, Rect r, double c, {required int turns}) {
    final center = r.center;
    final outer = Rect.fromCircle(center: center, radius: c * 0.36);
    final inner = Rect.fromCircle(center: center, radius: c * 0.245);
    canvas
      ..drawOval(
        outer.shift(Offset(c * 0.018, c * 0.05)),
        Paint()..color = colors.board.shadow,
      )
      ..drawOval(outer, _gradient(outer, colors.board.litterMetal))
      ..drawCircle(
        center,
        c * 0.36,
        Paint()
          ..color = colors.outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.1, c * 0.045),
      )
      ..drawOval(
        inner,
        Paint()
          ..shader = RadialGradient(
            colors: [
              colors.accentSurface,
              Color.lerp(colors.accentSurface, colors.accent, 0.38)!,
              Color.lerp(colors.accent, colors.outline, 0.42)!,
            ],
          ).createShader(inner),
      )
      ..drawCircle(
        center,
        c * 0.255,
        Paint()
          ..color = colors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.4, c * 0.06),
      )
      ..drawArc(
        Rect.fromCircle(center: center, radius: c * 0.145),
        turns * math.pi / 2 + phase * math.pi * 2,
        math.pi * 1.35,
        false,
        Paint()
          ..color = colors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.4, c * 0.065)
          ..strokeCap = StrokeCap.round,
      )
      ..drawCircle(
        center +
            Offset(
              math.cos(turns * math.pi / 2 + phase * math.pi * 2) * c * 0.07,
              math.sin(turns * math.pi / 2 + phase * math.pi * 2) * c * 0.07,
            ),
        c * 0.025,
        Paint()..color = colors.surface,
      );
    // Matching double notches are the pair ID in greyscale.
    for (final angle in [-math.pi / 2, math.pi / 2]) {
      final a = angle + turns * math.pi / 2;
      final at = center + Offset(math.cos(a), math.sin(a)) * c * 0.34;
      canvas
        ..drawCircle(at, c * 0.064, Paint()..color = colors.outline)
        ..drawCircle(at, c * 0.04, Paint()..color = colors.surface);
    }
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: c * 0.32),
      math.pi * 1.05,
      math.pi * 0.55,
      false,
      Paint()
        ..color = colors.surface.withValues(alpha: 0.68)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.65, c * 0.018)
        ..strokeCap = StrokeCap.round,
    );
  }

  void _pit(Canvas canvas, Rect r, double c) {
    final lip = Path()
      ..moveTo(r.left + c * 0.08, r.center.dy)
      ..lineTo(r.left + c * 0.22, r.top + c * 0.28)
      ..lineTo(r.left + c * 0.42, r.top + c * 0.2)
      ..lineTo(r.left + c * 0.55, r.top + c * 0.27)
      ..lineTo(r.right - c * 0.15, r.top + c * 0.34)
      ..lineTo(r.right - c * 0.07, r.center.dy)
      ..lineTo(r.right - c * 0.18, r.bottom - c * 0.25)
      ..lineTo(r.left + c * 0.42, r.bottom - c * 0.18)
      ..lineTo(r.left + c * 0.2, r.bottom - c * 0.28)
      ..close();
    canvas
      ..drawPath(
        lip.shift(Offset(0, c * 0.07)),
        Paint()..color = colors.board.shadow,
      )
      ..drawPath(lip, _gradient(r, colors.board.wallFront))
      ..drawOval(
        Rect.fromCenter(center: r.center, width: c * 0.54, height: c * 0.4),
        Paint()
          ..shader =
              RadialGradient(
                center: const Alignment(-0.25, -0.35),
                colors: [
                  Color.lerp(colors.outline, colors.textPrimary, 0.25)!,
                  Color.lerp(colors.outline, Colors.black, 0.58)!,
                ],
              ).createShader(
                Rect.fromCenter(
                  center: r.center,
                  width: c * 0.54,
                  height: c * 0.4,
                ),
              ),
      )
      ..drawPath(
        lip,
        Paint()
          ..color = colors.outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, c * 0.052)
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(
        Path()
          ..moveTo(r.left + c * 0.13, r.center.dy - c * 0.03)
          ..lineTo(r.left + c * 0.25, r.top + c * 0.31)
          ..lineTo(r.left + c * 0.42, r.top + c * 0.24),
        Paint()
          ..color = Color.lerp(colors.board.wallFront, colors.surface, 0.48)!
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.7, c * 0.02)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(
        Path()
          ..moveTo(r.left + c * 0.19, r.top + c * 0.31)
          ..lineTo(r.left + c * 0.12, r.top + c * 0.19)
          ..moveTo(r.right - c * 0.18, r.top + c * 0.37)
          ..lineTo(r.right - c * 0.09, r.top + c * 0.27)
          ..moveTo(r.left + c * 0.44, r.bottom - c * 0.19)
          ..lineTo(r.left + c * 0.48, r.bottom - c * 0.08),
        Paint()
          ..color = colors.outline.withValues(alpha: 0.66)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.65, c * 0.024)
          ..strokeCap = StrokeCap.round,
      );
  }

  @override
  bool shouldRepaint(FutureTileVocabularyPainter oldDelegate) {
    return oldDelegate.colors != colors || oldDelegate.phase != phase;
  }
}

class SpecializedTileDetailPainter extends CustomPainter {
  const SpecializedTileDetailPainter(this.colors);

  final CourierColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final c = math.min(size.width / 4, size.height / 4);
    final origin = Offset((size.width - c * 4) / 2, (size.height - c * 4) / 2);
    final board = Rect.fromLTWH(origin.dx, origin.dy, c * 4, c * 4);
    final art = FutureTileVocabularyPainter(colors, phase: 0.68);
    final early = FutureTileVocabularyPainter(colors, phase: 0.18);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        board.shift(Offset(0, c * 0.08)),
        Radius.circular(c * 0.1),
      ),
      Paint()..color = colors.board.shadow,
    );
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(board, Radius.circular(c * 0.1)));
    Rect cell(int x, int y) =>
        Rect.fromLTWH(origin.dx + x * c, origin.dy + y * c, c, c);
    for (var y = 0; y < 4; y++) {
      for (var x = 0; x < 4; x++) {
        final r = cell(x, y);
        final fill = (x + y).isEven ? colors.board.cell : colors.board.cellAlt;
        canvas
          ..drawRect(r, art._gradient(r, fill))
          ..drawRect(
            r,
            Paint()
              ..color = colors.board.cellSeam
              ..style = PaintingStyle.stroke
              ..strokeWidth = math.max(1, c * 0.025),
          );
      }
    }

    art
      .._ice(canvas, cell(0, 0), c)
      .._sand(canvas, cell(1, 0), c)
      .._booster(canvas, cell(2, 0), c)
      .._belt(canvas, cell(3, 0), c)
      .._turntable(canvas, cell(0, 1), c)
      .._fogUnseen(canvas, cell(1, 1), c)
      .._fogSeen(canvas, cell(2, 1), c)
      .._oneWay(canvas, cell(3, 1), c)
      .._portal(canvas, cell(0, 2), c, turns: 0)
      .._portal(canvas, cell(1, 2), c, turns: 2)
      .._button(canvas, cell(2, 2), c)
      .._door(canvas, cell(3, 2), c)
      .._pit(canvas, cell(0, 3), c);
    early
      .._booster(canvas, cell(1, 3), c)
      .._belt(canvas, cell(2, 3), c)
      .._turntable(canvas, cell(3, 3), c);
    canvas.restore();
    canvas.drawRRect(
      RRect.fromRectAndRadius(board, Radius.circular(c * 0.1)),
      Paint()
        ..color = colors.board.plateEdge
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, c * 0.04),
    );
  }

  @override
  bool shouldRepaint(SpecializedTileDetailPainter oldDelegate) {
    return oldDelegate.colors != colors;
  }
}

class ThreeRowProgramPainter extends CustomPainter {
  const ThreeRowProgramPainter(this.colors, {required this.textScale});

  final CourierColors colors;
  final double textScale;

  static const _programs = [
    ['1', 'f', '1', 'l'],
    ['2', 'f', 'r'],
    ['f', 'f'],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(14),
    );
    canvas
      ..drawRRect(outer, Paint()..color = colors.surface)
      ..drawRRect(
        outer,
        Paint()
          ..color = colors.outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );

    const inset = 6.0;
    const gap = 3.0;
    final rowHeight = (size.height - inset * 2 - gap * 2) / 3;
    const railWidth = 45.0;
    const slotGap = 4.0;
    final available = size.width - inset * 2 - railWidth - 7;
    final slot = math.min(rowHeight - 5, (available - slotGap * 5) / 6);

    for (var row = 0; row < 3; row++) {
      final top = inset + row * (rowHeight + gap);
      final rowRect = Rect.fromLTWH(
        inset,
        top,
        size.width - inset * 2,
        rowHeight,
      );
      final selected = row == 1;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rowRect, const Radius.circular(9)),
        Paint()
          ..color = selected
              ? colors.accentSurface
              : colors.surfaceMuted.withValues(alpha: 0.2),
      );
      canvas.drawLine(
        Offset(rowRect.left + railWidth, rowRect.top + 5),
        Offset(rowRect.left + railWidth, rowRect.bottom - 5),
        Paint()
          ..color = selected ? colors.accent : colors.slotEmpty
          ..strokeWidth = selected ? 1.8 : 1,
      );
      _label(
        canvas,
        rowRect,
        row == 0 ? 'MAIN' : 'P$row',
        '${_programs[row].length}/${row == 0 ? 6 : 4}',
        selected || row == 2,
      );

      final startX = rowRect.left + railWidth + 6;
      final y = rowRect.center.dy - slot / 2;
      final limit = row == 0 ? 6 : 4;
      for (var index = 0; index < limit; index++) {
        final rect = Rect.fromLTWH(
          startX + index * (slot + slotGap),
          y,
          slot,
          slot,
        );
        final value = index < _programs[row].length
            ? _programs[row][index]
            : null;
        final callSource = row == 1 && index == 0;
        final active = row == 2 && index == 0;
        _slot(canvas, rect, value, active: active, callSource: callSource);
      }
    }
  }

  void _label(
    Canvas canvas,
    Rect row,
    String title,
    String count,
    bool accent,
  ) {
    final color = accent ? colors.accent : colors.textSecondary;
    _text(canvas, title, Offset(row.left + 7, row.top + 6), 9, color, true);
    _text(
      canvas,
      count,
      Offset(row.left + 7, row.bottom - 15),
      8,
      colors.textSecondary,
      false,
    );
    if (title == 'P2') {
      canvas.drawCircle(
        Offset(row.left + 35, row.top + 10),
        2.4,
        Paint()..color = colors.accent,
      );
    }
  }

  void _slot(
    Canvas canvas,
    Rect rect,
    String? value, {
    required bool active,
    required bool callSource,
  }) {
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(7));
    final filled = value != null;
    final fill = active
        ? colors.accent
        : filled
        ? colors.surfaceMuted
        : Colors.transparent;
    canvas
      ..drawRRect(rrect, Paint()..color = fill)
      ..drawRRect(
        rrect,
        Paint()
          ..color = active || callSource
              ? colors.accent
              : filled
              ? colors.outline
              : colors.slotEmpty
          ..style = PaintingStyle.stroke
          ..strokeWidth = active || callSource ? 2 : 1.3,
      );
    if (callSource) {
      canvas.drawCircle(
        Offset(rect.right - 4, rect.top + 4),
        2.3,
        Paint()..color = colors.accent,
      );
    }
    if (value == null) {
      return;
    }
    final ink = active ? colors.onAccent : colors.textPrimary;
    if (value == '1' || value == '2') {
      _call(canvas, rect, int.parse(value), ink);
    } else if (value == 'f') {
      _forward(canvas, rect, ink);
    } else {
      _turn(canvas, rect, ink, right: value == 'r');
    }
  }

  void _forward(Canvas canvas, Rect r, Color color) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(r.center.dx, r.bottom - 8)
      ..lineTo(r.center.dx, r.top + 8)
      ..moveTo(r.center.dx - 6, r.top + 14)
      ..lineTo(r.center.dx, r.top + 8)
      ..lineTo(r.center.dx + 6, r.top + 14);
    canvas.drawPath(path, p);
  }

  void _turn(Canvas canvas, Rect r, Color color, {required bool right}) {
    final direction = right ? 1.0 : -1.0;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawArc(
      Rect.fromCenter(center: r.center, width: 18, height: 18),
      right ? math.pi * 1.1 : math.pi * 1.9,
      direction * math.pi * 1.25,
      false,
      p,
    );
    final tip = Offset(r.center.dx + direction * 8, r.top + 11);
    canvas.drawLine(tip, tip + Offset(-direction * 5, -1), p);
    canvas.drawLine(tip, tip + const Offset(0, 5), p);
  }

  void _call(Canvas canvas, Rect r, int number, Color color) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final left = r.center.dx - 8;
    final right = r.center.dx + 8;
    final top = r.center.dy - 8;
    final bottom = r.center.dy + 8;
    final brackets = Path()
      ..moveTo(left + 4, top)
      ..lineTo(left, top)
      ..lineTo(left, bottom)
      ..lineTo(left + 4, bottom)
      ..moveTo(right - 4, top)
      ..lineTo(right, top)
      ..lineTo(right, bottom)
      ..lineTo(right - 4, bottom);
    canvas.drawPath(brackets, p);
    if (number == 1) {
      canvas.drawLine(
        Offset(r.center.dx, top + 3),
        Offset(r.center.dx, bottom - 3),
        p,
      );
    } else {
      final two = Path()
        ..moveTo(r.center.dx - 3, top + 5)
        ..quadraticBezierTo(
          r.center.dx + 5,
          top + 1,
          r.center.dx + 3,
          r.center.dy - 1,
        )
        ..lineTo(r.center.dx - 4, bottom - 4)
        ..lineTo(r.center.dx + 4, bottom - 4);
      canvas.drawPath(two, p);
    }
  }

  void _text(
    Canvas canvas,
    String value,
    Offset at,
    double size,
    Color color,
    bool bold,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontSize: size,
          // Raw TextPainter does not inherit Material's font family in widget
          // tests; without this, golden renders turn MAIN/P1/P2 into Ahem bars.
          fontFamily: 'Roboto',
          color: color,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.linear(textScale),
    )..layout();
    painter.paint(canvas, at);
  }

  @override
  bool shouldRepaint(ThreeRowProgramPainter oldDelegate) {
    return oldDelegate.colors != colors || oldDelegate.textScale != textScale;
  }
}

class WideBoardStagePainter extends CustomPainter {
  const WideBoardStagePainter(this.colors);

  final CourierColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final background = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(
      background,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colors.background, colors.stage],
        ).createShader(background),
    );
    const pad = 5.0;
    final c = (size.width - pad * 2) / 4;
    final plate = Rect.fromLTWH(pad, 4, c * 4, c * 3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        plate.shift(Offset(0, c * 0.07)),
        Radius.circular(c * 0.08),
      ),
      Paint()..color = colors.board.shadow,
    );
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(plate, Radius.circular(c * 0.08)));
    for (var y = 0; y < 3; y++) {
      for (var x = 0; x < 4; x++) {
        final r = Rect.fromLTWH(plate.left + x * c, plate.top + y * c, c, c);
        final cellColor = (x + y).isEven
            ? colors.board.cell
            : colors.board.cellAlt;
        canvas.drawRect(r, Paint()..color = cellColor);
        canvas.drawRect(
          r,
          Paint()
            ..color = colors.board.gridLine
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1, c * 0.02),
        );
      }
    }
    _studyWall(canvas, Rect.fromLTWH(plate.left + c, plate.top, c, c), c);
    _studyDock(
      canvas,
      Rect.fromLTWH(plate.left + c * 3, plate.top + c * 2, c, c),
      c,
    );
    _studyRobot(canvas, Rect.fromLTWH(plate.left, plate.top + c * 2, c, c), c);
    canvas.restore();
    canvas.drawRRect(
      RRect.fromRectAndRadius(plate, Radius.circular(c * 0.08)),
      Paint()
        ..color = colors.board.plateEdge
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.6, c * 0.025),
    );

    // One contiguous lower gutter makes the composition intentional and is
    // available to a taller console later. It is not decorated into fake play.
    final gutterTop = plate.bottom + c * 0.14;
    canvas.drawLine(
      Offset(size.width * 0.24, gutterTop),
      Offset(size.width * 0.76, gutterTop),
      Paint()
        ..color = colors.textSecondary.withValues(alpha: 0.35)
        ..strokeWidth = 1,
    );
  }

  void _studyWall(Canvas canvas, Rect r, double c) {
    final block = RRect.fromRectAndRadius(
      r.deflate(c * 0.1),
      Radius.circular(c * 0.1),
    );
    canvas
      ..drawRRect(
        block.shift(Offset(0, c * 0.08)),
        Paint()..color = colors.board.shadow,
      )
      ..drawRRect(block, Paint()..color = colors.board.wallFront)
      ..drawRRect(
        block,
        Paint()
          ..color = colors.board.wallEdge
          ..style = PaintingStyle.stroke
          ..strokeWidth = c * 0.035,
      );
  }

  void _studyDock(Canvas canvas, Rect r, double c) {
    final dock = RRect.fromRectAndRadius(
      r.deflate(c * 0.13),
      Radius.circular(c * 0.1),
    );
    canvas
      ..drawRRect(dock, Paint()..color = colors.board.dockFill)
      ..drawRRect(
        dock,
        Paint()
          ..color = colors.board.dockEdge
          ..style = PaintingStyle.stroke
          ..strokeWidth = c * 0.035,
      );
    final mark = Paint()
      ..color = colors.board.dockMark
      ..style = PaintingStyle.stroke
      ..strokeWidth = c * 0.045
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(
        Offset(r.center.dx, r.center.dy - c * 0.18),
        Offset(r.center.dx, r.center.dy + c * 0.13),
        mark,
      )
      ..drawLine(
        Offset(r.center.dx - c * 0.1, r.center.dy + c * 0.04),
        Offset(r.center.dx, r.center.dy + c * 0.14),
        mark,
      )
      ..drawLine(
        Offset(r.center.dx + c * 0.1, r.center.dy + c * 0.04),
        Offset(r.center.dx, r.center.dy + c * 0.14),
        mark,
      );
  }

  void _studyRobot(Canvas canvas, Rect r, double c) {
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: r.center, width: c * 0.58, height: c * 0.54),
      Radius.circular(c * 0.18),
    );
    canvas
      ..drawRRect(
        body.shift(Offset(0, c * 0.08)),
        Paint()..color = colors.board.shadow,
      )
      ..drawRRect(body, Paint()..color = colors.board.robotTop)
      ..drawRRect(
        body,
        Paint()
          ..color = colors.board.robotEdge
          ..style = PaintingStyle.stroke
          ..strokeWidth = c * 0.035,
      )
      ..drawCircle(
        Offset(r.center.dx - c * 0.11, r.center.dy - c * 0.04),
        c * 0.035,
        Paint()..color = colors.board.robotEye,
      )
      ..drawCircle(
        Offset(r.center.dx + c * 0.11, r.center.dy - c * 0.04),
        c * 0.035,
        Paint()..color = colors.board.robotEye,
      );
  }

  @override
  bool shouldRepaint(WideBoardStagePainter oldDelegate) {
    return oldDelegate.colors != colors;
  }
}
