abstract class Failure {
  final String message;
  Failure(this.message);
}

class NetworkFailure extends Failure {
  NetworkFailure([super.message = 'No Internet Connection']);
}

class ServerFailure extends Failure {
  ServerFailure([super.message = 'Server Error']);
}

class UnauthorizedFailure extends Failure {
  UnauthorizedFailure([super.message = 'Unauthorized']);
}

class ParseFailure extends Failure {
  ParseFailure([super.message = 'Data Parsing Error']);
}
