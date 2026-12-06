/// Centralized strings, labels, and placeholders for DALOY.
class AppStrings {
  AppStrings._();

  // --- App Branding ---
  static const String appName = 'DALOY';
  static const String appTagline = 'Disaster-Aware Location and Open-Road Yielding System';
  static const String appVersion = 'v1.0.0';

  // --- Academic Research Documentation ---
  static const String researchTitle =
      'DALOY (Disaster-Aware Location and Open-Road Yielding System)';
  static const String researchAcronym = 'DALOY';
  static const String researchPurpose =
      'DALOY (Disaster-Aware Location and Open-Road Yielding System) helps you know which flooded roads in Balanga City are safe to travel. Water level sensors on flood-prone roads send live readings to the app, which shows each road\'s status as Safe, Caution, or Not Passable. You can compare roads at a glance and pick the safest route before you go.';
  
  static const String researchBackground =
      'Flooding is a common problem in Balanga City, Bataan, especially in areas like Sibacan. When roads flood, it\'s hard to tell which ones are still safe to pass, and most flood alerts only show water levels or send SMS messages without saying what that means for travel.\n\nDALOY (Disaster-Aware Location and Open-Road Yielding System) was made to solve this. Water level sensors placed on flood-prone roads send live readings to the app, which turns them into a clear status: Safe, Caution, or Not Passable. Because it covers several roads at once, you can compare them and choose the safest route before you travel.';

  static const String researchScope =
      '• Monitored Corridors: Initial deployment covering selected vulnerable bridges and road crossings.\n'
      '• Telemetry Pipeline: Ultrasonic/Submersible water sensor -> ESP32 Microcontroller -> Wi-Fi -> Firebase Realtime Database -> DALOY Mobile Client.\n'
      '• Passability Scope: Categorized for light vehicles (sedans, motorcycles) vs heavy vehicles (buses, trucks). Official civil road closure authority remains with local government agencies.';

  static const String researchTeam =
      '• Research Team:\n'
      '  - Navarro, Sofia Gavreel L.\n'
      '  - Panganiban, Anica Morell P.\n'
      '  - Servera, Charmelle B.\n\n'
      '• Development Team:\n'
      '  - Santeno, Josh Ryle R.\n'
      '  - Tulio, Wren Daniel C.\n'
      '  - Buenaventura, Kherbin Clloyde B.';


  static const String researchAdviser = 'Dela Cruz, Mary Vi';
  static const String researchInstitution = 'Balanga City National Science High School';

  // --- Navigation Labels ---
  static const String navMap = 'Map';
  static const String navMonitoring = 'Monitoring';
  static const String navHistory = 'History';
  static const String navSettings = 'Settings';
  static const String navAbout = 'About DALOY';

  // --- Search ---
  static const String searchPlaceholder = 'Search...';
  static const String searchSummaryTotal = 'Monitored';
  static const String searchSummarySafe = 'Safe';
  static const String searchSummaryCaution = 'Caution';
  static const String searchSummaryImpassable = 'Impassable';
  static const String searchSummaryStale = 'Stale';
  static const String searchEmptySubtitle =
      'DALOY currently monitors 3 sensor crossings.';
  static const String searchEmptyButton = 'Clear Search';

  static String searchEmptyTitle(String query) {
    return 'No monitored road matches \'$query\'.';
  }

  // --- Road Conditions ---
  static const String conditionSafe = 'Safe';
  static const String conditionSafeDesc = 'Passable to all vehicles';
  
  static const String conditionCaution = 'Caution';
  static const String conditionCautionDesc = 'Passable to heavy vehicles only';
  
  static const String conditionNotPassable = 'Not Passable';
  static const String conditionNotPassableDesc = 'Impassable to all vehicles';
  static const String conditionUnavailableDesc =
      'Passability cannot be determined';

  // --- Data availability ---
  static const String noReadingYet = 'No reading yet';
  static const String noReadingsYet = 'No readings yet';
  static const String locationNotSurveyed = 'Location not surveyed';
  static const String noSurveyedLocations =
      'No surveyed monitoring locations yet';
  static const String thresholdsUnvalidated = 'Unofficial thresholds';
  static const String unvalidatedThresholdsNote =
      'Passability uses threshold values that are not officially validated.';
  static const String locationDetailsUnconfirmed =
      'Location details not confirmed';
  static const String offlineShowingCachedData =
      'Offline — showing saved data';

  // --- Freshness & Safety Warnings ---
  static const String freshnessCurrent = 'Current';
  static const String freshnessStale = 'Stale';
  static const String freshnessUnavailable = 'Unavailable';
  static const String staleNotice =
      'Updated {time} ago. Conditions may have changed.';
  static const String waterLevelUnavailable = '-- cm';

  // --- Actions ---
  static const String actionViewOnMap = 'View on live map';
  static const String actionViewHistory = 'View Historical Readings';
  static const String actionRecenter = 'Recenter to all stations';
}
