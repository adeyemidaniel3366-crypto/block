/// Lightweight, zero-dependency multi-language localization for Block Dash.
enum AppLanguage {
  en('en', 'English', '🇺🇸'),
  es('es', 'Español', '🇪🇸'),
  fr('fr', 'Français', '🇫🇷'),
  de('de', 'Deutsch', '🇩🇪');

  const AppLanguage(this.code, this.displayName, this.flag);
  final String code;
  final String displayName;
  final String flag;

  static AppLanguage fromCode(String? code) {
    for (final lang in AppLanguage.values) {
      if (lang.code == code) return lang;
    }
    return AppLanguage.en;
  }
}

class AppStrings {
  const AppStrings(this.language);
  final AppLanguage language;

  static AppStrings of(String? code) => AppStrings(AppLanguage.fromCode(code));

  String get bestScore => switch (language) {
    AppLanguage.en => 'BEST SCORE',
    AppLanguage.es => 'MEJOR PUNTAJE',
    AppLanguage.fr => 'MEILLEUR SCORE',
    AppLanguage.de => 'BESTWERT',
  };

  String get coins => switch (language) {
    AppLanguage.en => 'COINS',
    AppLanguage.es => 'MONEDAS',
    AppLanguage.fr => 'PIÈCES',
    AppLanguage.de => 'MÜNZEN',
  };

  String get hammers => switch (language) {
    AppLanguage.en => 'HAMMERS',
    AppLanguage.es => 'MARTILLOS',
    AppLanguage.fr => 'MARTEAUX',
    AppLanguage.de => 'HÄMMER',
  };

  String get dailyBonusAvailable => switch (language) {
    AppLanguage.en => 'Daily Bonus Available!',
    AppLanguage.es => '¡Bono Diario Disponible!',
    AppLanguage.fr => 'Bonus Quotidien Dispo !',
    AppLanguage.de => 'Täglicher Bonus Verfügbar!',
  };

  String get dailyBonusClaimed => switch (language) {
    AppLanguage.en => 'Daily Bonus Claimed!',
    AppLanguage.es => '¡Bono Diario Reclamado!',
    AppLanguage.fr => 'Bonus Quotidien Réclamé !',
    AppLanguage.de => 'Täglicher Bonus Eingelöst!',
  };

  String get settings => switch (language) {
    AppLanguage.en => 'SETTINGS',
    AppLanguage.es => 'AJUSTES',
    AppLanguage.fr => 'PARAMÈTRES',
    AppLanguage.de => 'EINSTELLUNGEN',
  };

  String get statsTitle => switch (language) {
    AppLanguage.en => 'PERSONAL STATISTICS',
    AppLanguage.es => 'ESTADÍSTICAS PERSONALES',
    AppLanguage.fr => 'STATISTIQUES PERSONNELLES',
    AppLanguage.de => 'PERSÖNLICHE STATISTIK',
  };

  String get dailyGoalsTitle => switch (language) {
    AppLanguage.en => 'DAILY GOALS',
    AppLanguage.es => 'METAS DIARIAS',
    AppLanguage.fr => 'OBJECTIFS DU JOUR',
    AppLanguage.de => 'TAGESZIELE',
  };

  String get tutorialTitle => switch (language) {
    AppLanguage.en => 'HOW TO PLAY',
    AppLanguage.es => 'CÓMO JUGAR',
    AppLanguage.fr => 'COMMENT JOUER',
    AppLanguage.de => 'SPIELANLEITUNG',
  };

  String get languageLabel => switch (language) {
    AppLanguage.en => 'Language',
    AppLanguage.es => 'Idioma',
    AppLanguage.fr => 'Langue',
    AppLanguage.de => 'Sprache',
  };

  String get rewardedAdsGuideTitle => switch (language) {
    AppLanguage.en => 'About Optional Rewarded Ads',
    AppLanguage.es => 'Sobre los Anuncios con Recompensa',
    AppLanguage.fr => 'À propos des Publicités Récompensées',
    AppLanguage.de => 'Über Optionale Belohnungs-Werbung',
  };

  String get rewardedAdsGuideBody => switch (language) {
    AppLanguage.en => 'Rewarded ads are 100% optional. Choosing to watch a short video ad can grant a free Hammer, Bomb, Shuffle, 2× Daily Login Bonus, or a one-time Revive when no moves remain. Rewards are only granted when the ad finishes.',
    AppLanguage.es => 'Los anuncios con recompensa son 100% opcionales. Ver un video corto te otorga gratis un Martillo, Bomba, Barajar, Bono Diario 2× o Revivir una vez. Las recompensas solo se entregan al completar el anuncio.',
    AppLanguage.fr => 'Les publicités récompensées sont 100% facultatives. Regarder une courte vidéo permet d\'obtenir gratuitement un Marteau, une Bombe, un Mélange, un Bonus 2× ou une Résurrection.',
    AppLanguage.de => 'Belohnungs-Videos sind zu 100% freiwillig. Ein kurzes Video schenkt dir kostenlos einen Hammer, eine Bombe, Mischen, 2× Tagesbonus oder ein Wiederbeleben.',
  };

  String get bestCombo => switch (language) {
    AppLanguage.en => 'Best Combo',
    AppLanguage.es => 'Mejor Combo',
    AppLanguage.fr => 'Meilleur Combo',
    AppLanguage.de => 'Beste Kombo',
  };

  String get longestRun => switch (language) {
    AppLanguage.en => 'Longest Run (Pieces)',
    AppLanguage.es => 'Racha Más Larga (Piezas)',
    AppLanguage.fr => 'Plus Longue Série (Pièces)',
    AppLanguage.de => 'Längster Lauf (Teile)',
  };

  String get linesCleared => switch (language) {
    AppLanguage.en => 'Total Lines Cleared',
    AppLanguage.es => 'Líneas Completadas',
    AppLanguage.fr => 'Lignes Éliminées',
    AppLanguage.de => 'Gelöschte Reihen',
  };

  String get gamesPlayed => switch (language) {
    AppLanguage.en => 'Games Played',
    AppLanguage.es => 'Partidas Jugadas',
    AppLanguage.fr => 'Parties Jouées',
    AppLanguage.de => 'Gespielte Runden',
  };
}
