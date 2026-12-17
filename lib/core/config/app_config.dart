class AppConfig {
  static const String appName = 'Orbit Contacts';
  static const String tagline = 'Your people, always in sync.';
  static const String apiBaseUrl = 'https://dummyjson.com';
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 12);
  static const Duration sendTimeout = Duration(seconds: 12);
  static const int pageSize = 20;
  static const Duration searchDebounce = Duration(milliseconds: 350);
  static const Duration syncBaseBackoff = Duration(seconds: 2);
  static const Duration syncMaxBackoff = Duration(seconds: 60);
  static const int syncFailureThreshold = 2;
  static const int syncMaxAttempts = 4;
  static const String databaseName = 'orbit_contacts';
}
