import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:confetti/confetti.dart';
import 'package:google_fonts/google_fonts.dart';

// ─────────────────────────────────────────────────────────────────────────────
// MAIN ENTRY POINT
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const DominoScoreApp());
}

// ─────────────────────────────────────────────────────────────────────────────
// CONSTANTS & THEME COLORS
// ─────────────────────────────────────────────────────────────────────────────

/// Neon Blue accent for Team A
const Color kTeamAColor = Color(0xFF00E5FF);

/// Hot Pink / Magenta accent for Team B
const Color kTeamBColor = Color(0xFFFF4081);

/// Dark surface colors for the app background
const Color kDarkBg = Color(0xFF0D0D1A);
const Color kDarkSurface = Color(0xFF1A1A2E);
const Color kDarkCard = Color(0xFF16213E);
const Color kDarkDivider = Color(0xFF2A2A4A);

/// Quick-add point values for the domino score pad
const List<int> kQuickAddValues = [5, 10, 15, 20, 25, 30, 35];

/// Available winning targets
const List<int> kWinningTargets = [100, 150, 200, 250, 300];

// ─────────────────────────────────────────────────────────────────────────────
// DATA MODEL — Holds a single round entry for the score history
// ─────────────────────────────────────────────────────────────────────────────

/// Represents a single round entry in the score history.
/// [team] is 0 for Team A, 1 for Team B.
/// [points] is the number of points added.
/// [round] is the round number this entry belongs to.
class ScoreEntry {
  final int team; // 0 = Team A, 1 = Team B
  final int points;
  final int round;

  const ScoreEntry({
    required this.team,
    required this.points,
    required this.round,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// ROOT APP WIDGET
// ─────────────────────────────────────────────────────────────────────────────

class DominoScoreApp extends StatelessWidget {
  const DominoScoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Domino Score Tracker',
      debugShowCheckedModeBanner: false,
      // Material 3 dark theme with custom color scheme
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kDarkBg,
        colorScheme: ColorScheme.dark(
          primary: kTeamAColor,
          secondary: kTeamBColor,
          surface: kDarkSurface,
          onSurface: Colors.white,
        ),
        textTheme: GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme),
        appBarTheme: AppBarTheme(
          backgroundColor: kDarkBg,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      home: const ScoreTrackerScreen(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MAIN SCORE TRACKER SCREEN
// ─────────────────────────────────────────────────────────────────────────────

class ScoreTrackerScreen extends StatefulWidget {
  const ScoreTrackerScreen({super.key});

  @override
  State<ScoreTrackerScreen> createState() => _ScoreTrackerScreenState();
}

class _ScoreTrackerScreenState extends State<ScoreTrackerScreen>
    with TickerProviderStateMixin {
  // ── State Variables ──────────────────────────────────────────────────────

  /// Team names — editable by tapping
  String _teamAName = 'Team A';
  String _teamBName = 'Team B';

  /// Current scores for each team
  int _teamAScore = 0;
  int _teamBScore = 0;

  /// Which team is currently selected for adding points (0 = A, 1 = B)
  int _selectedTeam = 0;

  /// Winning target score
  int _winningTarget = 200;

  /// Score history — list of all rounds played
  final List<ScoreEntry> _history = [];

  /// Current round counter
  int _currentRound = 1;

  /// Custom point input value (from the number pad)
  String _customInput = '';

  /// Whether the game has been won
  bool _gameWon = false;

  /// Index of the winning team (0 or 1)
  int _winnerTeam = -1;

  // ── Animation Controllers ───────────────────────────────────────────────

  /// Controls the floating "+N" animation when points are added
  late AnimationController _floatingTextController;
  late Animation<double> _floatingTextOpacity;
  late Animation<Offset> _floatingTextSlide;

  /// The text to display in the floating animation (e.g. "+15")
  String _floatingText = '';

  /// Which team's side to show the floating text on (0 or 1)
  int _floatingTeam = 0;

  /// Confetti controller for the winning celebration
  late ConfettiController _confettiController;

  /// Pulse animation for the selected team card
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    // Floating text animation: rises and fades out over 800ms
    _floatingTextController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _floatingTextOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _floatingTextController,
        curve: const Interval(0.4, 1.0, curve: Curves.easeOut),
      ),
    );
    _floatingTextSlide =
        Tween<Offset>(begin: Offset.zero, end: const Offset(0, -1.5)).animate(
          CurvedAnimation(
            parent: _floatingTextController,
            curve: Curves.easeOutCubic,
          ),
        );

    // Confetti plays for 3 seconds on win
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );

    // Subtle pulse animation for the selected team indicator
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _floatingTextController.dispose();
    _confettiController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  // ── Score Logic ─────────────────────────────────────────────────────────

  /// Adds [points] to the currently selected team.
  /// Triggers floating text animation and checks for a win condition.
  void _addPoints(int points) {
    if (_gameWon || points <= 0) return;

    // Haptic feedback for a satisfying button press
    HapticFeedback.mediumImpact();

    setState(() {
      // Add points to the selected team
      if (_selectedTeam == 0) {
        _teamAScore += points;
      } else {
        _teamBScore += points;
      }

      // Record in history
      _history.add(
        ScoreEntry(team: _selectedTeam, points: points, round: _currentRound),
      );
      _currentRound++;

      // Setup floating text animation
      _floatingText = '+$points';
      _floatingTeam = _selectedTeam;
      _floatingTextController.forward(from: 0);

      // Clear custom input after adding
      _customInput = '';

      // Check for win
      _checkWinCondition();
    });
  }

  /// Checks if either team has reached or exceeded the winning target.
  void _checkWinCondition() {
    if (_teamAScore >= _winningTarget) {
      _gameWon = true;
      _winnerTeam = 0;
      _confettiController.play();
    } else if (_teamBScore >= _winningTarget) {
      _gameWon = true;
      _winnerTeam = 1;
      _confettiController.play();
    }
  }

  /// Undoes the last score entry from the history.
  void _undoLast() {
    if (_history.isEmpty) return;

    HapticFeedback.lightImpact();

    setState(() {
      final last = _history.removeLast();
      if (last.team == 0) {
        _teamAScore -= last.points;
      } else {
        _teamBScore -= last.points;
      }
      _currentRound--;
      _gameWon = false;
      _winnerTeam = -1;
    });
  }

  /// Resets the entire game after user confirmation.
  void _resetGame() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kDarkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Reset Game?',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        content: Text(
          'All scores and history will be cleared. This cannot be undone.',
          style: GoogleFonts.outfit(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: GoogleFonts.outfit(color: Colors.white54),
            ),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _teamAScore = 0;
                _teamBScore = 0;
                _history.clear();
                _currentRound = 1;
                _gameWon = false;
                _winnerTeam = -1;
                _customInput = '';
              });
            },
            style: FilledButton.styleFrom(
              backgroundColor: kTeamBColor.withValues(alpha: 0.8),
            ),
            child: Text('Reset', style: GoogleFonts.outfit()),
          ),
        ],
      ),
    );
  }

  /// Shows a dialog to edit the team name.
  void _editTeamName(int team) {
    final controller = TextEditingController(
      text: team == 0 ? _teamAName : _teamBName,
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kDarkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Edit Team Name',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 15,
          style: GoogleFonts.outfit(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Enter team name',
            hintStyle: GoogleFonts.outfit(color: Colors.white38),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: team == 0 ? kTeamAColor : kTeamBColor,
              ),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: team == 0 ? kTeamAColor : kTeamBColor,
                width: 2,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: GoogleFonts.outfit(color: Colors.white54),
            ),
          ),
          FilledButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                setState(() {
                  if (team == 0) {
                    _teamAName = name;
                  } else {
                    _teamBName = name;
                  }
                });
              }
              Navigator.pop(ctx);
            },
            style: FilledButton.styleFrom(
              backgroundColor: team == 0
                  ? kTeamAColor.withValues(alpha: 0.8)
                  : kTeamBColor.withValues(alpha: 0.8),
            ),
            child: Text('Save', style: GoogleFonts.outfit()),
          ),
        ],
      ),
    );
  }

  /// Shows a bottom sheet to select the winning target score.
  void _showTargetPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: kDarkCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              'Set Winning Score',
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: kWinningTargets.map((target) {
                final isSelected = target == _winningTarget;
                return ChoiceChip(
                  label: Text(
                    '$target',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w600,
                      color: isSelected ? kDarkBg : Colors.white70,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: kTeamAColor,
                  backgroundColor: kDarkSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: isSelected ? kTeamAColor : kDarkDivider,
                    ),
                  ),
                  onSelected: (selected) {
                    if (selected) {
                      setState(() => _winningTarget = target);
                      Navigator.pop(ctx);
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  /// Shows the score history in a bottom sheet.
  void _showHistory() {
    showModalBottomSheet(
      context: context,
      backgroundColor: kDarkCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.85,
        expand: false,
        builder: (ctx, scrollController) => Column(
          children: [
            // Drag handle
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Score History',
                    style: GoogleFonts.outfit(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  // Undo button for the last entry
                  if (_history.isNotEmpty)
                    IconButton.filled(
                      onPressed: () {
                        _undoLast();
                        Navigator.pop(ctx);
                      },
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white10,
                      ),
                      icon: const Icon(Icons.undo_rounded, size: 20),
                      tooltip: 'Undo last',
                    ),
                ],
              ),
            ),
            const Divider(color: kDarkDivider, height: 1),
            Expanded(
              child: _history.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.history_rounded,
                            size: 48,
                            color: Colors.white12,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No rounds played yet',
                            style: GoogleFonts.outfit(color: Colors.white30),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      // Show history in reverse (most recent first)
                      itemCount: _history.length,
                      itemBuilder: (ctx, index) {
                        final entry = _history[_history.length - 1 - index];
                        final teamColor = entry.team == 0
                            ? kTeamAColor
                            : kTeamBColor;
                        final teamName = entry.team == 0
                            ? _teamAName
                            : _teamBName;
                        return ListTile(
                          leading: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: teamColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Center(
                              child: Text(
                                'R${entry.round}',
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: teamColor,
                                ),
                              ),
                            ),
                          ),
                          title: Text(
                            teamName,
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          trailing: Text(
                            '+${entry.points}',
                            style: GoogleFonts.outfit(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: teamColor,
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ── BUILD ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ── App Bar ─────────────────────────────────────────────────────────
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Domino icon — two dots
            _buildDominoDots(),
            const SizedBox(width: 10),
            Text('Domino Tracker', style: GoogleFonts.outfit()),
          ],
        ),
        actions: [
          // Target score button
          TextButton.icon(
            onPressed: _showTargetPicker,
            icon: const Icon(Icons.flag_rounded, size: 18),
            label: Text(
              '$_winningTarget',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
            ),
            style: TextButton.styleFrom(foregroundColor: kTeamAColor),
          ),
          // Reset button
          IconButton(
            onPressed: _resetGame,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Reset Game',
          ),
        ],
      ),
      body: Stack(
        children: [
          // ── Subtle domino dots background decoration ─────────────────
          Positioned.fill(child: _DominoBackground()),

          // ── Main content ────────────────────────────────────────────
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 8),

                // ── Score Cards Row ───────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      // Team A card
                      Expanded(
                        child: _buildTeamCard(
                          team: 0,
                          name: _teamAName,
                          score: _teamAScore,
                          color: kTeamAColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Domino-style divider
                      _buildCenterDivider(),
                      const SizedBox(width: 12),
                      // Team B card
                      Expanded(
                        child: _buildTeamCard(
                          team: 1,
                          name: _teamBName,
                          score: _teamBScore,
                          color: kTeamBColor,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // ── Progress Bars ─────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _buildProgressBars(),
                ),

                const SizedBox(height: 24),

                // ── Quick Add Buttons ─────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildQuickAddGrid(),
                ),

                const SizedBox(height: 16),

                // ── Custom Number Pad ─────────────────────────────────
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildNumberPad(),
                  ),
                ),

                // ── Bottom Bar ────────────────────────────────────────
                _buildBottomBar(),
              ],
            ),
          ),

          // ── Floating Point Animation Overlay ────────────────────────
          // Uses SlideTransition and FadeTransition to show "+N" rising
          // and fading out from the selected team's score area.
          if (_floatingText.isNotEmpty)
            Positioned(
              top: 120,
              left: _floatingTeam == 0 ? 60 : null,
              right: _floatingTeam == 1 ? 60 : null,
              child: SlideTransition(
                position: _floatingTextSlide,
                child: FadeTransition(
                  opacity: _floatingTextOpacity,
                  child: Text(
                    _floatingText,
                    style: GoogleFonts.outfit(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      color: _floatingTeam == 0 ? kTeamAColor : kTeamBColor,
                      shadows: [
                        Shadow(
                          color:
                              (_floatingTeam == 0 ? kTeamAColor : kTeamBColor)
                                  .withValues(alpha: 0.5),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // ── Confetti Overlay ────────────────────────────────────────
          // Aligned to the top-center; plays when a team wins.
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: [
                kTeamAColor,
                kTeamBColor,
                Colors.amber,
                Colors.white,
                Colors.purpleAccent,
              ],
              numberOfParticles: 30,
              maxBlastForce: 40,
              minBlastForce: 10,
              emissionFrequency: 0.06,
              gravity: 0.15,
            ),
          ),

          // ── Winner Overlay ──────────────────────────────────────────
          if (_gameWon) _buildWinnerOverlay(),
        ],
      ),
    );
  }

  // ── Widget Builders ─────────────────────────────────────────────────────

  /// Builds a small domino icon with two dots for the app bar.
  Widget _buildDominoDots() {
    return Container(
      width: 28,
      height: 14,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.white54, width: 1.5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          Expanded(
            child: Center(
              child: Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: kTeamAColor,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          Container(width: 1, color: Colors.white54),
          Expanded(
            child: Center(
              child: Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: kTeamBColor,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds the team score card. This is the main display area for each team.
  /// Uses [AnimatedSwitcher] so score changes animate smoothly.
  Widget _buildTeamCard({
    required int team,
    required String name,
    required int score,
    required Color color,
  }) {
    final isSelected = _selectedTeam == team;
    final progress = _winningTarget > 0
        ? (score / _winningTarget).clamp(0.0, 1.0)
        : 0.0;

    return GestureDetector(
      onTap: () {
        if (!_gameWon) {
          HapticFeedback.selectionClick();
          setState(() => _selectedTeam = team);
        }
      },
      child: AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          // Subtle glow pulse when this team is selected
          final glowOpacity = isSelected
              ? 0.15 + (_pulseAnimation.value * 0.1)
              : 0.0;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
            decoration: BoxDecoration(
              color: kDarkCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? color.withValues(alpha: 0.6) : kDarkDivider,
                width: isSelected ? 2 : 1,
              ),
              boxShadow: [
                if (isSelected)
                  BoxShadow(
                    color: color.withValues(alpha: glowOpacity),
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
              ],
            ),
            child: Column(
              children: [
                // Team name (tappable to edit)
                GestureDetector(
                  onTap: () => _editTeamName(team),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: color.withValues(alpha: 0.5),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          name,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.white70,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.edit_rounded, size: 12, color: Colors.white30),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Animated score display using AnimatedSwitcher
                // When the score changes, the old number slides out
                // and the new number slides in, creating a smooth
                // rolling counter effect.
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  transitionBuilder: (child, animation) {
                    // Slide from bottom to center for the entering widget
                    final slideIn =
                        Tween<Offset>(
                          begin: const Offset(0, 0.3),
                          end: Offset.zero,
                        ).animate(
                          CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeOutBack,
                          ),
                        );
                    return SlideTransition(
                      position: slideIn,
                      child: FadeTransition(opacity: animation, child: child),
                    );
                  },
                  child: Text(
                    '$score',
                    // Key ensures AnimatedSwitcher detects the change
                    key: ValueKey<int>(score),
                    style: GoogleFonts.outfit(
                      fontSize: 52,
                      fontWeight: FontWeight.w800,
                      color: color,
                      height: 1,
                      shadows: [
                        Shadow(
                          color: color.withValues(alpha: 0.3),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Mini progress indicator
                Container(
                  height: 3,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    color: Colors.white10,
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        gradient: LinearGradient(
                          colors: [color.withValues(alpha: 0.5), color],
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 6),

                // "Selected" label
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: isSelected ? 1.0 : 0.0,
                  child: Text(
                    'SELECTED',
                    style: GoogleFonts.outfit(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: color,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// A decorative center divider styled like a domino tile separator.
  Widget _buildCenterDivider() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 3,
          height: 30,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [kTeamAColor.withValues(alpha: 0.3), Colors.transparent],
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 6),
        // Center dot — like a domino divider
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white24, width: 1.5),
          ),
          child: Center(
            child: Container(
              width: 4,
              height: 4,
              decoration: const BoxDecoration(
                color: Colors.white24,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 3,
          height: 30,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, kTeamBColor.withValues(alpha: 0.3)],
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }

  /// Compact progress bars showing how close each team is to winning.
  Widget _buildProgressBars() {
    final progressA = _winningTarget > 0
        ? (_teamAScore / _winningTarget).clamp(0.0, 1.0)
        : 0.0;
    final progressB = _winningTarget > 0
        ? (_teamBScore / _winningTarget).clamp(0.0, 1.0)
        : 0.0;

    return Row(
      children: [
        Text(
          _teamAName,
          style: GoogleFonts.outfit(fontSize: 11, color: kTeamAColor),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: Stack(
                children: [
                  Container(color: Colors.white10),
                  AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.centerLeft,
                    widthFactor: progressA,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            kTeamAColor.withValues(alpha: 0.4),
                            kTeamAColor,
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: Stack(
                children: [
                  Container(color: Colors.white10),
                  AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.centerLeft,
                    widthFactor: progressB,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            kTeamBColor.withValues(alpha: 0.4),
                            kTeamBColor,
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          _teamBName,
          style: GoogleFonts.outfit(fontSize: 11, color: kTeamBColor),
        ),
      ],
    );
  }

  /// Grid of quick-add buttons (e.g. +5, +10, +15...).
  Widget _buildQuickAddGrid() {
    final selectedColor = _selectedTeam == 0 ? kTeamAColor : kTeamBColor;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: kQuickAddValues.map((value) {
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _addPoints(value),
            borderRadius: BorderRadius.circular(14),
            splashColor: selectedColor.withValues(alpha: 0.2),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 72,
              height: 44,
              decoration: BoxDecoration(
                color: selectedColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selectedColor.withValues(alpha: 0.25),
                ),
              ),
              child: Center(
                child: Text(
                  '+$value',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: selectedColor,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  /// A custom number pad for entering an arbitrary point value.
  Widget _buildNumberPad() {
    final selectedColor = _selectedTeam == 0 ? kTeamAColor : kTeamBColor;

    return Column(
      children: [
        // Display current input
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
          decoration: BoxDecoration(
            color: kDarkCard,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _customInput.isEmpty ? 'Custom points' : _customInput,
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: _customInput.isEmpty ? Colors.white24 : Colors.white,
                  ),
                ),
              ),
              if (_customInput.isNotEmpty)
                IconButton(
                  onPressed: () {
                    final val = int.tryParse(_customInput);
                    if (val != null && val > 0) {
                      _addPoints(val);
                    }
                  },
                  icon: Icon(
                    Icons.check_circle_rounded,
                    color: selectedColor,
                    size: 32,
                  ),
                  tooltip: 'Add points',
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Number pad grid (1-9, C, 0, ⌫)
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Layout uses Expanded to distribute remaining space
              return Column(
                children: [
                  // Rows 1-3
                  for (int row = 0; row < 3; row++) ...[
                    Expanded(
                      child: Row(
                        children: [
                          for (int col = 0; col < 3; col++) ...[
                            if (col > 0) const SizedBox(width: 6),
                            Expanded(
                              child: _buildNumberButton(
                                '${row * 3 + col + 1}',
                                selectedColor,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (row < 2) const SizedBox(height: 6),
                  ],
                  const SizedBox(height: 6),
                  // Bottom row: C, 0, ⌫
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildNumberButton(
                            'C',
                            selectedColor,
                            isAction: true,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(child: _buildNumberButton('0', selectedColor)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _buildNumberButton(
                            '⌫',
                            selectedColor,
                            isAction: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  /// Individual number pad button.
  Widget _buildNumberButton(
    String label,
    Color color, {
    bool isAction = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          setState(() {
            if (label == 'C') {
              _customInput = '';
            } else if (label == '⌫') {
              if (_customInput.isNotEmpty) {
                _customInput = _customInput.substring(
                  0,
                  _customInput.length - 1,
                );
              }
            } else {
              // Append digit — cap at 4 digits to prevent absurd scores
              if (_customInput.length < 4) {
                _customInput += label;
              }
            }
          });
        },
        borderRadius: BorderRadius.circular(12),
        splashColor: color.withValues(alpha: 0.15),
        child: Container(
          decoration: BoxDecoration(
            color: isAction
                ? Colors.white.withValues(alpha: 0.05)
                : kDarkSurface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: isAction ? 18 : 22,
                fontWeight: FontWeight.w600,
                color: isAction ? Colors.white54 : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Bottom bar with the history button and undo button.
  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: kDarkSurface,
        border: Border(top: BorderSide(color: kDarkDivider, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // History button
            Expanded(
              child: FilledButton.icon(
                onPressed: _showHistory,
                icon: const Icon(Icons.history_rounded, size: 18),
                label: Text(
                  'History (${_history.length})',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white10,
                  foregroundColor: Colors.white70,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Undo button
            FilledButton.icon(
              onPressed: _history.isNotEmpty ? _undoLast : null,
              icon: const Icon(Icons.undo_rounded, size: 18),
              label: Text(
                'Undo',
                style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white10,
                foregroundColor: Colors.white70,
                disabledBackgroundColor: Colors.white.withValues(alpha: 0.03),
                disabledForegroundColor: Colors.white24,
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 20,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Winner overlay — displays when a team reaches the winning score.
  /// Uses a scale + fade animation to smoothly present the victory card.
  Widget _buildWinnerOverlay() {
    final winnerName = _winnerTeam == 0 ? _teamAName : _teamBName;
    final winnerColor = _winnerTeam == 0 ? kTeamAColor : kTeamBColor;
    final winnerScore = _winnerTeam == 0 ? _teamAScore : _teamBScore;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      color: kDarkBg.withValues(alpha: 0.85),
      child: Center(
        child: TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 600),
          tween: Tween(begin: 0.0, end: 1.0),
          curve: Curves.easeOutBack,
          builder: (context, value, child) {
            return Transform.scale(
              scale: value,
              child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
            );
          },
          child: Container(
            margin: const EdgeInsets.all(32),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: kDarkCard,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: winnerColor.withValues(alpha: 0.4),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: winnerColor.withValues(alpha: 0.2),
                  blurRadius: 40,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Trophy icon with glow
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: winnerColor.withValues(alpha: 0.15),
                    boxShadow: [
                      BoxShadow(
                        color: winnerColor.withValues(alpha: 0.3),
                        blurRadius: 24,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.emoji_events_rounded,
                    size: 44,
                    color: winnerColor,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  '🎉 WINNER! 🎉',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white54,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  winnerName,
                  style: GoogleFonts.outfit(
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    color: winnerColor,
                    shadows: [
                      Shadow(
                        color: winnerColor.withValues(alpha: 0.4),
                        blurRadius: 16,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Score: $winnerScore',
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _undoLast,
                      icon: const Icon(Icons.undo_rounded, size: 18),
                      label: Text(
                        'Undo',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: Colors.white24),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: () {
                        setState(() {
                          _teamAScore = 0;
                          _teamBScore = 0;
                          _history.clear();
                          _currentRound = 1;
                          _gameWon = false;
                          _winnerTeam = -1;
                          _customInput = '';
                        });
                      },
                      icon: const Icon(Icons.replay_rounded, size: 18),
                      label: Text(
                        'New Game',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: winnerColor,
                        foregroundColor: kDarkBg,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ANIMATED FRACTIONALLY SIZED BOX
// An implicit animation wrapper around FractionallySizedBox so we can
// smoothly animate the progress bar width.
// ─────────────────────────────────────────────────────────────────────────────

class AnimatedFractionallySizedBox extends ImplicitlyAnimatedWidget {
  final double widthFactor;
  final AlignmentGeometry alignment;
  final Widget? child;

  const AnimatedFractionallySizedBox({
    super.key,
    required this.widthFactor,
    required this.alignment,
    required super.duration,
    super.curve,
    this.child,
  });

  @override
  ImplicitlyAnimatedWidgetState<AnimatedFractionallySizedBox> createState() =>
      _AnimatedFractionallySizedBoxState();
}

class _AnimatedFractionallySizedBoxState
    extends AnimatedWidgetBaseState<AnimatedFractionallySizedBox> {
  Tween<double>? _widthFactor;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _widthFactor =
        visitor(
              _widthFactor,
              widget.widthFactor,
              (dynamic value) => Tween<double>(begin: value as double),
            )
            as Tween<double>?;
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: widget.alignment,
      widthFactor: _widthFactor?.evaluate(animation) ?? widget.widthFactor,
      child: widget.child,
    );
  }
}

// AnimatedBuilder is built-in to Flutter — no custom wrapper needed.

// ─────────────────────────────────────────────────────────────────────────────
// DOMINO BACKGROUND DECORATION
// Subtle domino-dot pattern drawn behind the main UI for visual flair.
// ─────────────────────────────────────────────────────────────────────────────

class _DominoBackground extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _DominiDotsPainter(), size: Size.infinite);
  }
}

class _DominiDotsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.015)
      ..style = PaintingStyle.fill;

    final random = Random(42); // Fixed seed for consistent pattern
    const dotRadius = 3.0;
    const spacing = 60.0;

    for (double x = spacing; x < size.width; x += spacing) {
      for (double y = spacing; y < size.height; y += spacing) {
        // Only draw some dots for a scattered, organic feel
        if (random.nextDouble() > 0.6) {
          canvas.drawCircle(
            Offset(
              x + random.nextDouble() * 10 - 5,
              y + random.nextDouble() * 10 - 5,
            ),
            dotRadius,
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
