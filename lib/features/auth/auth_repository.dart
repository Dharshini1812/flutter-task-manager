import 'package:dartz/dartz.dart';
import '../../core/network/failures.dart';
import 'models/user_model.dart';

abstract class AuthRepository {
  Future<Either<Failure, UserModel>> login(String email, String password);
  Future<Either<Failure, UserModel>> refreshToken(String oldToken);
}

class AuthRepositoryImpl implements AuthRepository {
  @override
  Future<Either<Failure, UserModel>> login(String email, String password) async {
    await Future.delayed(const Duration(seconds: 1));
    if (email == 'test@example.com' && password == 'password123') {
      return Right(UserModel(
        id: '1',
        email: email,
        token: 'mock_token_${DateTime.now().millisecondsSinceEpoch}',
        tokenExpiry: DateTime.now().add(const Duration(hours: 2)),
      ));
    }
    return Left(ServerFailure('Invalid email or password'));
  }

  @override
  Future<Either<Failure, UserModel>> refreshToken(String oldToken) async {
    await Future.delayed(const Duration(seconds: 1));
    return Right(UserModel(
      id: '1',
      email: 'test@example.com',
      token: 'mock_token_refreshed_${DateTime.now().millisecondsSinceEpoch}',
      tokenExpiry: DateTime.now().add(const Duration(hours: 2)),
    ));
  }
}
