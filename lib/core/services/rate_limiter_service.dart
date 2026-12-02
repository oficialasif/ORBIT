import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_error_handler.dart';

enum RateLimitAction {
  login(
    key: 'auth_login',
    maxAttempts: 5,
    windowSeconds: 15 * 60, // 15 min window
    baseLockoutSeconds: 5 * 60, // 5 min lockout (doubles on repeat lockouts up to 30m)
    maxLockoutSeconds: 30 * 60,
  ),
  register(
    key: 'auth_register',
    maxAttempts: 3,
    windowSeconds: 30 * 60, // 30 min window
    baseLockoutSeconds: 15 * 60, // 15 min cooldown
    maxLockoutSeconds: 60 * 60,
  ),
  googleAuth(
    key: 'auth_google',
    maxAttempts: 5,
    windowSeconds: 10 * 60,
    baseLockoutSeconds: 2 * 60,
    maxLockoutSeconds: 15 * 60,
  ),
  otpOrReset(
    key: 'auth_otp_reset',
    maxAttempts: 3,
    windowSeconds: 60 * 60,
    baseLockoutSeconds: 60, // 60 sec min cooldown
    maxLockoutSeconds: 15 * 60,
  ),
  adminLogin(
    key: 'auth_admin_login',
    maxAttempts: 3,
    windowSeconds: 15 * 60,
    baseLockoutSeconds: 10 * 60,
    maxLockoutSeconds: 60 * 60,
  );

  final String key;
  final int maxAttempts;
  final int windowSeconds;
  final int baseLockoutSeconds;
  final int maxLockoutSeconds;

  const RateLimitAction({
    required this.key,
    required this.maxAttempts,
    required this.windowSeconds,
    required this.baseLockoutSeconds,
    required this.maxLockoutSeconds,
  });
}

/// Abstract key-value store so rate limiting works with SharedPreferences in prod
/// and an in-memory map in unit/load tests.
abstract class RateLimitStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SharedPrefsRateLimitStore implements RateLimitStore {
  @override
  Future<String?> read(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  @override
  Future<void> write(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  @override
  Future<void> delete(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }
}

class InMemoryRateLimitStore implements RateLimitStore {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
  }
}

class RateLimitStatus {
  final bool isBlocked;
  final Duration remainingLockout;
  final int remainingAttempts;

  const RateLimitStatus({
    required this.isBlocked,
    required this.remainingLockout,
    required this.remainingAttempts,
  });
}

/// Persistent client-side rate limiter with sliding window + exponential lockout backoff.
class RateLimiterService {
  final RateLimitStore _store;
  final DateTime Function() _now;

  RateLimiterService({
    RateLimitStore? store,
    DateTime Function()? now,
  })  : _store = store ?? SharedPrefsRateLimitStore(),
        _now = now ?? DateTime.now;

  Future<RateLimitStatus> getStatus(RateLimitAction action, {String identifier = 'global'}) async {
    final state = await _loadState(action, identifier);
    final now = _now();

    if (state.lockedUntil != null && now.isBefore(state.lockedUntil!)) {
      return RateLimitStatus(
        isBlocked: true,
        remainingLockout: state.lockedUntil!.difference(now),
        remainingAttempts: 0,
      );
    }

    final windowStart = now.subtract(Duration(seconds: action.windowSeconds));
    final recentAttempts = state.attempts.where((t) => t.isAfter(windowStart)).toList();
    final remaining = (action.maxAttempts - recentAttempts.length).clamp(0, action.maxAttempts);

    return RateLimitStatus(
      isBlocked: false,
      remainingLockout: Duration.zero,
      remainingAttempts: remaining,
    );
  }

  /// Throws [AppException] if currently rate-limited.
  Future<void> ensureAllowed(RateLimitAction action, {String identifier = 'global'}) async {
    final status = await getStatus(action, identifier: identifier);
    if (status.isBlocked) {
      throw _buildRateLimitException(status.remainingLockout);
    }
  }

  /// Records an attempt (typically a failed login, or any register/OTP call).
  /// Returns the updated status and locks out if threshold is reached.
  Future<RateLimitStatus> recordAttempt(RateLimitAction action, {String identifier = 'global'}) async {
    final now = _now();
    final state = await _loadState(action, identifier);

    // If still locked, keep lock intact.
    if (state.lockedUntil != null && now.isBefore(state.lockedUntil!)) {
      return RateLimitStatus(
        isBlocked: true,
        remainingLockout: state.lockedUntil!.difference(now),
        remainingAttempts: 0,
      );
    }

    final windowStart = now.subtract(Duration(seconds: action.windowSeconds));
    final recentAttempts = state.attempts.where((t) => t.isAfter(windowStart)).toList()..add(now);

    DateTime? lockedUntil;
    int lockoutCount = state.lockoutCount;

    if (recentAttempts.length >= action.maxAttempts) {
      final multiplier = 1 << lockoutCount.clamp(0, 4); // 1x, 2x, 4x...
      final lockSeconds = (action.baseLockoutSeconds * multiplier).clamp(
        action.baseLockoutSeconds,
        action.maxLockoutSeconds,
      );
      lockedUntil = now.add(Duration(seconds: lockSeconds));
      lockoutCount += 1;
      recentAttempts.clear();
    }

    await _saveState(
      action,
      identifier,
      _RateLimitState(
        attempts: recentAttempts,
        lockedUntil: lockedUntil,
        lockoutCount: lockoutCount,
      ),
    );

    if (lockedUntil != null) {
      return RateLimitStatus(
        isBlocked: true,
        remainingLockout: lockedUntil.difference(now),
        remainingAttempts: 0,
      );
    }

    return RateLimitStatus(
      isBlocked: false,
      remainingLockout: Duration.zero,
      remainingAttempts: (action.maxAttempts - recentAttempts.length).clamp(0, action.maxAttempts),
    );
  }

  /// Clears attempt counters on successful authentication.
  Future<void> reset(RateLimitAction action, {String identifier = 'global'}) async {
    await _store.delete(_storageKey(action, identifier));
  }

  String _storageKey(RateLimitAction action, String identifier) {
    final cleanId = identifier.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9@._\-]'), '_');
    return 'rl_${action.key}_$cleanId';
  }

  Future<_RateLimitState> _loadState(RateLimitAction action, String identifier) async {
    final raw = await _store.read(_storageKey(action, identifier));
    if (raw == null || raw.isEmpty) {
      return const _RateLimitState(attempts: [], lockedUntil: null, lockoutCount: 0);
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final attempts = (map['attempts'] as List<dynamic>? ?? [])
          .map((ms) => DateTime.fromMillisecondsSinceEpoch(ms as int))
          .toList();
      final lockedMs = map['lockedUntil'] as int?;
      return _RateLimitState(
        attempts: attempts,
        lockedUntil: lockedMs != null ? DateTime.fromMillisecondsSinceEpoch(lockedMs) : null,
        lockoutCount: (map['lockoutCount'] as int?) ?? 0,
      );
    } catch (_) {
      return const _RateLimitState(attempts: [], lockedUntil: null, lockoutCount: 0);
    }
  }

  Future<void> _saveState(RateLimitAction action, String identifier, _RateLimitState state) async {
    final encoded = jsonEncode({
      'attempts': state.attempts.map((d) => d.millisecondsSinceEpoch).toList(),
      'lockedUntil': state.lockedUntil?.millisecondsSinceEpoch,
      'lockoutCount': state.lockoutCount,
    });
    await _store.write(_storageKey(action, identifier), encoded);
  }

  AppException _buildRateLimitException(Duration remaining) {
    final secs = remaining.inSeconds.clamp(1, 3600);
    final mins = (secs / 60).ceil();
    final enWait = secs < 60 ? '$secs seconds' : '$mins minute${mins == 1 ? '' : 's'}';
    final bnWait = secs < 60 ? '$secs সেকেন্ড' : '$mins মিনিট';

    return AppException(
      code: 'rate-limited',
      enMessage: 'Too many attempts. Please wait $enWait before trying again.',
      bnMessage: 'অনেকবার চেষ্টা করা হয়েছে। অনুগ্রহ করে $bnWait অপেক্ষা করে আবার চেষ্টা করুন।',
    );
  }
}

class _RateLimitState {
  final List<DateTime> attempts;
  final DateTime? lockedUntil;
  final int lockoutCount;

  const _RateLimitState({
    required this.attempts,
    required this.lockedUntil,
    required this.lockoutCount,
  });
}

final rateLimiterServiceProvider = Provider<RateLimiterService>((ref) {
  return RateLimiterService();
});
