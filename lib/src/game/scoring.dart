class Scoring {
  const Scoring._();

  static int clearBasePoints(int lineCount) => switch (lineCount) {
    <= 0 => 0,
    1 => 10,
    2 => 30,
    3 => 60,
    4 => 100,
    _ => 150,
  };

  static int nextCombo(int currentCombo, bool cleared) =>
      cleared ? (currentCombo + 1).clamp(1, 10) : 0;

  static int clearPoints(int lineCount, int combo) =>
      clearBasePoints(lineCount) * combo.clamp(1, 5);

  static int comboCoins(int combo) => combo > 1 ? (combo - 1) * 10 : 0;
}
