# 🎮 Dots & Boxes — Flutter Game

A beautiful, fully-featured **Dots and Boxes** game built with Flutter, supporting 2–7 players with customizable colors and grid sizes.

---

## ✨ Features

- **2–7 players** with custom names and colors (8 color options)
- **6 grid sizes**: 2×2, 3×3, 4×4, 5×5, 6×6, 7×7
- **Bonus turn** when a player completes a box
- **Live score tracker** with animated player indicator
- **Hover preview** — see where you're about to draw before tapping
- **Box fill** with player color + initial letter
- **Scoreboard screen** with confetti 🎉, rankings (🥇🥈🥉), and % share
- **Post-game options**: Replay same settings / Edit settings / Main menu
- Beautiful **dark theme** with glassmorphism cards and glowing accents
- Works in **portrait and landscape**
- **No login, no data saved** — pure local fun

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK 3.10+
- Dart 3.0+
- Android Studio / VS Code with Flutter extension

### Run the game

```bash
cd dots_and_boxes
flutter pub get
flutter run
```

### Build APK (Android)

```bash
flutter build apk --release
```

The APK will be at `build/app/outputs/flutter-apk/app-release.apk`

### Build for iOS

```bash
flutter build ios --release
```

---

## 📁 Project Structure

```
lib/
├── main.dart                    # App entry point
├── theme/
│   └── app_theme.dart           # Colors, gradients, card styles
├── models/
│   ├── player.dart              # Player data model
│   └── game_state.dart          # Full game logic (lines, boxes, turns)
├── widgets/
│   └── game_board_painter.dart  # CustomPainter for the game grid
└── screens/
    ├── setup_screen.dart        # 3-step setup wizard
    ├── game_screen.dart         # Main gameplay screen
    └── scoreboard_screen.dart   # End game results + confetti
```

---

## 🎨 Dependencies

| Package | Purpose |
|---|---|
| `google_fonts` | Poppins typeface |
| `animated_text_kit` | (available for future animations) |
| `confetti` | Winner celebration effect |

---

## 🎯 How to Play

1. **Setup**: Choose number of players (2–7), set names & colors, pick grid size
2. **Take turns**: Tap between two dots to draw a line
3. **Score**: Complete all 4 sides of a box → it fills with your color and you get a **bonus turn**!
4. **Win**: When all boxes are claimed, the player with the most boxes wins
5. **After game**: Replay, edit settings, or go back to main menu
