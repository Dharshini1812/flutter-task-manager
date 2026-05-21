class AppConstants {
  static const String baseUrl = 'https://jsonplaceholder.typicode.com';
  static const String appName = 'Task Manager';
  static const int syncIntervalMinutes = 15;
  static const int undoDurationSeconds = 5;
  static const int apiTimeoutMs = 10000;
  
  // Hive Boxes
  static const String tasksBox = 'tasks';
  
  // Storage Keys
  static const String tokenKey = 'auth_token';
  static const String userKey = 'user_data';
}
