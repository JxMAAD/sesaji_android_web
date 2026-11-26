import 'package:dio/dio.dart';

import 'api_config.dart';

class ApiClient {
  ApiClient({String? token})
    : dio = Dio(
        BaseOptions(
          baseUrl: ApiConfig.baseUrl,
          connectTimeout: ApiConfig.connectTimeout,
          receiveTimeout: ApiConfig.receiveTimeout,
          headers: {'Accept': 'application/json'},
        ),
      ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (_token != null && _token!.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $_token';
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          final data = response.data;
          if (data is Map<String, dynamic> && data.containsKey('data')) {
            response.data = data['data'];
          }
          handler.next(response);
        },
      ),
    );
    _token = token;
  }

  final Dio dio;
  String? _token;

  void setToken(String? token) => _token = token;

  String messageFor(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      final body = error.response?.data;
      if (body is Map<String, dynamic>) {
        final message = body['message'] ?? body['error'];
        if (message is String && message.isNotEmpty) return message;
      }
      return switch (status) {
        401 => 'Sesi berakhir. Silakan masuk kembali.',
        403 => 'Anda tidak memiliki akses untuk melakukan tindakan ini.',
        409 => 'Data berubah. Muat ulang lalu coba lagi.',
        _ =>
          error.type == DioExceptionType.connectionError
              ? 'Tidak dapat terhubung ke server. Periksa koneksi internet.'
              : 'Terjadi kendala saat memuat data. Silakan coba lagi.',
      };
    }
    return 'Terjadi kesalahan. Silakan coba lagi.';
  }
}
