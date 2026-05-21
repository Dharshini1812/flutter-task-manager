import 'dart:async';
import 'package:dio/dio.dart';
import 'package:get/get.dart' as get_x;
import '../../features/auth/auth_controller.dart';
import '../../core/services/secure_storage_service.dart';

class AuthInterceptor extends Interceptor {
  final SecureStorageService _storageService;
  AuthInterceptor(this._storageService);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await _storageService.getToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    options.headers['X-Request-Timestamp'] = DateTime.now().millisecondsSinceEpoch.toString();
    return handler.next(options);
  }

  static Completer<void>? _refreshCompleter;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
      final authController = get_x.Get.find<AuthController>();
      
      if (_refreshCompleter == null || _refreshCompleter!.isCompleted) {
        _refreshCompleter = Completer<void>();
        try {
          await authController.refreshAuthToken();
          _refreshCompleter!.complete();
        } catch (e) {
          _refreshCompleter!.completeError(e);
          return handler.next(err);
        }
      } else {
        // Wait for the ongoing refresh
        await _refreshCompleter!.future.catchError((_) {});
      }

      // Retry the original request with new token
      try {
        final token = await _storageService.getToken();
        final options = err.requestOptions;
        options.headers['Authorization'] = 'Bearer $token';
        
        final response = await Dio().fetch(options);
        return handler.resolve(response);
      } catch (e) {
        return handler.next(err);
      }
    }
    
    return handler.next(err);
  }
}
