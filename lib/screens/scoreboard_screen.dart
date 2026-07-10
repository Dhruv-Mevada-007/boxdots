import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:confetti/confetti.dart';
import '../models/game_state.dart';
import '../models/player.dart';
import '../theme/app_theme.dart';
import 'setup_screen.dart';
import 'game_screen.dart';

class ScoreboardScreen extends StatefulWidget {
  final GameState gameState;
  final List<Player> originalPlayers;
  final int cols;
  final int rows;

  const ScoreboardScreen({
    super.key,
    required this.gameState,
    required this.originalPlayers,
    required this.cols,
    required this.rows,
  });

  @override
  State<ScoreboardScreen> createState() => _ScoreboardScreenState();
}

class _ScoreboardScreenState extends State<ScoreboardScreen>
    with TickerProviderStateMixin {
  late ConfettiController _confettiCtrl;
  late AnimationController _slideCtrl;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _confettiCtrl = ConfettiController(duration: const Duration(seconds: 3));
    _slideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic));

    _confettiCtrl.play();
    _slideCtrl.forward();
  }

  @override
  void dispose() {
    _confettiCtrl.dispose();
    _slideCtrl.dispose();
    super.dispose();
  }

  List<Player> get _sortedPlayers {
    final sorted = List<Player>.from(widget.gameState.players);
    sorted.sort((a, b) => b.score.compareTo(a.score));
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    final winners = widget.gameState.winners;
    final isTie = winners.length > 1;
    final winnerName =
        isTie ? 'TIE!' : (winners.isNotEmpty ? winners.first.name : 'Nobody');
    final winnerColor =
        winners.isNotEmpty ? winners.first.color : Colors.white;
    final sorted = _sortedPlayers;

    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(gradient: AppTheme.bgGradient),
          ),
          // Confetti
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiCtrl,
              blastDirectionality: BlastDirectionality.explosive,
              numberOfParticles: 40,
              colors: widget.gameState.players.map((p) => p.color).toList(),
              gravity: 0.3,
            ),
          ),
          SafeArea(
            child: SlideTransition(
              position: _slideAnim,
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Column(
                  children: [
                    const SizedBox(height: 24),
                    // Trophy
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: winnerColor.withOpacity(0.15),
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: winnerColor.withOpacity(0.5), width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: winnerColor.withOpacity(0.3),
                            blurRadius: 24,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: const Icon(Icons.emoji_events_rounded,
                          color: Colors.amber, size: 48),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Game Over!',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: Colors.white54,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isTie ? "It's a Tie! 🤝" : '$winnerName Wins! 🎉',
                      style: GoogleFonts.poppins(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    if (!isTie) ...[
                      const SizedBox(height: 4),
                      Text(
                        'with ${winners.first.score} boxes',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          color: winnerColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),

                    // Scoreboard
                    Container(
                      decoration: AppTheme.cardDecoration,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Scoreboard',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ...sorted.asMap().entries.map((e) {
                            final rank = e.key;
                            final player = e.value;
                            final isWinner =
                                winners.any((w) => w.name == player.name);
                            return _ScoreRow(
                              rank: rank + 1,
                              player: player,
                              totalBoxes: widget.gameState.totalBoxes,
                              isWinner: isWinner,
                            );
                          }),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Actions
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => GameScreen(
                              players: widget.originalPlayers,
                              cols: widget.cols,
                              rows: widget.rows,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.replay_rounded, size: 20),
                      label: Text(
                        'Play Again (Same Settings)',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6C5CE7),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 8,
                        shadowColor:
                            const Color(0xFF6C5CE7).withOpacity(0.4),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => SetupScreen(
                              existingPlayers: widget.originalPlayers,
                              existingCols: widget.cols,
                              existingRows: widget.rows,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.tune_rounded, size: 20),
                      label: Text(
                        'Edit Settings',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        minimumSize: const Size(double.infinity, 54),
                        side: const BorderSide(color: Colors.white24),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => const SetupScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.home_rounded, size: 20),
                      label: Text(
                        'Main Menu',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white38,
                        minimumSize: const Size(double.infinity, 54),
                        side: BorderSide(color: Colors.white.withOpacity(0.1)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  final int rank;
  final Player player;
  final int totalBoxes;
  final bool isWinner;

  const _ScoreRow({
    required this.rank,
    required this.player,
    required this.totalBoxes,
    required this.isWinner,
  });

  @override
  Widget build(BuildContext context) {
    final pct = totalBoxes > 0
        ? (player.score / totalBoxes * 100).toStringAsFixed(1)
        : '0';
    final rankEmoji = rank == 1 ? '🥇' : rank == 2 ? '🥈' : rank == 3 ? '🥉' : '$rank.';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isWinner
            ? player.color.withOpacity(0.15)
            : Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isWinner
              ? player.color.withOpacity(0.4)
              : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Text(rankEmoji,
              style:
                  const TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: player.color.withOpacity(0.2),
              shape: BoxShape.circle,
              border: Border.all(color: player.color, width: 2),
            ),
            child: Center(
              child: Text(
                player.name[0].toUpperCase(),
                style: TextStyle(
                  color: player.color,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.name,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                Text(
                  '$pct% of boxes',
                  style: GoogleFonts.poppins(
                    color: Colors.white38,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${player.score}',
                style: GoogleFonts.poppins(
                  color: player.color,
                  fontWeight: FontWeight.bold,
                  fontSize: 26,
                ),
              ),
              Text(
                'boxes',
                style: GoogleFonts.poppins(
                  color: Colors.white38,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
