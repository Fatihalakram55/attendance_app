import 'package:attendance_app/utils/date_helper.dart';
import 'package:attendance_app/utils/validators.dart';
import 'package:attendance_app/widgets/attendance_status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators', () {
    test('validates email format correctly', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('invalid-email'), isNotNull);
      expect(Validators.email('user@example.com'), isNull);
    });

    test('validates password length >= 6', () {
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });

    test('validates confirmPassword matches password', () {
      expect(Validators.confirmPassword('123456', '654321'), isNotNull);
      expect(Validators.confirmPassword('123456', '123456'), isNull);
    });
  });

  group('DateHelper', () {
    test('formats date and time consistently', () {
      final date = DateTime(2026, 12, 2, 8, 30);
      expect(DateHelper.formatTime(date), '08:30');
      expect(DateHelper.formatDate(date), '02 Dec 2026');
    });
  });

  group('AttendanceStatusBadge', () {
    testWidgets('displays Indonesian labels for attendance statuses', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AttendanceStatusBadge(status: 'on_time'),
                AttendanceStatusBadge(status: 'late'),
                AttendanceStatusBadge(status: 'not_yet'),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Tepat Waktu'), findsOneWidget);
      expect(find.text('Terlambat'), findsOneWidget);
      expect(find.text('Belum Check-out'), findsOneWidget);
    });
  });
}
