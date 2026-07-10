import 'package:flutter/material.dart';
import '../models/game_state.dart';
import '../models/player.dart';

class GameBoardPainter extends CustomPainter {
  final GameState gameState;
  final List<Player> players;
  final int? hoverRow;
  final int? hoverCol;
  final bool? hoverIsHorizontal;

  const GameBoardPainter({
    required this.gameState,
    required this.players,
    this.hoverRow,
    this.hoverCol,
    this.hoverIsHorizontal,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cols = gameState.cols;
    final rows = gameState.rows;

    // Fixed inner padding so dots at edges are never clipped
    const double pad = 24.0;
    final innerW = size.width - pad * 2;
    final innerH = size.height - pad * 2;
    final cellW = innerW / cols;
    final cellH = innerH / rows;

    double dx(int c) => pad + c * cellW;
    double dy(int r) => pad + r * cellH;

    // ── Box fills ──────────────────────────────────────────────────────────
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final owner = gameState.boxes[r][c];
        if (owner == null) continue;
        final color = players[owner].color;

        final rect = Rect.fromLTWH(dx(c), dy(r), cellW, cellH);
        canvas.drawRect(rect, Paint()..color = color.withOpacity(0.30));

        // Player initial
        final fontSize = (cellW < cellH ? cellW : cellH) * 0.36;
        final tp = TextPainter(
          text: TextSpan(
            text: players[owner].name[0].toUpperCase(),
            style: TextStyle(
              color: color.withOpacity(0.85),
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(
            dx(c) + cellW / 2 - tp.width / 2,
            dy(r) + cellH / 2 - tp.height / 2,
          ),
        );
      }
    }

    // ── Hover preview ──────────────────────────────────────────────────────
    if (hoverRow != null && hoverCol != null) {
      final r = hoverRow!;
      final c = hoverCol!;
      final isH = hoverIsHorizontal == true;
      final alreadyDrawn =
          isH ? gameState.isHLinePlaced(r, c) : gameState.isVLinePlaced(r, c);
      if (!alreadyDrawn) {
        final hPaint = Paint()
          ..color =
              players[gameState.currentPlayerIndex].color.withOpacity(0.5)
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round;
        if (isH) {
          canvas.drawLine(Offset(dx(c), dy(r)), Offset(dx(c + 1), dy(r)), hPaint);
        } else {
          canvas.drawLine(Offset(dx(c), dy(r)), Offset(dx(c), dy(r + 1)), hPaint);
        }
      }
    }

    // ── Drawn horizontal lines ─────────────────────────────────────────────
    for (int r = 0; r <= rows; r++) {
      for (int c = 0; c < cols; c++) {
        final owner = gameState.hLineOwner(r, c);
        if (owner == null) continue;
        canvas.drawLine(
          Offset(dx(c), dy(r)),
          Offset(dx(c + 1), dy(r)),
          Paint()
            ..color = players[owner].color
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // ── Drawn vertical lines ───────────────────────────────────────────────
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c <= cols; c++) {
        final owner = gameState.vLineOwner(r, c);
        if (owner == null) continue;
        canvas.drawLine(
          Offset(dx(c), dy(r)),
          Offset(dx(c), dy(r + 1)),
          Paint()
            ..color = players[owner].color
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // ── Dots ───────────────────────────────────────────────────────────────
    const double dotR = 5.5;
    final shadowPaint = Paint()..color = Colors.black.withOpacity(0.35);
    final dotPaint = Paint()..color = Colors.white;

    for (int r = 0; r <= rows; r++) {
      for (int c = 0; c <= cols; c++) {
        final o = Offset(dx(c), dy(r));
        canvas.drawCircle(o, dotR + 2, shadowPaint);
        canvas.drawCircle(o, dotR, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(GameBoardPainter old) => true;
}
