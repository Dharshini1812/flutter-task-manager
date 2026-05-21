import 'dart:async';
import 'package:dartz/dartz.dart';
import 'models/user_model.dart';

abstract class AuthRepository {
  Future<Either<String, UserModel>> login(String email, String password);
  Future<Either<String, UserModel>> refreshToken(String oldToken);
}

class AuthRepositoryImpl implements AuthRepository {
  @override
  Future<Either<String, UserModel>> login(String email, String password) async {
    // Mocking an API call
    await Future.delayed(const Duration(seconds: 1));
    
    if (email == 'test@example.com' && password == 'password123') {
      final user = UserModel(
        id: '1',
        email: email,
        token: 'mock_token_${DateTime.now().millisecondsSinceEpoch}',
        tokenExpiry: DateTime.now().add(const Duration(hours: 2)),
      );
      return Right(user);
    } else {
      return const Left('Invalid email or password');
    }
  }

  @override
  Future<Either<String, UserModel>> refreshToken(String oldToken) async {
    // Mocking a refresh token call
    await Future.delayed(const Duration(seconds: 1));
    
    final user = UserModel(
      id: '1',
      email: 'test@example.com',
      token: 'mock_token_refreshed_${DateTime.now().millisecondsSinceEpoch}',
      tokenExpiry: DateTime.now().add(const Duration(hours: 2)),
    );
    return Right(user);
  }
}
