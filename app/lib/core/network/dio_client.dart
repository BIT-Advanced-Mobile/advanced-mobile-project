import 'package:dio/dio.dart';

import '../constants/app_config.dart';
import '../storage/token_storage.dart';

Dio createDio(TokenStorage tokens) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 12),
      headers: {'Content-Type': 'application/json'},
    ),
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final accessToken = await tokens.accessToken;
        if (accessToken != null) {
          options.headers['Authorization'] = 'Bearer $accessToken';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        if (error.response?.statusCode != 401 ||
            error.requestOptions.extra['retried'] == true) {
          handler.next(error);
          return;
        }
        final refreshToken = await tokens.refreshToken;
        if (refreshToken == null) {
          await tokens.clear();
          handler.next(error);
          return;
        }
        try {
          final response = await Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl))
              .post<Map<String, dynamic>>(
                '/auth/refresh',
                data: {'refreshToken': refreshToken},
              );
          final data =
              response.data?['data'] as Map<String, dynamic>? ?? response.data;
          final access = data?['accessToken'] as String?;
          final refresh = data?['refreshToken'] as String?;
          if (access == null) {
            await tokens.clear();
            handler.next(error);
            return;
          }
          await tokens.save(access: access, refresh: refresh);
          final retry = error.requestOptions
            ..headers['Authorization'] = 'Bearer $access'
            ..extra['retried'] = true;
          handler.resolve(await dio.fetch<dynamic>(retry));
        } on DioException {
          await tokens.clear();
          handler.next(error);
        }
      },
    ),
  );
  return dio;
}

String apiErrorMessage(DioException error) {
  final body = error.response?.data;
  if (body is Map<String, dynamic>) {
    final message = body['message'] ?? body['error'];
    if (message is String && message.isNotEmpty) return message;
    if (body['errors'] is Map) {
      return (body['errors'] as Map).values.first.toString();
    }
  }
  switch (error.response?.statusCode) {
    case 403:
      return 'Vous n’avez pas accès à cette action.';
    case 422:
      return 'Vérifiez les informations saisies.';
    case 500:
      return 'Le serveur rencontre un problème. Réessayez plus tard.';
    default:
      return error.message ?? 'Une erreur réseau est survenue.';
  }
}
