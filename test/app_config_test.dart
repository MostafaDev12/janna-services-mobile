import 'package:flutter_test/flutter_test.dart';
import 'package:janna_services/core/config/app_config.dart';

void main() {
  test('default API base URL is the production HTTPS domain', () {
    expect(AppConfig.defaultApiBaseUrl, 'https://janna.af-devops.xyz/api');
    expect(AppConfig.isProductionSafeUrl(AppConfig.defaultApiBaseUrl), isTrue);
  });

  test('production guard rejects insecure and local URLs', () {
    for (final u in [
      'http://janna.af-devops.xyz/api',
      'http://janna-services-backend.test/api',
      'https://janna-services-backend.test/api',
      'http://127.0.0.1:8000/api',
      'http://10.0.2.2:8000/api',
      'https://localhost/api',
      '',
    ]) {
      expect(AppConfig.isProductionSafeUrl(u), isFalse, reason: u);
    }
  });

  test('privacy policy URL is on the production domain', () {
    expect(AppConfig.privacyPolicyUrl, 'https://janna.af-devops.xyz/privacy-policy');
  });
}
