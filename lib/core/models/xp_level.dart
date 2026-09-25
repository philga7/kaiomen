/// XP level tiers for the gamified reading experience.
enum XpLevel {
  /// 0–499 XP.
  seeker,

  /// 500–1,499 XP.
  sojourner,

  /// 1,500–3,999 XP.
  pilgrim,

  /// 4,000–9,999 XP.
  disciple,

  /// 10,000+ XP.
  servant,
}

/// Human‑friendly display labels for [XpLevel] values.
extension XpLevelLabel on XpLevel {
  /// Title‑cased label used in UI.
  String get displayName {
    switch (this) {
      case XpLevel.seeker:
        return 'Seeker';
      case XpLevel.sojourner:
        return 'Sojourner';
      case XpLevel.pilgrim:
        return 'Pilgrim';
      case XpLevel.disciple:
        return 'Disciple';
      case XpLevel.servant:
        return 'Servant';
    }
  }
}

