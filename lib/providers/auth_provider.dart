import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/api_config.dart';
import '../models/app_user.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._api);

  final ApiClient _api;
  AppUser? user;
  bool isLoading = false;
  String? errorMessage;
  String? token;

  Future<bool> signIn(String email, String password) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final response = await _api.dio.post<Map<String, dynamic>>(
        ApiRoutes.authLogin,
        data: {'email': email, 'password': password},
      );
      final body = response.data ?? <String, dynamic>{};
      final payload = body['user'] is Map<String, dynamic>
          ? body
          : (body['data'] as Map<String, dynamic>? ?? body);
      token = (payload['token'] ?? payload['access_token']) as String?;
      _api.setToken(token);
      final userJson = payload['user'] as Map<String, dynamic>? ?? payload;
      user = AppUser.fromJson(userJson);
      if (!kIsWeb && user!.isAdmin) {
        await signOut();
        errorMessage = 'Panel Admin hanya dapat diakses melalui Website.';
        return false;
      }
      return true;
    } catch (error) {
      errorMessage = _api.messageFor(error);
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    required String role,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _api.dio.post<void>(
        ApiRoutes.authRegister,
        data: {
          'full_name': fullName,
          'email': email,
          'password': password,
          'role': role,
        },
      );
      return true;
    } catch (error) {
      errorMessage = _api.messageFor(error);
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    user = null;
    token = null;
    _api.setToken(null);
    notifyListeners();
  }
}
