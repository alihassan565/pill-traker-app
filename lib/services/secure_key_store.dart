import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureKeyStore {
  static const _storage = FlutterSecureStorage();
  static const _restKey = 'onesignal_rest_api_key';

  /// Call this ONCE (debug/admin) to save the REST API key securely
  static Future<void> saveRestKeyOnce() async {
    await _storage.write(
      key: _restKey,
      value: 'os_v2_app_33qjvijf3nfffpk5wnhevv2xlxic42pefhyejx56oohfrel5db7hoqb7w2c3obw374kgtu322wigq2m335rkxac7mlcshid5xa5nzly',
    );
  }

  static Future<String?> getRestKey() async {
    return _storage.read(key: _restKey);
  }
}
