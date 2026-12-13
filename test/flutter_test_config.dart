import 'dart:async';

import 'package:customer/core/motion/prila_motion.dart';

/// Entrance animations are off in widget tests unless a test opts in (see student_perks_test).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  PrilaMotion.enabled = false;
  await testMain();
}
