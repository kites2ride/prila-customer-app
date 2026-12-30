sealed class AppFailure {
  const AppFailure(this.message, {this.code});
  final String message;
  final String? code;
}

class NetworkFailure extends AppFailure {
  const NetworkFailure([super.message = 'Network error', String? code]) : super(code: code);
}

class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure([super.message = 'Please sign in again']) : super(code: 'UNAUTHORIZED');
}

class ServerFailure extends AppFailure {
  const ServerFailure(super.message, {super.code, this.details});

  /// The envelope's `error.details` (e.g. `ACCOUNT_DELETED` → `canRequestRestore`, `supportEmail`).
  final Map<String, dynamic>? details;
}

class UnknownFailure extends AppFailure {
  const UnknownFailure([super.message = 'Something went wrong']);
}

/// HTTP 429: the server (or its rate limiter) wants the caller to wait. [retryAfter] comes from the
/// `Retry-After` header when present.
class RateLimitFailure extends AppFailure {
  const RateLimitFailure(super.message, {super.code, this.retryAfter});
  final Duration? retryAfter;
}
