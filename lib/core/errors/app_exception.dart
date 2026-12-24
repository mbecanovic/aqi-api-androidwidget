enum AppErrorType {
  missingToken,
  invalidToken,
  stationNotFound,
  networkUnavailable,
  timeout,
  httpError,
  apiError,
  invalidResponse,
  unknown,
}

/// Centralized application exception with localized Serbian error messages.
/// Never includes sensitive credentials such as API tokens.
class AppException implements Exception {
  const AppException({
    required this.type,
    required this.message,
    this.statusCode,
  });

  final AppErrorType type;
  final String message;
  final int? statusCode;

  factory AppException.missingToken() => const AppException(
    type: AppErrorType.missingToken,
    message: 'WAQI API token nije podešen. Unesite token u podešavanjima.',
  );

  factory AppException.invalidToken() => const AppException(
    type: AppErrorType.invalidToken,
    message: 'WAQI API token nije validan ili je istekao. Proverite token u podešavanjima.',
  );

  factory AppException.stationNotFound() => const AppException(
    type: AppErrorType.stationNotFound,
    message: 'Tražena merna stanica nije pronađena ili nema aktivna merenja.',
  );

  factory AppException.networkUnavailable() => const AppException(
    type: AppErrorType.networkUnavailable,
    message: 'Nema internet konekcije. Prikazuju se poslednji sačuvani podaci.',
  );

  factory AppException.timeout() => const AppException(
    type: AppErrorType.timeout,
    message:
        'Zahtev je istekao. Proverite internet konekciju i pokušajte ponovo.',
  );

  factory AppException.httpError(int? code) => AppException(
    type: AppErrorType.httpError,
    statusCode: code,
    message: code != null
        ? 'Greška servera (HTTP $code). Pokušajte ponovo kasnije.'
        : 'Greška u komunikaciji sa serverom.',
  );

  factory AppException.apiError(String? rawMessage) {
    final normalized = (rawMessage ?? '').toLowerCase();
    if (normalized.contains('invalid key') ||
        normalized.contains('invalid token') ||
        normalized.contains('quota')) {
      return AppException.invalidToken();
    }
    if (normalized.contains('unknown station') ||
        normalized.contains('not found')) {
      return AppException.stationNotFound();
    }
    return AppException(
      type: AppErrorType.apiError,
      message: rawMessage != null && rawMessage.trim().isNotEmpty
          ? 'API greška: $rawMessage'
          : 'WAQI servis je vratio grešku.',
    );
  }

  factory AppException.invalidResponse() => const AppException(
    type: AppErrorType.invalidResponse,
    message: 'Neočekivan format odgovora sa WAQI servera.',
  );

  @override
  String toString() => 'AppException($type, statusCode: $statusCode): $message';
}
