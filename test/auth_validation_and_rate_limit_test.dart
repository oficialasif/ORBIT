import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/core/services/rate_limiter_service.dart';
import 'package:orbit/core/utils/app_error_handler.dart';
import 'package:orbit/core/utils/password_validator.dart';
import 'package:orbit/features/auth/repositories/auth_repository.dart';

void main() {
  group('AuthInputValidator - Password Limit & Combination', () {
    test('rejects passwords shorter than 8 or longer than 64 chars', () {
      expect(AuthInputValidator.validatePassword('Ab1!xyz'), isNotNull);
      expect(AuthInputValidator.validatePassword('Ab1!${'a' * 61}'), isNotNull);
      expect(
        AuthInputValidator.validatePassword('Ab1!xyz', isBangla: true),
        contains('কমপক্ষে 8'),
      );
    });

    test('enforces uppercase, lowercase, digit, special char, and no spaces', () {
      expect(AuthInputValidator.validatePassword('orbit1234!'), isNotNull); // no uppercase
      expect(AuthInputValidator.validatePassword('ORBIT1234!'), isNotNull); // no lowercase
      expect(AuthInputValidator.validatePassword('OrbitUser!'), isNotNull); // no digit
      expect(AuthInputValidator.validatePassword('OrbitUser1'), isNotNull); // no special char
      expect(AuthInputValidator.validatePassword('Orbit 123!'), isNotNull); // has space
    });

    test('blocks common weak passwords and email local-part reuse', () {
      expect(AuthInputValidator.validatePassword('Password1!'), isNotNull);
      expect(
        AuthInputValidator.validatePassword(
          'Rahim@2026!',
          email: 'rahim@example.com',
        ),
        isNotNull,
      );
    });

    test('accepts strong password combinations', () {
      final result = AuthInputValidator.checkPassword(
        'Str0ng#Orbit26',
        email: 'user@example.com',
      );
      expect(result.isValid, isTrue);
      expect(result.strengthScore, 1.0);
      expect(
        AuthInputValidator.validatePassword(
          'Str0ng#Orbit26',
          email: 'user@example.com',
        ),
        isNull,
      );
    });

    test('validates email, display name, and BD phone formats', () {
      expect(AuthInputValidator.validateEmail('bad-email'), isNotNull);
      expect(AuthInputValidator.validateEmail('buyer@orbit.bd'), isNull);

      expect(AuthInputValidator.validateDisplayName('A'), isNotNull);
      expect(AuthInputValidator.validateDisplayName('Farzana Akhtar'), isNull);

      expect(AuthInputValidator.validateBdPhone('01234567890'), isNotNull);
      expect(AuthInputValidator.validateBdPhone('01712345678'), isNull);
      expect(AuthInputValidator.validateBdPhone('+8801812345678'), isNull);
    });
  });

  group('RateLimiterService - Login & Registration Throttling', () {
    test('locks login after 5 failed attempts and resets on success', () async {
      var fakeNow = DateTime(2026, 12, 1, 10, 0, 0);
      final store = InMemoryRateLimitStore();
      final limiter = RateLimiterService(store: store, now: () => fakeNow);

      for (int i = 0; i < 4; i++) {
        await limiter.ensureAllowed(RateLimitAction.login, identifier: 'u@test.com');
        final status = await limiter.recordAttempt(
          RateLimitAction.login,
          identifier: 'u@test.com',
        );
        expect(status.isBlocked, isFalse);
        expect(status.remainingAttempts, 4 - i);
      }

      // 5th failure triggers lockout (5 minutes)
      final lockedStatus = await limiter.recordAttempt(
        RateLimitAction.login,
        identifier: 'u@test.com',
      );
      expect(lockedStatus.isBlocked, isTrue);
      expect(lockedStatus.remainingLockout, const Duration(minutes: 5));

      await expectLater(
        limiter.ensureAllowed(RateLimitAction.login, identifier: 'u@test.com'),
        throwsA(isA<AppException>()),
      );

      // Advance 6 minutes -> unlocked; reset clears history
      fakeNow = fakeNow.add(const Duration(minutes: 6));
      await limiter.ensureAllowed(RateLimitAction.login, identifier: 'u@test.com');
      await limiter.reset(RateLimitAction.login, identifier: 'u@test.com');

      final afterReset = await limiter.getStatus(
        RateLimitAction.login,
        identifier: 'u@test.com',
      );
      expect(afterReset.remainingAttempts, RateLimitAction.login.maxAttempts);
    });

    test('applies progressive exponential backoff on repeated lockouts', () async {
      var fakeNow = DateTime(2026, 12, 1, 10, 0, 0);
      final limiter = RateLimiterService(
        store: InMemoryRateLimitStore(),
        now: () => fakeNow,
      );

      // 1st lockout: 5 minutes
      for (int i = 0; i < 5; i++) {
        await limiter.recordAttempt(RateLimitAction.login, identifier: 'x@y.com');
      }
      var status = await limiter.getStatus(RateLimitAction.login, identifier: 'x@y.com');
      expect(status.remainingLockout, const Duration(minutes: 5));

      // Wait out 5m, then trigger 2nd lockout -> 10 minutes
      fakeNow = fakeNow.add(const Duration(minutes: 5, seconds: 1));
      for (int i = 0; i < 5; i++) {
        await limiter.recordAttempt(RateLimitAction.login, identifier: 'x@y.com');
      }
      status = await limiter.getStatus(RateLimitAction.login, identifier: 'x@y.com');
      expect(status.remainingLockout, const Duration(minutes: 10));
    });

    test('enforces registration limit (max 3 attempts per 30m)', () async {
      final fakeNow = DateTime(2026, 12, 1, 12, 0, 0);
      final limiter = RateLimiterService(
        store: InMemoryRateLimitStore(),
        now: () => fakeNow,
      );

      for (int i = 0; i < 3; i++) {
        await limiter.ensureAllowed(RateLimitAction.register);
        await limiter.recordAttempt(RateLimitAction.register);
      }

      await expectLater(
        limiter.ensureAllowed(RateLimitAction.register),
        throwsA(
          predicate<AppException>((e) => e.code == 'rate-limited'),
        ),
      );
    });
  });

  group('GoogleSignIn Platform Configuration', () {
    test('uses serverClientId on mobile and clientId on web', () {
      final mobileSignIn = buildGoogleSignIn(isWeb: false);
      expect(mobileSignIn.clientId, isNull);
      expect(mobileSignIn.serverClientId, orbitWebClientId);

      final webSignIn = buildGoogleSignIn(isWeb: true);
      expect(webSignIn.clientId, orbitWebClientId);
      expect(webSignIn.serverClientId, isNull);
    });
  });
}
