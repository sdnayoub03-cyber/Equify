import 'package:flutter_test/flutter_test.dart';
import 'package:equify/auth_validation.dart';

void main() {
  test('any valid email domain can register', () {
    expect(validateEmail('  person@example.org  '), isNull);
    expect(validateEmail('invalid@'), isNotNull);
  });
  test('new password validation does not block legacy sign-ins', () {
    expect(validatePassword('six123', signup: false), isNull);
    expect(validatePassword('six123', signup: true), isNotNull);
    expect(validatePassword('eight123', signup: true), isNull);
  });
  test('names are required, but authorization does not depend on them', () {
    expect(validateDisplayName('  Amine  '), isNull);
    expect(validateDisplayName('  '), isNotNull);
  });
  test('rate limit has actionable feedback', () {
    expect(friendlyAuthError('over_email_send_rate_limit', '429'), contains('Patiente'));
    expect(friendlyAuthError('invalid_credentials', 'Invalid login credentials'), contains('incorrect'));
  });
}
