import 'package:flutter_test/flutter_test.dart';
import 'package:customer/features/student/application/student_prompt.dart';

void main() {
  final now = DateTime(2026, 12, 5);
  final dob20 = DateTime(2006, 1, 1); // 20 years old

  bool show({
    bool enabled = true,
    int maxAge = 24,
    DateTime? dob,
    String status = 'none',
    List<int> dismissals = const [],
  }) => shouldShowStudentPrompt(
    enabled: enabled,
    maxAge: maxAge,
    dob: dob ?? dob20,
    studentStatus: status,
    dismissals: dismissals,
    now: now,
  );

  int daysAgo(int d) => now.subtract(Duration(days: d)).millisecondsSinceEpoch;

  test('shows for a young rider with no verification', () => expect(show(), isTrue));
  test('uses the admin max age, not a constant', () {
    expect(show(maxAge: 20), isFalse); // 20 is not < 20
    expect(show(maxAge: 21), isTrue);
  });
  test('hidden when offers are off or DOB unknown', () {
    expect(show(enabled: false), isFalse);
    expect(shouldShowStudentPrompt(enabled: true, maxAge: 24, dob: null, studentStatus: 'none', dismissals: const [], now: now), isFalse);
  });
  test('hidden while pending or approved, shown after rejection or expiry', () {
    expect(show(status: 'pending'), isFalse);
    expect(show(status: 'approved'), isFalse);
    expect(show(status: 'rejected'), isTrue);
    expect(show(status: 'expired'), isTrue);
  });
  test('7-day cooldown and 3 dismissals cap', () {
    expect(show(dismissals: [daysAgo(3)]), isFalse);
    expect(show(dismissals: [daysAgo(8)]), isTrue);
    expect(show(dismissals: [daysAgo(30), daysAgo(20), daysAgo(10)]), isFalse);
  });
}
