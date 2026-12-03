import 'dart:async';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/core/localization/locale_provider.dart';
import 'package:orbit/core/utils/app_error_handler.dart';
import 'package:orbit/features/feed/models/comment_model.dart';
import 'package:orbit/features/management/models/transaction_model.dart';
import 'package:orbit/features/management/repositories/payment_repository.dart';

void main() {
  group('AppErrorHandler - Friendly Error Mapping', () {
    test('maps FirebaseAuthException codes without exposing raw errors', () {
      final msg = AppErrorHandler.getMessage(
        FirebaseAuthException(code: 'invalid-credential', message: 'raw internal'),
      );
      expect(msg, 'Incorrect email or password. Please try again.');
      expect(msg.contains('raw internal'), isFalse);

      final tooMany = AppErrorHandler.getMessage(
        FirebaseAuthException(code: 'too-many-requests'),
      );
      expect(tooMany, contains('Too many attempts'));
    });

    test('maps FirebaseException, SocketException, TimeoutException, and fallback', () {
      expect(
        AppErrorHandler.getMessage(
          FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
        ),
        'You do not have permission to perform this action.',
      );
      expect(
        AppErrorHandler.getMessage(const SocketException('Connection refused')),
        contains('No internet connection'),
      );
      expect(
        AppErrorHandler.getMessage(TimeoutException('timed out')),
        contains('timed out'),
      );
      expect(
        AppErrorHandler.getMessage(Exception('secret internal stack')),
        'Something went wrong. Please try again in a moment.',
      );
      expect(
        AppErrorHandler.getMessage(
          PlatformException(code: 'sign_in_failed', message: 'ApiException: 10'),
        ),
        contains('Google sign-in failed'),
      );
      expect(
        AppErrorHandler.getMessage(PlatformException(code: 'sign_in_canceled')),
        'Google sign-in was cancelled.',
      );
      expect(
        AppErrorHandler.getMessage(PlatformException(code: 'network_error')),
        contains('No internet connection'),
      );
    });

    testWidgets('returns Bangla messages when locale is bn', (tester) async {
      late String localizedMsg;
      await tester.pumpWidget(
        MaterialApp(
          locale: AppLocales.bangla,
          supportedLocales: AppLocales.supported,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Builder(
            builder: (context) {
              localizedMsg = AppErrorHandler.getMessage(
                const AppException(
                  enMessage: 'English message',
                  bnMessage: 'বাংলা বার্তা',
                ),
                context: context,
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(localizedMsg, 'বাংলা বার্তা');
    });
  });

  group('PaymentRepository & TransactionModel Validation', () {
    test('validates TrxID format strictly', () {
      expect(PaymentRepository.validateTrxId(''), isNotNull);
      expect(PaymentRepository.validateTrxId('12345'), isNotNull); // too short
      expect(PaymentRepository.validateTrxId('TRX ID!'), isNotNull); // space/special char
      expect(PaymentRepository.validateTrxId('BKASH9X8Y7Z'), isNull);
    });

    test('distinguishes boost vs premium transactions', () {
      final boost = TransactionModel(
        id: '1',
        userId: 'u1',
        amount: 69,
        method: 'bKash',
        trxId: 'TRX123456',
        description: '10 Boost Credits',
        createdAt: DateTime(2026, 12, 1),
        metadata: {'type': 'boost', 'credits': 10},
      );
      final premium = TransactionModel(
        id: '2',
        userId: 'u1',
        amount: 499,
        method: 'Nagad',
        trxId: 'TRX987654',
        description: 'Pro Business (80 Posts)',
        createdAt: DateTime(2026, 12, 1),
        metadata: {'type': 'subscription', 'postLimit': 80},
      );

      expect(boost.isBoost, isTrue);
      expect(boost.isPremium, isFalse);
      expect(premium.isPremium, isTrue);
      expect(premium.isBoost, isFalse);
    });
  });

  group('CommentModel - Replies & Reactions', () {
    test('serializes and checks likes and reply metadata', () {
      final comment = CommentModel.fromMap({
        'text': 'Is this negotiable?',
        'userId': 'u1',
        'userName': 'Arif',
        'userAvatarUrl': '',
        'parentId': 'c0',
        'replyToUserName': 'Seller',
        'likedBy': ['u2', 'u3'],
      }, 'c1');

      expect(comment.likes, 2);
      expect(comment.isLikedBy('u2'), isTrue);
      expect(comment.isLikedBy('u99'), isFalse);
      expect(comment.parentId, 'c0');
      expect(comment.replyToUserName, 'Seller');

      final serialized = comment.toMap();
      expect(serialized['likes'], 2);
      expect(serialized['likedBy'], ['u2', 'u3']);
      expect(serialized['parentId'], 'c0');
    });
  });
}
