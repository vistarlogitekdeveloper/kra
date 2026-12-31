import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vistar_app/core/api/api_error.dart';

/// Locks the backend `error.details` → `ApiError.fieldErrors` mapping. The
/// real motivator: a generic "Validation failed" banner gave HR users no way
/// to know which field they got wrong (e.g. `selfRatingDeadline must be on
/// or after endDate`). The details map preserves that hint, and
/// [ApiError.combinedMessage] flattens it for a banner.
void main() {
  group('a 429 says how long to wait', () {
    ApiError refused({Object? seconds, String? header}) {
      final request = RequestOptions(path: '/auth/login');
      return ApiError.fromDioException(DioException(
        requestOptions: request,
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: request,
          statusCode: 429,
          headers: Headers.fromMap({
            if (header != null) 'retry-after': [header],
          }),
          data: <String, dynamic>{
            'success': false,
            'error': <String, dynamic>{
              'code': 'SRV_002',
              'message': 'Too many failed sign-in attempts for this account.',
              if (seconds != null) 'details': {'retryAfterSeconds': seconds},
            },
          },
        ),
      ));
    }

    test('in whole minutes, rounded up', () {
      for (final (seconds, wait) in [
        (840, '14 minutes'),
        (841, '15 minutes'),
        (61, '2 minutes'),
        (60, '1 minute'),
        (1, '1 minute'),
      ]) {
        final error = refused(seconds: seconds);
        expect(error.type, ApiErrorType.rateLimited);
        expect(error.message, 'Too many attempts. Please try again in $wait.');
        expect(error.combinedMessage, error.message);
      }
    });

    test('from the header when the body has none (today\'s server, phones)',
        () {
      expect(refused(header: '300').message,
          'Too many attempts. Please try again in 5 minutes.');
    });

    test('and stays general when nobody says', () {
      const general = 'Too many attempts. Please wait a minute and try again.';
      expect(refused().message, general);
      expect(refused(seconds: 'soon', header: 'later').message, general);
      expect(refused(seconds: 0).message, general);
    });
  });

  group('ApiError.fromDioException — error.details parsing', () {
    test('promotes a field-keyed details map to fieldErrors', () {
      final err = ApiError.fromDioException(_validationException({
        'success': false,
        'error': {
          'code': 'VAL_001',
          'message': 'Validation failed',
          'details': {
            'selfRatingDeadline': [
              'selfRatingDeadline must be on or after endDate',
            ],
            'opsScoringDeadline': [
              'opsScoringDeadline must be on or after managerReviewDeadline',
            ],
          },
        },
      }));

      expect(err.type, ApiErrorType.validation);
      expect(err.fieldErrors.keys,
          containsAll(['selfRatingDeadline', 'opsScoringDeadline']));
      expect(err.fieldErrors['selfRatingDeadline'],
          ['selfRatingDeadline must be on or after endDate']);
    });

    test('combinedMessage flattens field errors for a banner', () {
      final err = ApiError.fromDioException(_validationException({
        'success': false,
        'error': {
          'code': 'VAL_001',
          'message': 'Validation failed',
          'details': {
            'selfRatingDeadline': ['must be on or after endDate'],
          },
        },
      }));

      expect(err.combinedMessage, 'must be on or after endDate');
    });

    test('combinedMessage falls back to message when details is absent', () {
      final err = ApiError.fromDioException(_validationException({
        'success': false,
        'error': {'code': 'VAL_001', 'message': 'Validation failed'},
      }));

      expect(err.fieldErrors, isEmpty);
      expect(err.combinedMessage, err.message);
    });

    test('tolerates a string value instead of a list', () {
      final err = ApiError.fromDioException(_validationException({
        'success': false,
        'error': {
          'code': 'VAL_001',
          'message': 'Validation failed',
          'details': {'name': 'name is required'},
        },
      }));

      expect(err.fieldErrors['name'], ['name is required']);
    });

    test('silently drops a malformed details payload', () {
      final err = ApiError.fromDioException(_validationException({
        'success': false,
        'error': {
          'code': 'VAL_001',
          'message': 'Validation failed',
          'details': 'oops — not a map',
        },
      }));

      expect(err.fieldErrors, isEmpty);
      expect(err.message, isNotEmpty);
    });
  });
}

DioException _validationException(Map<String, dynamic> body) {
  final req = RequestOptions(path: '/review-cycles');
  return DioException(
    requestOptions: req,
    type: DioExceptionType.badResponse,
    response: Response(
      requestOptions: req,
      statusCode: 400,
      data: body,
    ),
  );
}
