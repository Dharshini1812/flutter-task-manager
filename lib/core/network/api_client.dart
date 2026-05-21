import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dartz/dartz.dart';
import '../constants/constants.dart';
import 'auth_interceptor.dart';
import 'failures.dart';
import '../services/secure_storage_service.dart';

class ApiClient {
  final Dio _dio;

  ApiClient(SecureStorageService storageService)
      : _dio = Dio(BaseOptions(
          baseUrl: AppConstants.baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        )) {
    _dio.interceptors.add(AuthInterceptor(storageService));
    _dio.interceptors.add(LogInterceptor(responseBody: true, requestBody: true));
  }

  Future<Either<Failure, T>> request<T>(
    Future<Response<T>> Function(Dio dio) call, {
    int maxRetries = 2,
    Duration retryDelay = const Duration(seconds: 2),
  }) async {
    int attempt = 0;
    while (attempt <= maxRetries) {
      try {
        final response = await call(_dio);
        final data = response.data;
        if (data == null) return Left(ParseFailure('Response data is null'));
        return Right(data);
      } on DioException catch (e) {
        if (e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.connectionTimeout ||
            e.error is SocketException) {
          if (attempt < maxRetries) {
            attempt++;
            await Future.delayed(retryDelay * attempt); // Exponential-ish backoff
            continue;
          }
          return Left(NetworkFailure());
        }

        if (e.response?.statusCode == 401) {
          return Left(UnauthorizedFailure());
        }

        if (e.response != null && e.response!.statusCode! >= 400) {
          return Left(ServerFailure('Server Error: ${e.response?.statusCode}'));
        }

        return Left(ServerFailure(e.message ?? 'Unknown Error'));
      } catch (e) {
        return Left(ParseFailure(e.toString()));
      }
    }
    return Left(NetworkFailure());
  }
}
