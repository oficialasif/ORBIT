import 'dart:async';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Custom domain exception for user-facing validation, rate limits, or service failures.
class AppException implements Exception {
  final String enMessage;
  final String bnMessage;
  final String? code;

  const AppException({
    required this.enMessage,
    required this.bnMessage,
    this.code,
  });

  String localized(BuildContext context) {
    final isBn = Localizations.localeOf(context).languageCode == 'bn';
    return isBn ? bnMessage : enMessage;
  }

  @override
  String toString() => enMessage;
}

/// Centralized mapper that converts technical exceptions into clear,
/// user-friendly English or Bangla messages without leaking internals.
class AppErrorHandler {
  static bool _isBangla(BuildContext? context) {
    if (context == null) return false;
    return Localizations.maybeLocaleOf(context)?.languageCode == 'bn';
  }

  static String getMessage(Object error, {BuildContext? context}) {
    final isBn = _isBangla(context);

    if (error is AppException) {
      return isBn ? error.bnMessage : error.enMessage;
    }

    if (error is FirebaseAuthException) {
      return _mapAuthError(error.code, isBn);
    }

    if (error is FirebaseException) {
      return _mapFirebaseError(error.code, isBn);
    }

    if (error is PlatformException) {
      return _mapPlatformError(error, isBn);
    }

    if (error is SocketException || error is HttpException) {
      return isBn
          ? 'ইন্টারনেট সংযোগ নেই। অনুগ্রহ করে নেটওয়ার্ক পরীক্ষা করে আবার চেষ্টা করুন।'
          : 'No internet connection. Please check your network and try again.';
    }

    if (error is TimeoutException) {
      return isBn
          ? 'সার্ভার থেকে সাড়া পেতে বেশি সময় লাগছে। অনুগ্রহ করে আবার চেষ্টা করুন।'
          : 'The request timed out. Please try again.';
    }

    if (error is FormatException) {
      return isBn
          ? 'প্রদত্ত তথ্যের ফরম্যাট সঠিক নয়।'
          : 'The submitted data format is invalid.';
    }

    return isBn
        ? 'কিছু একটা সমস্যা হয়েছে। অনুগ্রহ করে একটু পর আবার চেষ্টা করুন।'
        : 'Something went wrong. Please try again in a moment.';
  }

  static String _mapAuthError(String code, bool isBn) {
    switch (code) {
      case 'invalid-email':
        return isBn
            ? 'অনুগ্রহ করে একটি সঠিক ইমেইল ঠিকানা দিন।'
            : 'Please enter a valid email address.';
      case 'user-disabled':
        return isBn
            ? 'আপনার অ্যাকাউন্টটি সাময়িকভাবে বন্ধ করা হয়েছে। সাপোর্টে যোগাযোগ করুন।'
            : 'This account has been disabled. Please contact support.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return isBn
            ? 'ইমেইল বা পাসওয়ার্ড ভুল হয়েছে। অনুগ্রহ করে আবার চেষ্টা করুন।'
            : 'Incorrect email or password. Please try again.';
      case 'email-already-in-use':
        return isBn
            ? 'এই ইমেইল দিয়ে আগেই একটি অ্যাকাউন্ট খোলা হয়েছে।'
            : 'An account already exists with this email address.';
      case 'weak-password':
        return isBn
            ? 'পাসওয়ার্ডটি খুবই দুর্বল। অনুগ্রহ করে শক্তিশালী পাসওয়ার্ড ব্যবহার করুন।'
            : 'The password is too weak. Please use a stronger password.';
      case 'too-many-requests':
        return isBn
            ? 'অনেকবার ভুল চেষ্টা করা হয়েছে। নিরাপত্তার জন্য কিছুক্ষণ পর আবার চেষ্টা করুন।'
            : 'Too many attempts. For your security, please wait before trying again.';
      case 'network-request-failed':
        return isBn
            ? 'নেটওয়ার্ক সমস্যার কারণে লগইন করা যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করুন।'
            : 'Network error during authentication. Check your internet connection.';
      case 'invalid-verification-code':
        return isBn
            ? 'ভেরিফিকেশন কোডটি সঠিক নয়। আবার যাচাই করুন।'
            : 'Invalid verification code. Please check and try again.';
      case 'session-expired':
        return isBn
            ? 'OTP-এর সময় শেষ হয়ে গেছে। নতুন কোড পাঠান।'
            : 'The verification session has expired. Please request a new code.';
      case 'account-exists-with-different-credential':
        return isBn
            ? 'এই ইমেইলটি অন্য একটি লগইন পদ্ধতির সাথে যুক্ত আছে।'
            : 'An account already exists with the same email using a different sign-in method.';
      case 'requires-recent-login':
        return isBn
            ? 'নিরাপত্তার জন্য অনুগ্রহ করে আবার লগইন করুন।'
            : 'Please sign in again to complete this action.';
      case 'operation-not-allowed':
        return isBn
            ? 'এই লগইন পদ্ধতিটি বর্তমানে সক্রিয় নয়।'
            : 'This sign-in method is currently unavailable.';
      default:
        return isBn
            ? 'লগইন সম্পন্ন করা যায়নি। অনুগ্রহ করে আবার চেষ্টা করুন।'
            : 'Authentication failed. Please try again.';
    }
  }

  static String _mapFirebaseError(String code, bool isBn) {
    switch (code) {
      case 'permission-denied':
        return isBn
            ? 'এই কাজটি করার অনুমতি আপনার নেই।'
            : 'You do not have permission to perform this action.';
      case 'unavailable':
        return isBn
            ? 'সার্ভিসটি এখন পাওয়া যাচ্ছে না। কিছুক্ষণ পর আবার চেষ্টা করুন।'
            : 'Service is temporarily unavailable. Please try again shortly.';
      case 'not-found':
        return isBn
            ? 'কাঙ্ক্ষিত তথ্যটি খুঁজে পাওয়া যায়নি।'
            : 'The requested item could not be found.';
      case 'already-exists':
        return isBn
            ? 'এই তথ্যটি ইতিমধ্যেই সংরক্ষিত আছে।'
            : 'This record already exists.';
      case 'resource-exhausted':
        return isBn
            ? 'অনুরোধের সীমা অতিক্রম হয়েছে। একটু পর চেষ্টা করুন।'
            : 'Request limit reached. Please try again later.';
      case 'deadline-exceeded':
        return isBn
            ? 'অনুরোধটি সময়মতো সম্পন্ন হয়নি। আবার চেষ্টা করুন।'
            : 'The operation timed out. Please try again.';
      case 'unauthenticated':
        return isBn
            ? 'চালিয়ে যেতে অনুগ্রহ করে লগইন করুন।'
            : 'Please log in to continue.';
      default:
        return isBn
            ? 'ডেটা লোড বা সংরক্ষণ করতে সমস্যা হয়েছে।'
            : 'Could not complete the request. Please try again.';
    }
  }

  static String _mapPlatformError(PlatformException error, bool isBn) {
    final code = error.code.toLowerCase();
    final msg = (error.message ?? '').toLowerCase();

    if (code == 'sign_in_canceled' || code == 'canceled') {
      return isBn
          ? 'গুগল সাইন-ইন বাতিল করা হয়েছে।'
          : 'Google sign-in was cancelled.';
    }
    if (code == 'network_error') {
      return isBn
          ? 'ইন্টারনেট সংযোগ নেই। অনুগ্রহ করে নেটওয়ার্ক পরীক্ষা করে আবার চেষ্টা করুন।'
          : 'No internet connection. Please check your network and try again.';
    }
    if (code == 'sign_in_failed' || msg.contains('apiexception: 10')) {
      return isBn
          ? 'গুগল সাইন-ইন কনফিগারেশন বা Play Services-এ সমস্যা হয়েছে। অনুগ্রহ করে আবার চেষ্টা করুন।'
          : 'Google sign-in failed due to device/Play Services configuration. Please try again.';
    }
    return isBn
        ? 'লগইন সম্পন্ন করা যায়নি। অনুগ্রহ করে আবার চেষ্টা করুন।'
        : 'Could not complete sign-in. Please try again.';
  }

  static void showError(BuildContext context, Object error) {
    if (!context.mounted) return;
    final message = getMessage(error, context: context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: const Color(0xFFD32F2F),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
  }

  static void showSuccess(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: const Color(0xFF006A4E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
  }
}
