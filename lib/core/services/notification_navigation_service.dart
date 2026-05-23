import 'package:get/get.dart';

// Queues a navigation intent that fires AFTER auth check completes.
// Needed for cold-start deep links: AuthMiddleware runs before the app is
// ready to navigate, so we buffer the intent and drain it from TaskListScreen.
class NotificationNavigationService {
  static String? _pendingRoute;
  static Map<String, dynamic>? _pendingArguments;

  static void queue(String route, {Map<String, dynamic>? arguments}) {
    _pendingRoute = route;
    _pendingArguments = arguments;
  }

  static void processPending() {
    if (_pendingRoute == null) return;
    final route = _pendingRoute!;
    final args = _pendingArguments;
    _pendingRoute = null;
    _pendingArguments = null;
    Get.toNamed(route, arguments: args);
  }

  static bool get hasPending => _pendingRoute != null;
}
