import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/utils/postgrest_user_message_key.dart';

/// Runs [operation] and turns any error into an [AppException] that keeps the
/// original stack trace.
///
/// [customErrorHandler] may map an error to its own [AppException] (null keeps
/// the generic one): it is thrown here with the stack trace of the error, so
/// Sentry shows where the operation failed, not the handler.
Future<T> executeSafely<T>(
  Future<T> Function() operation, {
  required String errorMessage,
  AppException? Function(Exception error)? customErrorHandler,
}) async {
  try {
    return await operation();
  } on AppException {
    rethrow;
  } on PostgrestException catch (e, stackTrace) {
    _throwCustomError(customErrorHandler, e, stackTrace);

    final statusCode = e.code != null ? int.tryParse(e.code.toString()) : 500;
    Error.throwWithStackTrace(
      AppException(
        statusCode: statusCode ?? 500,
        message: e.message,
        userMessageKey: userMessageKeyForPostgrestException(e),
        cause: e,
      ),
      stackTrace,
    );
  } on StorageException catch (e, stackTrace) {
    _throwCustomError(customErrorHandler, e, stackTrace);

    Error.throwWithStackTrace(
      AppException(
        statusCode: int.tryParse(e.statusCode ?? '500') ?? 500,
        message: e.message,
        cause: e,
      ),
      stackTrace,
    );
  } catch (e, stackTrace) {
    if (e is Exception) {
      _throwCustomError(customErrorHandler, e, stackTrace);
    }

    Error.throwWithStackTrace(
      AppException(statusCode: 500, message: errorMessage, cause: e),
      stackTrace,
    );
  }
}

void _throwCustomError(
  AppException? Function(Exception error)? customErrorHandler,
  Exception error,
  StackTrace stackTrace,
) {
  final appException = customErrorHandler?.call(error);
  if (appException != null) {
    Error.throwWithStackTrace(appException, stackTrace);
  }
}
