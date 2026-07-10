import 'player.dart';

class GameState {
  final int cols; // number of boxes horizontally
  final int rows; // number of boxes vertically
  final List<Player> players;
  int currentPlayerIndex;
  bool gameOver;

  // hLines[r][c] — top edge of box at (r,c); also bottom edge of box at (r-1,c)
  // r: 0..(rows),  c: 0..(cols-1)
  late List<List<int?>> hLines;

  // vLines[r][c] — left edge of box at (r,c); also right edge of box at (r,c-1)
  // r: 0..(rows-1), c: 0..(cols)
  late List<List<int?>> vLines;

  // boxes[r][c] — owner index or null
  late List<List<int?>> boxes;

  int get totalBoxes => cols * rows;
  int get claimedBoxes => players.fold(0, (s, p) => s + p.score);

  // Legacy compat — used when cols == rows
  int get gridSize => cols;

  GameState({
    required this.cols,
    required this.rows,
    required this.players,
    this.currentPlayerIndex = 0,
    this.gameOver = false,
  }) {
    _initBoard();
  }

  void _initBoard() {
    // hLines: (rows+1) rows × cols cols
    hLines = List.generate(rows + 1, (_) => List.filled(cols, null));
    // vLines: rows rows × (cols+1) cols
    vLines = List.generate(rows, (_) => List.filled(cols + 1, null));
    // boxes: rows × cols
    boxes = List.generate(rows, (_) => List.filled(cols, null));
    for (final p in players) p.score = 0;
    currentPlayerIndex = 0;
    gameOver = false;
  }

  void reset() => _initBoard();

  bool drawHorizontalLine(int row, int col) {
    if (hLines[row][col] != null) return false;
    hLines[row][col] = currentPlayerIndex;
    return _checkBoxes();
  }

  bool drawVerticalLine(int row, int col) {
    if (vLines[row][col] != null) return false;
    vLines[row][col] = currentPlayerIndex;
    return _checkBoxes();
  }

  bool _checkBoxes() {
    bool anyNew = false;
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (boxes[r][c] == null && _isComplete(r, c)) {
          boxes[r][c] = currentPlayerIndex;
          players[currentPlayerIndex].score++;
          anyNew = true;
        }
      }
    }
    if (claimedBoxes >= totalBoxes) gameOver = true;
    return anyNew;
  }

  bool _isComplete(int r, int c) =>
      hLines[r][c] != null &&
      hLines[r + 1][c] != null &&
      vLines[r][c] != null &&
      vLines[r][c + 1] != null;

  bool isHLinePlaced(int r, int c) => hLines[r][c] != null;
  bool isVLinePlaced(int r, int c) => vLines[r][c] != null;
  int? hLineOwner(int r, int c) => hLines[r][c];
  int? vLineOwner(int r, int c) => vLines[r][c];

  Player get currentPlayer => players[currentPlayerIndex];

  List<Player> get winners {
    if (!gameOver) return [];
    final max = players.map((p) => p.score).reduce((a, b) => a > b ? a : b);
    return players.where((p) => p.score == max).toList();
  }

  void nextPlayer() {
    currentPlayerIndex = (currentPlayerIndex + 1) % players.length;
  }
}
