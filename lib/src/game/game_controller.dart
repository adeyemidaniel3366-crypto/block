import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/ad_ids.dart';
import '../ads/ad_service.dart';
import '../l10n/app_strings.dart';
import '../models/piece.dart';
import 'board_logic.dart';
import 'piece_generator.dart';
import 'scoring.dart';

enum AppScreen { home, game, gameOver, settings, stats }

enum SoundCue {
  place,
  invalid,
  clear,
  combo,
  hammer,
  bomb,
  shuffle,
  revive,
  newBest,
  gameOver,
  reward,
  tap,
}

class DailyGoalItem {
  const DailyGoalItem({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.target,
    required this.rewardCoins,
    required this.rewardHammers,
    required this.claimed,
  });

  final int index;
  final String title;
  final String subtitle;
  final int progress;
  final int target;
  final int rewardCoins;
  final int rewardHammers;
  final bool claimed;

  bool get isCompleted => progress >= target;
  bool get canClaim => isCompleted && !claimed;
  double get fraction => (progress / target).clamp(0.0, 1.0);
}

class GameEffect {
  const GameEffect({
    required this.id,
    required this.kind,
    this.cells = const {},
    this.points = 0,
    this.combo = 0,
    this.lines = 0,
    this.newBest = false,
    this.colorByCell = const {},
  });

  final int id;
  final String kind;
  final Set<Point<int>> cells;
  final Map<Point<int>, int> colorByCell;
  final int points;
  final int combo;
  final int lines;
  final bool newBest;
}

class GameController extends ChangeNotifier {
  GameController({Random? random, SharedPreferences? preferences})
    : this._(random ?? Random(), preferences);

  GameController._(this._random, this._preferences)
    : _generator = PieceGenerator(_random);

  static const hammerPrice = 100;
  static const hammerReward = 1;
  static const bombPrice = 200;
  static const bombReward = 1;
  static const shufflePrice = 150;
  static const shuffleReward = 1;

  static const _bestKey = 'best_score';
  static const _coinsKey = 'coins';
  static const _hammersKey = 'hammers';
  static const _bombsKey = 'bombs';
  static const _shufflesKey = 'shuffles';
  static const _gamesKey = 'games_played';
  static const _bestComboKey = 'best_combo';
  static const _longestRunKey = 'longest_run_pieces';
  static const _totalLinesKey = 'total_lines_cleared';
  static const _totalPiecesKey = 'total_pieces_placed';
  static const _soundKey = 'sound_enabled';
  static const _vibrationKey = 'vibration_enabled';
  static const _effectsKey = 'reduce_effects';
  static const _dailyBonusKey = 'last_daily_bonus_date';
  static const _weeklyStreakKey = 'weekly_login_streak';
  static const _tutorialKey = 'tutorial_completed';
  static const _languageKey = 'app_language';
  static const _adFormatKey = 'supplied_ad_unit_format';

  static const _dailyGoalsDateKey = 'daily_goals_date';
  static const _dailyLinesKey = 'daily_lines_cleared';
  static const _dailyComboKey = 'daily_max_combo';
  static const _dailyPiecesKey = 'daily_pieces_placed';
  static const _dailyClaimed0Key = 'daily_goal_claimed_0';
  static const _dailyClaimed1Key = 'daily_goal_claimed_1';
  static const _dailyClaimed2Key = 'daily_goal_claimed_2';

  final Random _random;
  final PieceGenerator _generator;
  final SharedPreferences? _preferences;

  AppScreen screen = AppScreen.home;
  List<List<int?>> board = BoardLogic.emptyBoard();
  List<Piece> tray = const [];
  List<int> traySlotVersion = [0, 0, 0];
  int score = 0;
  int bestScore = 0;
  int coins = 0;
  int hammers = 2;
  int bombs = 1;
  int shuffles = 2;
  int gamesPlayed = 0;
  int combo = 0;
  int bestCombo = 0;
  int longestRunPieces = 0;
  int currentRunPieces = 0;
  int totalLinesCleared = 0;
  int totalPiecesPlaced = 0;
  int weeklyStreak = 1;
  String? _lastDailyBonusDate;

  // Daily goals tracking
  String? _dailyGoalsDate;
  int dailyLinesCleared = 0;
  int dailyMaxCombo = 0;
  int dailyPiecesPlaced = 0;
  List<bool> dailyGoalClaimed = [false, false, false];

  // Onboarding, Localization & Ad Format
  bool tutorialCompleted = true;
  String languageCode = 'en';
  AdUnitFormat suppliedAdFormat = AdUnitFormat.rewarded;

  int _gameStartBest = 0;
  int _effectId = 0;
  int _soundId = 0;
  int _activePieceSlot = -1;
  bool isPaused = false;
  bool isGameOver = false;
  bool reviveUsed = false;
  bool newBestThisGame = false;
  bool hammerArmed = false;
  bool bombArmed = false;
  bool soundEnabled = true;
  bool vibrationEnabled = true;
  bool reduceEffects = false;
  GameEffect? effect;
  SoundCue? soundCue;
  bool showInterstitialAfterGameOver = false;
  DateTime? lastInterstitialAt;
  bool _pendingInterstitial = false;

  int get effectId => _effectId;
  int get soundId => _soundId;
  int get activePieceSlot => _activePieceSlot;
  AppStrings get strings => AppStrings.of(languageCode);

  bool get canClaimDailyBonus {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return _lastDailyBonusDate != today;
  }

  static const weeklyRewards = [
    (coins: 50, hammers: 0, bombs: 0, shuffles: 0, title: '50 Coins'),
    (
      coins: 50,
      hammers: 1,
      bombs: 0,
      shuffles: 0,
      title: '1 Hammer + 50 Coins',
    ),
    (coins: 100, hammers: 0, bombs: 0, shuffles: 0, title: '100 Coins'),
    (
      coins: 100,
      hammers: 0,
      bombs: 0,
      shuffles: 1,
      title: '1 Shuffle + 100 Coins',
    ),
    (coins: 150, hammers: 0, bombs: 0, shuffles: 0, title: '150 Coins'),
    (
      coins: 150,
      hammers: 0,
      bombs: 1,
      shuffles: 0,
      title: '1 Bomb + 150 Coins',
    ),
    (coins: 300, hammers: 2, bombs: 1, shuffles: 1, title: 'Mega Gift!'),
  ];

  void _ensureDailyGoalsFresh() {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (_dailyGoalsDate == today) return;
    _dailyGoalsDate = today;
    dailyLinesCleared = 0;
    dailyMaxCombo = 0;
    dailyPiecesPlaced = 0;
    dailyGoalClaimed = [false, false, false];
    _preferences?.setString(_dailyGoalsDateKey, today);
    _persistInt(_dailyLinesKey, 0);
    _persistInt(_dailyComboKey, 0);
    _persistInt(_dailyPiecesKey, 0);
    _persistBool(_dailyClaimed0Key, false);
    _persistBool(_dailyClaimed1Key, false);
    _persistBool(_dailyClaimed2Key, false);
  }

  List<DailyGoalItem> get dailyGoals {
    _ensureDailyGoalsFresh();
    return [
      DailyGoalItem(
        index: 0,
        title: 'Line Breaker',
        subtitle: 'Clear 10 lines today',
        progress: dailyLinesCleared,
        target: 10,
        rewardCoins: 60,
        rewardHammers: 0,
        claimed: dailyGoalClaimed[0],
      ),
      DailyGoalItem(
        index: 1,
        title: 'Combo Master',
        subtitle: 'Reach a ×3 or higher combo',
        progress: dailyMaxCombo,
        target: 3,
        rewardCoins: 0,
        rewardHammers: 1,
        claimed: dailyGoalClaimed[1],
      ),
      DailyGoalItem(
        index: 2,
        title: 'Block Architect',
        subtitle: 'Place 25 blocks on the board',
        progress: dailyPiecesPlaced,
        target: 25,
        rewardCoins: 80,
        rewardHammers: 0,
        claimed: dailyGoalClaimed[2],
      ),
    ];
  }

  int get claimableDailyGoalsCount =>
      dailyGoals.where((goal) => goal.canClaim).length;

  bool claimDailyGoal(int index) {
    final goals = dailyGoals;
    if (index < 0 || index >= goals.length) return false;
    final goal = goals[index];
    if (!goal.canClaim) return false;

    dailyGoalClaimed = List<bool>.of(dailyGoalClaimed);
    dailyGoalClaimed[index] = true;
    coins += goal.rewardCoins;
    hammers += goal.rewardHammers;

    _persistInt(_coinsKey, coins);
    _persistInt(_hammersKey, hammers);
    final claimedKey = switch (index) {
      0 => _dailyClaimed0Key,
      1 => _dailyClaimed1Key,
      _ => _dailyClaimed2Key,
    };
    _persistBool(claimedKey, true);
    _play(SoundCue.reward);
    notifyListeners();
    return true;
  }

  bool claimDailyBonus() => claimWeeklyReward(doubleReward: false);

  bool claimWeeklyReward({bool doubleReward = false}) {
    if (!canClaimDailyBonus) return false;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final dayIndex = ((weeklyStreak - 1) % 7).clamp(0, 6);
    final reward = weeklyRewards[dayIndex];
    final multiplier = doubleReward ? 2 : 1;

    coins += reward.coins * multiplier;
    hammers += reward.hammers * multiplier;
    bombs += reward.bombs * multiplier;
    shuffles += reward.shuffles * multiplier;

    _lastDailyBonusDate = today;
    weeklyStreak = (weeklyStreak % 7) + 1;

    _preferences?.setString(_dailyBonusKey, today);
    _persistInt(_weeklyStreakKey, weeklyStreak);
    _persistInt(_coinsKey, coins);
    _persistInt(_hammersKey, hammers);
    _persistInt(_bombsKey, bombs);
    _persistInt(_shufflesKey, shuffles);

    _play(SoundCue.reward);
    notifyListeners();
    return true;
  }

  void claimMysteryAdGift() {
    coins += 60;
    final powerUpRoll = _random.nextInt(3);
    if (powerUpRoll == 0) {
      hammers += 1;
      _persistInt(_hammersKey, hammers);
    } else if (powerUpRoll == 1) {
      bombs += 1;
      _persistInt(_bombsKey, bombs);
    } else {
      shuffles += 1;
      _persistInt(_shufflesKey, shuffles);
    }
    _persistInt(_coinsKey, coins);
    _play(SoundCue.reward);
    notifyListeners();
  }

  static Future<GameController> load() async {
    final prefs = await SharedPreferences.getInstance();
    final controller = GameController(preferences: prefs);
    controller.bestScore = prefs.getInt(_bestKey) ?? 0;
    controller.coins = prefs.getInt(_coinsKey) ?? 0;
    controller.hammers = prefs.getInt(_hammersKey) ?? 2;
    controller.bombs = prefs.getInt(_bombsKey) ?? 1;
    controller.shuffles = prefs.getInt(_shufflesKey) ?? 2;
    controller.gamesPlayed = prefs.getInt(_gamesKey) ?? 0;
    controller.bestCombo = prefs.getInt(_bestComboKey) ?? 0;
    controller.longestRunPieces = prefs.getInt(_longestRunKey) ?? 0;
    controller.totalLinesCleared = prefs.getInt(_totalLinesKey) ?? 0;
    controller.totalPiecesPlaced = prefs.getInt(_totalPiecesKey) ?? 0;
    controller.soundEnabled = prefs.getBool(_soundKey) ?? true;
    controller.vibrationEnabled = prefs.getBool(_vibrationKey) ?? true;
    controller.reduceEffects = prefs.getBool(_effectsKey) ?? false;
    controller._lastDailyBonusDate = prefs.getString(_dailyBonusKey);
    controller.weeklyStreak = prefs.getInt(_weeklyStreakKey) ?? 1;
    controller.tutorialCompleted = prefs.getBool(_tutorialKey) ?? false;
    controller.languageCode = prefs.getString(_languageKey) ?? 'en';
    controller.suppliedAdFormat = AdUnitFormat.fromName(
      prefs.getString(_adFormatKey),
    );
    AdService.instance.setSuppliedUnitFormat(controller.suppliedAdFormat);

    final today = DateTime.now().toIso8601String().substring(0, 10);
    controller._dailyGoalsDate = prefs.getString(_dailyGoalsDateKey);
    if (controller._dailyGoalsDate == today) {
      controller.dailyLinesCleared = prefs.getInt(_dailyLinesKey) ?? 0;
      controller.dailyMaxCombo = prefs.getInt(_dailyComboKey) ?? 0;
      controller.dailyPiecesPlaced = prefs.getInt(_dailyPiecesKey) ?? 0;
      controller.dailyGoalClaimed = [
        prefs.getBool(_dailyClaimed0Key) ?? false,
        prefs.getBool(_dailyClaimed1Key) ?? false,
        prefs.getBool(_dailyClaimed2Key) ?? false,
      ];
    } else {
      controller._ensureDailyGoalsFresh();
    }
    return controller;
  }

  Future<void> startGame() async {
    _ensureDailyGoalsFresh();
    screen = AppScreen.game;
    board = BoardLogic.emptyBoard();
    tray = _generator.deal(board);
    traySlotVersion = [0, 0, 0];
    score = 0;
    combo = 0;
    currentRunPieces = 0;
    _activePieceSlot = -1;
    _gameStartBest = bestScore;
    newBestThisGame = false;
    reviveUsed = false;
    isPaused = false;
    isGameOver = false;
    hammerArmed = false;
    bombArmed = false;
    showInterstitialAfterGameOver = false;
    _emit('start');
    _checkGameOver();
    notifyListeners();
  }

  void goHome() {
    screen = AppScreen.home;
    isPaused = false;
    hammerArmed = false;
    bombArmed = false;
    notifyListeners();
  }

  void openSettings() {
    screen = AppScreen.settings;
    _play(SoundCue.tap);
    notifyListeners();
  }

  void closeSettings() {
    screen = AppScreen.home;
    _play(SoundCue.tap);
    notifyListeners();
  }

  void openStats() {
    screen = AppScreen.stats;
    _play(SoundCue.tap);
    notifyListeners();
  }

  void closeStats() {
    screen = AppScreen.home;
    _play(SoundCue.tap);
    notifyListeners();
  }

  void completeTutorial() {
    tutorialCompleted = true;
    _persistBool(_tutorialKey, true);
    _play(SoundCue.tap);
    notifyListeners();
  }

  void resetTutorial() {
    tutorialCompleted = false;
    _persistBool(_tutorialKey, false);
    notifyListeners();
  }

  void setLanguage(String code) {
    languageCode = code;
    _preferences?.setString(_languageKey, code);
    _play(SoundCue.tap);
    notifyListeners();
  }

  void setSuppliedAdFormat(AdUnitFormat format) {
    suppliedAdFormat = format;
    _preferences?.setString(_adFormatKey, format.name);
    AdService.instance.setSuppliedUnitFormat(format);
    _play(SoundCue.tap);
    notifyListeners();
  }

  void pause() {
    if (screen != AppScreen.game || isGameOver) return;
    isPaused = true;
    notifyListeners();
  }

  void resume() {
    isPaused = false;
    notifyListeners();
  }

  void armHammer() {
    if (screen != AppScreen.game || isPaused || isGameOver) return;
    if (hammers == 0) return;
    hammerArmed = !hammerArmed;
    bombArmed = false;
    notifyListeners();
  }

  void cancelHammer() {
    if (!hammerArmed) return;
    hammerArmed = false;
    notifyListeners();
  }

  void armBomb() {
    if (screen != AppScreen.game || isPaused || isGameOver) return;
    if (bombs == 0) return;
    bombArmed = !bombArmed;
    hammerArmed = false;
    notifyListeners();
  }

  void cancelBomb() {
    if (!bombArmed) return;
    bombArmed = false;
    notifyListeners();
  }

  void tapCell(int row, int col) {
    if (isPaused || isGameOver) return;

    // 1. Bomb Power-up (3x3 area blast)
    if (bombArmed) {
      final cleared = <Point<int>>{};
      final colorMap = <Point<int>, int>{};
      for (var r = max(0, row - 1); r <= min(7, row + 1); r++) {
        for (var c = max(0, col - 1); c <= min(7, col + 1); c++) {
          if (board[r][c] != null) {
            cleared.add(Point(r, c));
            colorMap[Point(r, c)] = board[r][c]!;
          }
        }
      }
      if (cleared.isEmpty) return;
      board = BoardLogic.clear(board, cleared);
      bombs--;
      bombArmed = false;
      final points = cleared.length * 3;
      score += points;
      _updateBest();
      _play(SoundCue.bomb);
      _persistInt(_bombsKey, bombs);
      _emit('bomb', cells: cleared, colorByCell: colorMap, points: points);
      _checkGameOver();
      notifyListeners();
      return;
    }

    // 2. Hammer Power-up (single-cell smash)
    if (hammerArmed) {
      if (board[row][col] == null) return;
      final color = board[row][col]!;
      board = board.map((line) => List<int?>.of(line)).toList();
      board[row][col] = null;
      hammers--;
      hammerArmed = false;
      _play(SoundCue.hammer);
      _persistInt(_hammersKey, hammers);
      _emit(
        'hammer',
        cells: {Point(row, col)},
        colorByCell: {Point(row, col): color},
      );
      _checkGameOver();
      notifyListeners();
      return;
    }
  }

  bool shuffleTray() {
    if (shuffles <= 0 || isPaused || isGameOver || screen != AppScreen.game) {
      return false;
    }
    shuffles--;
    tray = _generator.deal(board);
    traySlotVersion = [
      traySlotVersion[0] + 1,
      traySlotVersion[1] + 1,
      traySlotVersion[2] + 1,
    ];
    _persistInt(_shufflesKey, shuffles);
    _play(SoundCue.shuffle);
    _checkGameOver();
    notifyListeners();
    return true;
  }

  bool canPlaceTrayPiece(int slot, int row, int col) {
    if (slot < 0 || slot >= tray.length) return false;
    return BoardLogic.canPlace(board, tray[slot], row, col);
  }

  bool placePiece(int slot, int row, int col) {
    if (isPaused ||
        isGameOver ||
        screen != AppScreen.game ||
        !canPlaceTrayPiece(slot, row, col)) {
      _play(SoundCue.invalid);
      notifyListeners();
      return false;
    }
    _ensureDailyGoalsFresh();
    final piece = tray[slot];
    board = BoardLogic.place(board, piece, row, col);
    final placedCells = {
      for (final cell in piece.cells) Point(row + cell.row, col + cell.col),
    };
    final placedColors = {for (final cell in placedCells) cell: piece.color};
    final clear = BoardLogic.findClears(board);
    combo = Scoring.nextCombo(combo, !clear.isEmpty);

    // Update Personal Statistics & Daily Goals
    currentRunPieces++;
    totalPiecesPlaced++;
    dailyPiecesPlaced++;
    _persistInt(_totalPiecesKey, totalPiecesPlaced);
    _persistInt(_dailyPiecesKey, dailyPiecesPlaced);

    if (currentRunPieces > longestRunPieces) {
      longestRunPieces = currentRunPieces;
      _persistInt(_longestRunKey, longestRunPieces);
    }
    if (combo > bestCombo) {
      bestCombo = combo;
      _persistInt(_bestComboKey, bestCombo);
    }
    if (combo > dailyMaxCombo) {
      dailyMaxCombo = combo;
      _persistInt(_dailyComboKey, dailyMaxCombo);
    }

    final clearPoints = clear.isEmpty
        ? 0
        : Scoring.clearPoints(clear.lineCount, combo);
    final placementPoints = piece.cells.length;
    final earned = placementPoints + clearPoints;
    score += earned;
    final colorMap = <Point<int>, int>{};
    if (!clear.isEmpty) {
      totalLinesCleared += clear.lineCount;
      dailyLinesCleared += clear.lineCount;
      _persistInt(_totalLinesKey, totalLinesCleared);
      _persistInt(_dailyLinesKey, dailyLinesCleared);

      coins += clear.lineCount * 5 + Scoring.comboCoins(combo);
      for (final point in clear.cells) {
        colorMap[point] = board[point.x][point.y] ?? piece.color;
      }
      board = BoardLogic.clear(board, clear.cells);
      _play(combo > 1 ? SoundCue.combo : SoundCue.clear);
    } else {
      _play(SoundCue.place);
    }

    // Smooth immediate replacement of the dropped piece slot
    if (tray.length == 3) {
      tray = List<Piece>.of(tray);
      final remaining = [
        for (var i = 0; i < tray.length; i++)
          if (i != slot) tray[i],
      ];
      tray[slot] = _generator.dealOne(board, remaining);
      traySlotVersion = List<int>.of(traySlotVersion);
      traySlotVersion[slot]++;
    } else {
      tray = List<Piece>.of(tray)..removeAt(slot);
      if (tray.isEmpty) {
        tray = _generator.deal(board);
        traySlotVersion = [
          traySlotVersion[0] + 1,
          traySlotVersion[1] + 1,
          traySlotVersion[2] + 1,
        ];
      }
    }

    _activePieceSlot = -1;
    hammerArmed = false;
    bombArmed = false;
    final hadNewBest = newBestThisGame;
    _updateBest();
    final newBestNow = !hadNewBest && newBestThisGame;
    if (clear.isEmpty) {
      _emit(
        newBestNow ? 'newBest' : 'place',
        cells: placedCells,
        colorByCell: placedColors,
        newBest: newBestNow,
      );
    } else {
      _emit(
        'clear',
        cells: clear.cells,
        colorByCell: colorMap,
        points: clearPoints,
        combo: combo,
        lines: clear.lineCount,
        newBest: newBestNow,
      );
    }
    _persistInt(_coinsKey, coins);
    _checkGameOver();
    notifyListeners();
    return true;
  }

  void invalidDrop() {
    _play(SoundCue.invalid);
    notifyListeners();
  }

  void selectPieceSlot(int slot) {
    if (slot < 0 || slot >= tray.length || isPaused || isGameOver) return;
    _activePieceSlot = slot;
  }

  void clearSelectedPiece() {
    _activePieceSlot = -1;
  }

  bool buyHammer() {
    if (coins < hammerPrice || isPaused || isGameOver) return false;
    coins -= hammerPrice;
    hammers++;
    _persistInt(_coinsKey, coins);
    _persistInt(_hammersKey, hammers);
    _play(SoundCue.reward);
    notifyListeners();
    return true;
  }

  void grantRewardedHammer() {
    hammers += hammerReward;
    _persistInt(_hammersKey, hammers);
    _play(SoundCue.reward);
    notifyListeners();
  }

  bool buyBomb() {
    if (coins < bombPrice || isPaused || isGameOver) return false;
    coins -= bombPrice;
    bombs++;
    _persistInt(_coinsKey, coins);
    _persistInt(_bombsKey, bombs);
    _play(SoundCue.reward);
    notifyListeners();
    return true;
  }

  void grantRewardedBomb() {
    bombs += bombReward;
    _persistInt(_bombsKey, bombs);
    _play(SoundCue.reward);
    notifyListeners();
  }

  bool buyShuffle() {
    if (coins < shufflePrice || isPaused || isGameOver) return false;
    coins -= shufflePrice;
    shuffles++;
    _persistInt(_coinsKey, coins);
    _persistInt(_shufflesKey, shuffles);
    _play(SoundCue.reward);
    notifyListeners();
    return true;
  }

  void grantRewardedShuffle() {
    shuffles += shuffleReward;
    _persistInt(_shufflesKey, shuffles);
    _play(SoundCue.reward);
    notifyListeners();
  }

  bool revive() {
    if (!isGameOver || reviveUsed) return false;
    final rows = List.generate(
      8,
      (r) => board[r].where((cell) => cell != null).length,
    );
    final columns = List.generate(
      8,
      (c) => List.generate(
        8,
        (r) => board[r][c],
      ).where((cell) => cell != null).length,
    );
    final maxRow = rows.reduce(max);
    final maxColumn = columns.reduce(max);
    final cells = <Point<int>>{};
    if (maxRow > 4 || maxColumn > 4) {
      final row = rows.indexOf(maxRow);
      final column = columns.indexOf(maxColumn);
      for (var i = 0; i < 8; i++) {
        if (board[row][i] != null) cells.add(Point(row, i));
        if (board[i][column] != null) cells.add(Point(i, column));
      }
    } else {
      final filled = <Point<int>>[];
      for (var r = 0; r < 8; r++) {
        for (var c = 0; c < 8; c++) {
          if (board[r][c] != null) filled.add(Point(r, c));
        }
      }
      filled.shuffle(_random);
      cells.addAll(filled.take(8));
    }
    final colorMap = {
      for (final point in cells) point: board[point.x][point.y] ?? 0,
    };
    board = BoardLogic.clear(board, cells);
    reviveUsed = true;
    isGameOver = false;
    isPaused = false;
    hammerArmed = false;
    bombArmed = false;
    screen = AppScreen.game;
    combo = 0;
    if (!BoardLogic.hasAnyMove(board, tray)) tray = _generator.deal(board);
    _play(SoundCue.revive);
    _emit('revive', cells: cells, colorByCell: colorMap);
    _checkGameOver();
    notifyListeners();
    return true;
  }

  void setSound(bool value) {
    soundEnabled = value;
    _persistBool(_soundKey, value);
    notifyListeners();
  }

  void setVibration(bool value) {
    vibrationEnabled = value;
    _persistBool(_vibrationKey, value);
    notifyListeners();
  }

  void setReduceEffects(bool value) {
    reduceEffects = value;
    _persistBool(_effectsKey, value);
    notifyListeners();
  }

  Future<void> resetBest() async {
    bestScore = 0;
    await _preferences?.remove(_bestKey);
    notifyListeners();
  }

  void markInterstitialShown() {
    lastInterstitialAt = DateTime.now();
    _pendingInterstitial = false;
    showInterstitialAfterGameOver = false;
  }

  void _updateBest() {
    if (score <= bestScore) return;
    if (_gameStartBest > 0 && !newBestThisGame) {
      newBestThisGame = true;
      _play(SoundCue.newBest);
    }
    bestScore = score;
    _persistInt(_bestKey, bestScore);
  }

  void _checkGameOver() {
    if (BoardLogic.hasAnyMove(board, tray)) return;
    isGameOver = true;
    isPaused = false;
    screen = AppScreen.gameOver;
    gamesPlayed++;
    _persistInt(_gamesKey, gamesPlayed);
    final last = lastInterstitialAt;
    final scheduled = gamesPlayed.isEven || _pendingInterstitial;
    final timeGatePassed =
        last == null || DateTime.now().difference(last).inSeconds >= 30;
    showInterstitialAfterGameOver = scheduled && timeGatePassed;
    if (scheduled && !timeGatePassed) _pendingInterstitial = true;
    _play(SoundCue.gameOver);
    notifyListeners();
  }

  void _emit(
    String kind, {
    Set<Point<int>> cells = const {},
    Map<Point<int>, int> colorByCell = const {},
    int points = 0,
    int combo = 0,
    int lines = 0,
    bool newBest = false,
  }) {
    effect = GameEffect(
      id: ++_effectId,
      kind: kind,
      cells: cells,
      colorByCell: colorByCell,
      points: points,
      combo: combo,
      lines: lines,
      newBest: newBest,
    );
  }

  void _play(SoundCue cue) {
    soundCue = cue;
    _soundId++;
  }

  void _persistInt(String key, int value) => _preferences?.setInt(key, value);
  void _persistBool(String key, bool value) =>
      _preferences?.setBool(key, value);
}
