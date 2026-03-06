# Domino Score Tracker Pro 🀄

A sleek, modern, and highly optimized Flutter application designed to track scores for 2-team Domino games. Built with Material 3, rich animations, and a premium dark-themed aesthetic.




<img width="311" height="685" alt="image" src="https://github.com/user-attachments/assets/98c5bf4a-ec6c-4ea4-9391-e00fcb354244" />


![Status](https://img.shields.io/badge/Status-Complete-success)
![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Web%20%7C%20Desktop-blue)
![Flutter](https://img.shields.io/badge/Flutter-^3.0.0-informational)

## ✨ Features

- **Double Team Tracking**: Effortlessly manage scores for "Team A" and "Team B".
- **Dynamic Team Names**: Tap on any team name to personalize it.
- **Customizable Winning Target**: Set your goal to 100, 150, 200, 250, or 300 points.
- **Efficient Score Entry**:
  - **Quick-Add Buttons**: Add common round scores (+5, +10, +15, etc.) with a single tap.
  - **Custom Number Pad**: Enter precise point values for complex rounds.
- **Comprehensive History**:
  - Detailed scrollable list of every round played.
  - Persistent undo functionality to correct mistakes instantly.
- **Premium UI/UX**:
  - **Dark Mode Excellence**: A deep, high-contrast dark theme with vibrant neon accents.
  - **Domino Aesthetic**: Subtle background patterns and iconography inspired by classic domino tiles.
  - **Celebrate Wins**: Explosive confetti and high-impact winner overlays when a team hits the target.

## 🎬 Animations

- **Score Rolling**: Scores don't just snap; they slide and fade beautifully using `AnimatedSwitcher`.
- **Floating Points**: Brief "+N" floating text animations provide immediate visual feedback when points are added.
- **Pulsing Selection**: The active team card features a subtle, breathing glow to indicate selection.
- **Victory Blast**: A full-screen confetti celebration using the `confetti` package.

## 🛠️ Technology Stack

- **Framework**: Flutter (Null Safety)
- **UI Design**: Material 3
- **Typography**: [Google Fonts (Outfit)](https://pub.dev/packages/google_fonts)
- **Animations**: Flutter Implicit Animations & [Confetti](https://pub.dev/packages/confetti)
- **Architecture**: Organized `StatefulWidget` for efficient state management in a single-file core logic.

## 🚀 Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) installed on your machine.
- A code editor like VS Code or Android Studio.

### Installation

1. **Clone the repository**:
   ```bash
   git clone https://github.com/BenarmasNADIR/domino-score-tracker-pro.git
   ```

2. **Navigate to the project directory**:
   ```bash
   cd domino-score-tracker-pro
   ```

3. **Install dependencies**:
   ```bash
   flutter pub get
   ```

4. **Run the application**:
   ```bash
   flutter run
   ```

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---
Developed with ❤️ by [BenarmasNADIR](https://github.com/BenarmasNADIR)
