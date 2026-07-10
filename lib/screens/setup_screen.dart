import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/player.dart';
import '../theme/app_theme.dart';
import 'game_screen.dart';

class SetupScreen extends StatefulWidget {
  final List<Player>? existingPlayers;
  final int? existingCols;
  final int? existingRows;

  const SetupScreen({
    super.key,
    this.existingPlayers,
    this.existingCols,
    this.existingRows,
  });

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen>
    with TickerProviderStateMixin {
  int _step = 0;
  int _playerCount = 2;
  int _cols = 4;
  int _rows = 4;
  late List<TextEditingController> _nameControllers;
  late List<int> _selectedColorIndices;
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeInOut);
    _fadeCtrl.forward();

    if (widget.existingPlayers != null) {
      _playerCount = widget.existingPlayers!.length;
      _cols = widget.existingCols ?? 4;
      _rows = widget.existingRows ?? 4;
      _nameControllers = widget.existingPlayers!
          .map((p) => TextEditingController(text: p.name))
          .toList();
      _selectedColorIndices = widget.existingPlayers!.map((p) {
        final idx = AppTheme.playerColorOptions.indexOf(p.color);
        return idx < 0 ? 0 : idx;
      }).toList();
    } else {
      _initControllers();
    }
  }

  void _initControllers() {
    _nameControllers = List.generate(
      _playerCount,
      (i) => TextEditingController(text: 'Player ${i + 1}'),
    );
    _selectedColorIndices = List.generate(
        _playerCount, (i) => i % AppTheme.playerColorOptions.length);
  }

  void _updatePlayerCount(int count) {
    setState(() {
      _playerCount = count;
      while (_nameControllers.length < count) {
        final i = _nameControllers.length;
        _nameControllers.add(TextEditingController(text: 'Player ${i + 1}'));
        _selectedColorIndices.add(i % AppTheme.playerColorOptions.length);
      }
      while (_nameControllers.length > count) {
        _nameControllers.removeLast().dispose();
        _selectedColorIndices.removeLast();
      }
    });
  }

  void _goToStep(int step) {
    _fadeCtrl.reverse().then((_) {
      if (mounted) {
        setState(() => _step = step);
        _fadeCtrl.forward();
      }
    });
  }

  void _startGame() {
    final players = List.generate(
      _playerCount,
      (i) => Player(
        name: _nameControllers[i].text.trim().isEmpty
            ? 'Player ${i + 1}'
            : _nameControllers[i].text.trim(),
        color: AppTheme.playerColorOptions[_selectedColorIndices[i]],
        colorName: AppTheme.colorNames[_selectedColorIndices[i]],
      ),
    );
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) =>
          GameScreen(players: players, cols: _cols, rows: _rows),
    ));
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    for (final c in _nameControllers) c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.bgGradient),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: _buildStep(),
          ),
        ),
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return _buildPlayerCountStep();
      case 1:
        return _buildPlayerDetailsStep();
      case 2:
        return _buildGridSizeStep();
      default:
        return _buildPlayerCountStep();
    }
  }

  // ── Step 0: Player count ─────────────────────────────────────────────────
  Widget _buildPlayerCountStep() {
    return _StepWrapper(
      title: 'Dots & Boxes',
      subtitle: 'How many players?',
      icon: Icons.people_rounded,
      onNext: () => _goToStep(1),
      nextLabel: 'Set Up Players',
      child: Column(
        children: [
          const SizedBox(height: 32),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: List.generate(6, (i) {
              final count = i + 2;
              final selected = _playerCount == count;
              return GestureDetector(
                onTap: () => _updatePlayerCount(count),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFF6C5CE7)
                        : const Color(0xFF2A2A40),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected
                          ? const Color(0xFF6C5CE7)
                          : Colors.white.withOpacity(0.12),
                    ),
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: const Color(0xFF6C5CE7).withOpacity(0.45),
                              blurRadius: 14,
                            )
                          ]
                        : [],
                  ),
                  child: Center(
                    child: Text(
                      '$count',
                      style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: selected ? Colors.white : Colors.white54,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 36),
          _InfoChip(
              label: '$_playerCount players selected',
              icon: Icons.check_circle_rounded),
        ],
      ),
    );
  }

  // ── Step 1: Player names & colors ────────────────────────────────────────
  Widget _buildPlayerDetailsStep() {
    return _StepWrapper(
      title: 'Players',
      subtitle: 'Name & color for each player',
      icon: Icons.palette_rounded,
      onBack: () => _goToStep(0),
      onNext: () => _goToStep(2),
      nextLabel: 'Choose Grid',
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _playerCount,
        itemBuilder: (_, i) => _PlayerCard(
          index: i,
          controller: _nameControllers[i],
          selectedColorIndex: _selectedColorIndices[i],
          onColorSelected: (ci) =>
              setState(() => _selectedColorIndices[i] = ci),
        ),
      ),
    );
  }

  // ── Step 2: Grid dimensions ──────────────────────────────────────────────
  Widget _buildGridSizeStep() {
    return _StepWrapper(
      title: 'Grid Size',
      subtitle: 'Set columns & rows independently',
      icon: Icons.grid_on_rounded,
      onBack: () => _goToStep(1),
      onNext: _startGame,
      nextLabel: 'Start Game! 🎮',
      child: Column(
        children: [
          const SizedBox(height: 8),
          // Grid preview mini-canvas
          _GridPreview(cols: _cols, rows: _rows),
          const SizedBox(height: 24),

          // Columns slider
          _DimensionSlider(
            label: 'Columns',
            value: _cols,
            min: 2,
            max: 10,
            color: const Color(0xFF6C5CE7),
            onChanged: (v) => setState(() => _cols = v),
          ),
          const SizedBox(height: 16),
          // Rows slider
          _DimensionSlider(
            label: 'Rows',
            value: _rows,
            min: 2,
            max: 10,
            color: const Color(0xFF00B894),
            onChanged: (v) => setState(() => _rows = v),
          ),
          const SizedBox(height: 24),

          // Quick presets
          Text('Quick Presets',
              style: GoogleFonts.poppins(
                  color: Colors.white38,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _preset(2, 2, 'Tiny'),
              _preset(3, 3, 'Small'),
              _preset(4, 4, 'Classic'),
              _preset(5, 5, 'Large'),
              _preset(6, 6, 'Huge'),
              _preset(4, 7, '4×7'),
              _preset(7, 4, '7×4'),
              _preset(3, 6, '3×6'),
              _preset(8, 5, '8×5'),
            ],
          ),
          const SizedBox(height: 20),
          _InfoChip(
            label: '$_cols × $_rows = ${_cols * _rows} boxes',
            icon: Icons.apps_rounded,
          ),
        ],
      ),
    );
  }

  Widget _preset(int c, int r, String label) {
    final selected = _cols == c && _rows == r;
    return GestureDetector(
      onTap: () => setState(() {
        _cols = c;
        _rows = r;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF6C5CE7).withOpacity(0.25)
              : const Color(0xFF2A2A40),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? const Color(0xFF6C5CE7)
                : Colors.white.withOpacity(0.1),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            color: selected ? Colors.white : Colors.white54,
            fontSize: 13,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

// ── Dimension slider ──────────────────────────────────────────────────────────
class _DimensionSlider extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final Color color;
  final ValueChanged<int> onChanged;

  const _DimensionSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E30),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: color.withOpacity(0.5)),
                ),
                child: Text(
                  '$value',
                  style: GoogleFonts.poppins(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: color,
              inactiveTrackColor: color.withOpacity(0.15),
              thumbColor: color,
              overlayColor: color.withOpacity(0.2),
              trackHeight: 4,
              thumbShape:
                  const RoundSliderThumbShape(enabledThumbRadius: 10),
            ),
            child: Slider(
              value: value.toDouble(),
              min: min.toDouble(),
              max: max.toDouble(),
              divisions: max - min,
              onChanged: (v) => onChanged(v.round()),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('$min',
                  style: GoogleFonts.poppins(
                      color: Colors.white30, fontSize: 11)),
              Text('$max',
                  style: GoogleFonts.poppins(
                      color: Colors.white30, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Live grid preview ─────────────────────────────────────────────────────────
class _GridPreview extends StatelessWidget {
  final int cols;
  final int rows;

  const _GridPreview({required this.cols, required this.rows});

  @override
  Widget build(BuildContext context) {
    const double maxW = 240;
    const double maxH = 120;
    final aspect = cols / rows;
    double w, h;
    if (aspect >= maxW / maxH) {
      w = maxW;
      h = maxW / aspect;
    } else {
      h = maxH;
      w = maxH * aspect;
    }

    return Container(
      width: maxW,
      height: maxH,
      alignment: Alignment.center,
      child: CustomPaint(
        size: Size(w, h),
        painter: _PreviewPainter(cols: cols, rows: rows),
      ),
    );
  }
}

class _PreviewPainter extends CustomPainter {
  final int cols;
  final int rows;

  const _PreviewPainter({required this.cols, required this.rows});

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 8.0;
    final cw = (size.width - pad * 2) / cols;
    final ch = (size.height - pad * 2) / rows;

    final linePaint = Paint()
      ..color = const Color(0xFF6C5CE7).withOpacity(0.35)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final dotPaint = Paint()..color = Colors.white.withOpacity(0.7);

    // lines
    for (int r = 0; r <= rows; r++) {
      for (int c = 0; c < cols; c++) {
        canvas.drawLine(Offset(pad + c * cw, pad + r * ch),
            Offset(pad + (c + 1) * cw, pad + r * ch), linePaint);
      }
    }
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c <= cols; c++) {
        canvas.drawLine(Offset(pad + c * cw, pad + r * ch),
            Offset(pad + c * cw, pad + (r + 1) * ch), linePaint);
      }
    }
    // dots
    for (int r = 0; r <= rows; r++) {
      for (int c = 0; c <= cols; c++) {
        canvas.drawCircle(Offset(pad + c * cw, pad + r * ch), 3, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(_PreviewPainter old) =>
      old.cols != cols || old.rows != rows;
}

// ── Step wrapper ─────────────────────────────────────────────────────────────
class _StepWrapper extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;
  final VoidCallback? onBack;
  final VoidCallback onNext;
  final String nextLabel;

  const _StepWrapper({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
    required this.onNext,
    required this.nextLabel,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 20),
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: const Color(0xFF6C5CE7).withOpacity(0.2),
              shape: BoxShape.circle,
              border: Border.all(
                  color: const Color(0xFF6C5CE7).withOpacity(0.5), width: 2),
            ),
            child: Icon(icon, color: const Color(0xFF6C5CE7), size: 34),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: GoogleFonts.poppins(fontSize: 15, color: Colors.white54),
          ),
          const SizedBox(height: 28),
          child,
          const SizedBox(height: 32),
          Row(
            children: [
              if (onBack != null) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: onBack,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: Colors.white24),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text('Back',
                        style: GoogleFonts.poppins(
                            color: Colors.white70,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: onNext,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C5CE7),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 8,
                    shadowColor:
                        const Color(0xFF6C5CE7).withOpacity(0.4),
                  ),
                  child: Text(
                    nextLabel,
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ── Player card ───────────────────────────────────────────────────────────────
class _PlayerCard extends StatelessWidget {
  final int index;
  final TextEditingController controller;
  final int selectedColorIndex;
  final ValueChanged<int> onColorSelected;

  const _PlayerCard({
    required this.index,
    required this.controller,
    required this.selectedColorIndex,
    required this.onColorSelected,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.playerColorOptions[selectedColorIndex];
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E30),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.35), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 2),
                ),
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: GoogleFonts.poppins(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: controller,
                  style: GoogleFonts.poppins(
                      color: Colors.white, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: 'Player ${index + 1} name',
                    hintStyle: GoogleFonts.poppins(color: Colors.white38),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                  textCapitalization: TextCapitalization.words,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text('Choose Color',
              style: GoogleFonts.poppins(
                  color: Colors.white38,
                  fontSize: 11,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(
              AppTheme.playerColorOptions.length,
              (ci) {
                final c = AppTheme.playerColorOptions[ci];
                final sel = ci == selectedColorIndex;
                return GestureDetector(
                  onTap: () => onColorSelected(ci),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: sel ? 34 : 28,
                    height: sel ? 34 : 28,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: sel ? Colors.white : Colors.transparent,
                        width: 2.5,
                      ),
                      boxShadow: sel
                          ? [
                              BoxShadow(
                                  color: c.withOpacity(0.6), blurRadius: 8)
                            ]
                          : [],
                    ),
                    child: sel
                        ? const Icon(Icons.check_rounded,
                            color: Colors.white, size: 16)
                        : null,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Info chip ─────────────────────────────────────────────────────────────────
class _InfoChip extends StatelessWidget {
  final String label;
  final IconData icon;

  const _InfoChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF6C5CE7).withOpacity(0.1),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
            color: const Color(0xFF6C5CE7).withOpacity(0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: const Color(0xFF6C5CE7), size: 16),
          const SizedBox(width: 8),
          Text(
            label,
            style: GoogleFonts.poppins(
              color: const Color(0xFF6C5CE7),
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
