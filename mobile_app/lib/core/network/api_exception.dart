import 'package:dio/dio.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.holderName});

  final String message;
  final int? statusCode;
  final String? holderName;

  factory ApiException.fromDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return const ApiException(
          'Cannot reach the server. Check your connection and server URL.',
        );
      case DioExceptionType.badCertificate:
        return const ApiException('Secure connection failed.');
      case DioExceptionType.cancel:
        return const ApiException('Request was cancelled.');
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        final data = error.response?.data;
        final detail = data is Map ? data['detail']?.toString() : null;

        if (status == 400) {
          return ApiException(detail ?? 'Invalid request. Please check your input.', statusCode: status);
        }
        if (status == 401) {
          return ApiException(detail ?? 'Wrong email or password.', statusCode: status);
        }
        if (status == 404) {
          return ApiException(detail ?? 'Requested resource was not found.', statusCode: status);
        }
        if (status == 409) {
          return ApiException(detail ?? 'Robot is offline.', statusCode: status);
        }
        if (status == 423) {
          final holder = data is Map ? data['holder_name']?.toString() : null;
          final msg = (holder != null && holder.isNotEmpty)
              ? '$holder is controlling this robot'
              : (detail ?? 'Another user is controlling this robot.');
          return ApiException(msg, statusCode: status, holderName: holder);
        }
        if (status == 429) {
          return ApiException(detail ?? 'Too many commands. Please wait a moment.', statusCode: status);
        }
        if (status != null && status >= 500) {
          return ApiException('Server error. Please try again later.', statusCode: status);
        }
        return ApiException(detail ?? 'Request failed ($status).', statusCode: status);
      case DioExceptionType.unknown:
      default:
        return const ApiException(
          'Cannot reach the server. Check your connection and server URL.',
        );
    }
  }

  @override
  String toString() => message;

  static String friendlyMessage(Object error) {
    if (error is ApiException) return error.message;
    return 'Something went wrong. Please try again.';
  }
}
