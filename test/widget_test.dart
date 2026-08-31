import 'package:final_project_app/models/call_log.dart';
import 'package:final_project_app/models/user_model.dart';
import 'package:final_project_app/utils/constants.dart';
import 'package:final_project_app/widgets/custom_text_field.dart';
import 'package:final_project_app/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('email validation', () {
    test('rejects empty and malformed addresses', () {
      expect(TextFieldValidators.email(''), isNotNull);
      expect(TextFieldValidators.email('not-an-email'), isNotNull);
      expect(TextFieldValidators.email('missing@tld'), isNotNull);
      expect(TextFieldValidators.email('two words@mail.com'), isNotNull);
      expect(TextFieldValidators.email('@nolocal.com'), isNotNull);
    });

    test('accepts ordinary addresses', () {
      expect(TextFieldValidators.email('user@example.com'), isNull);
      expect(TextFieldValidators.email('first.last@sub.example.co.id'), isNull);
      expect(TextFieldValidators.email('  spaced@example.com  '), isNull);
    });
  });

  group('password validation', () {
    test('enforces the minimum length', () {
      expect(TextFieldValidators.password('12345'), isNotNull);
      expect(TextFieldValidators.password('123456'), isNull);
    });

    test('confirmation must match', () {
      expect(TextFieldValidators.confirmPassword('abc123', 'abc124'), isNotNull);
      expect(TextFieldValidators.confirmPassword('abc123', 'abc123'), isNull);
    });

    test('strength grows with complexity', () {
      expect(PasswordStrengthMeter.strengthOf('abc'), 0);
      expect(
        PasswordStrengthMeter.strengthOf('LongerPass1!'),
        greaterThanOrEqualTo(4),
      );
    });
  });

  group('timestamp formatting', () {
    test('describes recent times relatively', () {
      final now = DateTime.now();
      expect(formatTimeStamp(now), 'Just now');
      expect(
        formatTimeStamp(now.subtract(const Duration(minutes: 5))),
        '5m ago',
      );
      expect(formatTimeStamp(now.subtract(const Duration(hours: 3))), '3h ago');
      expect(formatTimeStamp(now.subtract(const Duration(days: 1))), 'Yesterday');
    });

    test('falls back to a date for older times', () {
      final old = DateTime.now().subtract(const Duration(days: 40));
      expect(formatTimeStamp(old), contains('/'));
    });

    test('pads durations', () {
      expect(formatDuration(const Duration(seconds: 65)), '01:05');
      expect(formatDuration(const Duration(hours: 1, minutes: 2)), '1:02:00');
    });
  });

  group('UserModel', () {
    test('survives a round trip through a map', () {
      final user = UserModel(
        uid: 'u1',
        email: 'a@b.com',
        name: 'Ada Lovelace',
        bio: 'Hello',
        createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        lastSeen: DateTime.fromMillisecondsSinceEpoch(1700000600000),
        isOnline: true,
      );

      final restored = UserModel.fromMap(user.toMap());

      expect(restored.uid, user.uid);
      expect(restored.name, user.name);
      expect(restored.bio, user.bio);
      expect(restored.isOnline, isTrue);
      expect(restored.createdAt, user.createdAt);
      expect(restored.lastSeen, user.lastSeen);
    });

    test('tolerates missing fields', () {
      final restored = UserModel.fromMap(const {});
      expect(restored.uid, '');
      expect(restored.isOnline, isFalse);
      expect(restored.lastSeen, isNull);
    });
  });

  group('CallLog', () {
    test('serialises type and outcome by name', () {
      final map = CallLog(
        id: '',
        ownerId: 'me',
        peerId: 'you',
        peerName: 'You',
        type: CallType.video,
        outcome: CallOutcome.missed,
        startedAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        duration: const Duration(seconds: 42),
      ).toMap();

      expect(map['type'], 'video');
      expect(map['outcome'], 'missed');
      expect(map['durationSeconds'], 42);
    });
  });

  testWidgets('UserAvatar falls back to initials without a photo', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: UserAvatar(name: 'Ada Lovelace')),
      ),
    );

    expect(find.text('AL'), findsOneWidget);
  });

  testWidgets('password field toggles obscurity', (tester) async {
    final controller = TextEditingController(text: 'secret123');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomTextField(
            controller: controller,
            hintText: 'Password',
            isPassword: true,
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pump();
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
  });
}
