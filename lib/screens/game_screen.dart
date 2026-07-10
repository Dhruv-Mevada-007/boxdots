import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/player.dart';
import '../models/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/game_board_painter.dart';
import 'scoreboard_screen.dart';
import 'setup_screen.dart';

class GameScreen extends StatefulWidget {
  final List<Player> players;
  final int cols;
  final int rows;

  const GameScreen({
    super.key,
    required this.players,
    required this.cols,
    required this.rows,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late GameState _gameState;
  int? _hoverRow;
  int? _hoverCol;
  bool? _hoverIsHorizontal;
  bool _bonusTurn = false;

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;
  late AnimationController _scoreCtrl;

  @override
  void initState() {
    super.initState();
    _gameState = GameState(
      cols: widget.cols,
      rows: widget.rows,
      players: widget.players
          .map((p) => Player(name: p.name, color: p.color, colorName: p.colorName))
          .toList(),
    );

    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.88, end: 1.0)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _scoreCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _scoreCtrl.dispose();
    super.dispose();
  }

  // ── Input handling ──────────────────────────────────────────────────────
  void _handleTap(Offset pos, Size boardSize) {
    if (_gameState.gameOver) return;
    final hit = _nearestLine(pos, boardSize);
    if (hit == null) return;

    setState(() {
      final scored = hit.$3
          ? _gameState.drawHorizontalLine(hit.$1, hit.$2)
          : _gameState.drawVerticalLine(hit.$1, hit.$2);
      HapticFeedback.lightImpact();

      if (_gameState.gameOver) {
        _navigateToScoreboard();
        return;
      }
      if (scored) {
        _bonusTurn = true;
        _scoreCtrl.forward(from: 0);
      } else {
        _bonusTurn = false;
        _gameState.nextPlayer();
      }
      _hoverRow = _hoverCol = null;
      _hoverIsHorizontal = null;
    });
  }

  void _handleHover(Offset pos, Size boardSize) {
    if (_gameState.gameOver) return;
    final hit = _nearestLine(pos, boardSize);
    final nr = hit?.$1;
    final nc = hit?.$2;
    final nh = hit?.$3;
    if (nr != _hoverRow || nc != _hoverCol || nh != _hoverIsHorizontal) {
      setState(() {
        _hoverRow = nr;
        _hoverCol = nc;
        _hoverIsHorizontal = nh;
      });
    }
  }

  /// Returns (row, col, isHorizontal) of nearest unplaced line, or null.
  (int, int, bool)? _nearestLine(Offset pos, Size boardSize) {
    final cols = _gameState.cols;
    final rows = _gameState.rows;
    const pad = 24.0;
    final cellW = (boardSize.width - pad * 2) / cols;
    final cellH = (boardSize.height - pad * 2) / rows;

    double dx(int c) => pad + c * cellW;
    double dy(int r) => pad + r * cellH;

    double bestDist = double.infinity;
    int? bestR, bestC;
    bool? bestIsH;

    // Midpoints of horizontal lines
    for (int r = 0; r <= rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (_gameState.isHLinePlaced(r, c)) continue;
        final mx = (dx(c) + dx(c + 1)) / 2;
        final my = dy(r);
        final d = (pos - Offset(mx, my)).distance;
        if (d < bestDist) {
          bestDist = d;
          bestR = r;
          bestC = c;
          bestIsH = true;
        }
      }
    }
    // Midpoints of vertical lines
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c <= cols; c++) {
        if (_gameState.isVLinePlaced(r, c)) continue;
        final mx = dx(c);
        final my = (dy(r) + dy(r + 1)) / 2;
        final d = (pos - Offset(mx, my)).distance;
        if (d < bestDist) {
          bestDist = d;
          bestR = r;
          bestC = c;
          bestIsH = false;
        }
      }
    }

    final threshold = (cellW < cellH ? cellW : cellH) * 0.6;
    if (bestR == null || bestDist > threshold) return null;
    return (bestR!, bestC!, bestIsH!);
  }

  void _navigateToScoreboard() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => ScoreboardScreen(
            gameState: _gameState,
            originalPlayers: widget.players,
            cols: widget.cols,
            rows: widget.rows,
          ),
        ));
      }
    });
  }

  // ── Build ───────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final player = _gameState.currentPlayer;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.bgGradient),
        child: SafeArea(
          child: LayoutBuilder(builder: (ctx, constraints) {
            return Column(
              children: [
                _buildTopBar(),
                _buildPlayerBanner(player),
                const SizedBox(height: 6),
                _buildScoreRow(),
                const SizedBox(height: 10),
                // Board fills remaining space, maintaining aspect ratio
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
                    child: Center(child: _buildBoardFit(constraints)),
                  ),
                ),
                _buildStatusBar(),
                const SizedBox(height: 6),
              ],
            );
          }),
        ),
      ),
    );
  }

  /// Builds the board constrained to available space while keeping correct
  /// cols×rows aspect ratio.
  Widget _buildBoardFit(BoxConstraints constraints) {
    // Available space (after top/bottom chrome)
    final maxW = constraints.maxWidth - 24.0;
    final maxH = constraints.maxHeight - 160.0; // rough chrome height

    final aspect = widget.cols / widget.rows;
    double boardW, boardH;
    if (maxW / maxH >= aspect) {
      // height is the limiting dimension
      boardH = maxH.clamp(100.0, 600.0);
      boardW = boardH * aspect;
    } else {
      boardW = maxW.clamp(100.0, 600.0);
      boardH = boardW / aspect;
    }

    return _buildBoard(boardW, boardH);
  }

  Widget _buildBoard(double w, double h) {
    return GestureDetector(
      onTapDown: (d) => _handleTap(d.localPosition, Size(w, h)),
      onPanUpdate: (d) => _handleHover(d.localPosition, Size(w, h)),
      child: MouseRegion(
        onHover: (e) => _handleHover(e.localPosition, Size(w, h)),
        child: Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A2E),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.45),
                  blurRadius: 28,
                  spreadRadius: 2),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: CustomPaint(
              painter: GameBoardPainter(
                gameState: _gameState,
                players: _gameState.players,
                hoverRow: _hoverRow,
                hoverCol: _hoverCol,
                hoverIsHorizontal: _hoverIsHorizontal,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: _showExitDialog,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.arrow_back_rounded,
                  color: Colors.white70, size: 20),
            ),
          ),
          const Spacer(),
          Text('Dots & Boxes',
              style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${widget.cols}×${widget.rows}',
              style: GoogleFonts.poppins(
                  color: Colors.white54,
                  fontSize: 13,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerBanner(Player player) {
    return AnimatedBuilder(
      animation: _pulseAnim,
      builder: (_, __) => Transform.scale(
        scale: _pulseAnim.value,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: player.color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(14),
            border:
                Border.all(color: player.color.withOpacity(0.45), width: 1.5),
            boxShadow: [
              BoxShadow(
                  color: player.color.withOpacity(0.2),
                  blurRadius: 16,
                  spreadRadius: -2)
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration:
                    BoxDecoration(color: player.color, shape: BoxShape.circle),
                child: Center(
                  child: Text(
                    player.name[0].toUpperCase(),
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  _bonusTurn
                      ? '${player.name} — Bonus Turn! 🎯'
                      : "${player.name}'s Turn",
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScoreRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: _gameState.players.map((p) {
          final isActive = p == _gameState.currentPlayer;
          return _ScoreChip(player: p, isActive: isActive);
        }).toList(),
      ),
    );
  }

  Widget _buildStatusBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.apps_rounded, color: Colors.white38, size: 14),
          const SizedBox(width: 8),
          Text(
            '${_gameState.claimedBoxes} / ${_gameState.totalBoxes} boxes claimed',
            style: GoogleFonts.poppins(
                color: Colors.white54,
                fontSize: 12,
                fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  void _showExitDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E30),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Quit Game?',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text('Your progress will be lost.',
            style: GoogleFonts.poppins(color: Colors.white60)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Continue',
                style: GoogleFonts.poppins(color: const Color(0xFF6C5CE7))),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.of(context).pushReplacement(MaterialPageRoute(
                builder: (_) => const SetupScreen(),
              ));
            },
            child: Text('Quit',
                style: GoogleFonts.poppins(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }
}

// ── Score chip ────────────────────────────────────────────────────────────────
class _ScoreChip extends StatelessWidget {
  final Player player;
  final bool isActive;

  const _ScoreChip({required this.player, required this.isActive});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color:
            isActive ? player.color.withOpacity(0.2) : const Color(0xFF1E1E2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isActive
              ? player.color.withOpacity(0.6)
              : Colors.white.withOpacity(0.08),
          width: isActive ? 1.5 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration:
                BoxDecoration(color: player.color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            '${player.score}',
            style: GoogleFonts.poppins(
              color: isActive ? player.color : Colors.white54,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            player.name.length > 8
                ? '${player.name.substring(0, 7)}…'
                : player.name,
            style: GoogleFonts.poppins(
              color: isActive ? Colors.white : Colors.white54,
              fontSize: 12,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
