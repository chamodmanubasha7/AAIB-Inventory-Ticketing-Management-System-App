import '../core/api/api_client.dart';
import '../core/config/app_config.dart';
import '../core/utils/json.dart';

class AuthRepository {
  const AuthRepository(this._api);
  final ApiClient _api;

  Future<Json> login(String email, String password, {required String device, required String platform}) => _api.postForData(
      'auth/mobile/login', {'email': email, 'password': password, 'device_name': device, 'platform': platform, 'app_version': AppConfig.version});

  Future<Json> me() => _api.get('auth/me');
  Future<String> logout() => _api.post('auth/logout');
  Future<String> forgotPassword(String email) => _api.post('auth/mobile/forgot-password', {'email': email});
  Future<String> changePassword(String current, String password, String repeat) =>
      _api.post('auth/change-password', {'current': current, 'password': password, 'password_confirm': repeat});
  Future<String> savePushToken(String token) => _api.put('auth/push-token', {'push_token': token});
}
