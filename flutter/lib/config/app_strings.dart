/// Centralized strings, labels, and placeholders for DALOY.
class AppStrings {
  AppStrings._();

  // --- App Branding ---
  static const String appName = 'DALOY';
  static const String appTagline = 'Flood Monitoring & Road Passability';
  static const String appVersion = 'v1.0.0+1';

  // --- Academic Research Documentation ---
  static const String researchTitle =
      'Development of a Sensor-Based Flood Monitoring App and Road Passability Advisory System';
  static const String researchAcronym = 'DALOY';
  static const String researchPurpose =
      'DALOY is a real-time civic-tech advisory platform engineered to monitor water levels across critical road crossings and provide immediate, vehicle-specific road passability advisories during flood events.';
  
  static const String researchBackground =
      'Flooding frequently impacts transportation corridors, stranding motorists and endangering commuters. By integrating Internet-of-Things (IoT) water-level sensors with a public mobile advisory system, DALOY bridges the gap between raw hydrological telemetry and actionable transit decisions.';

  static const String researchScope =
      '• Monitored Corridors: Initial deployment covering selected vulnerable bridges and road crossings.\n'
      '• Telemetry Pipeline: Ultrasonic/Submersible water sensor -> ESP32 Microcontroller -> Wi-Fi -> Firebase Realtime Database -> DALOY Mobile Client.\n'
      '• Passability Scope: Categorized for light vehicles (sedans, motorcycles) vs heavy vehicles (buses, trucks). Official civil road closure authority remains with local government agencies.';

  static const String researchTeam =
      '• Lead Researchers & Developers:\n'
      '  - [Developer / Researcher 1 Name]\n'
      '  - [Developer / Researcher 2 Name]\n'
      '  - [Developer / Researcher 3 Name]';

  static const String researchAdviser = '[Adviser Name, Title / Credentials]';
  static const String researchInstitution = '[Department / College / University Name]';

  // --- Navigation Labels ---
  static const String navMap = 'Map';
  static const String navMonitoring = 'Monitoring';
  static const String navHistory = 'History';
  static const String navSettings = 'Settings';
  static const String navAbout = 'About DALOY';

  // --- Search ---
  static const String searchPlaceholder = 'Search monitored roads...';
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
