import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/student/application/student_prompt.dart';
import 'package:customer/features/student/domain/perk_slide.dart';
import 'package:customer/features/student/presentation/student_perks_carousel.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Shown once after Basic Details (see profile_setup_page). Pinned footer: dots, Upload College ID, Skip.
class StudentPerksShowcasePage extends ConsumerStatefulWidget {
  const StudentPerksShowcasePage({super.key});

  @override
  ConsumerState<StudentPerksShowcasePage> createState() => _StudentPerksShowcasePageState();
}

class _StudentPerksShowcasePageState extends ConsumerState<StudentPerksShowcasePage> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    // "Once" means once shown: a crash or back-gesture must not bring it back.
    ref.read(secureStoreProvider).write(SecureStore.studentShowcaseSeenKey, '1');
  }

  void _skip() {
    // Also pace the Home nudge so the rider is not asked twice in a row.
    StudentPromptStore.recordDismissal(DateTime.now());
    context.go('/home');
  }

  void _upload() {
    context.go('/home');
    context.push('/student-verification');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final slides = ref.watch(bootstrapProvider.select((b) => b.valueOrNull?.studentPerkSlides)) ?? defaultPerkSlides;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _skip();
      },
      child: Scaffold(
        body: SafeArea(
          child: PrilaMaxWidth(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(PrilaSpace.xl, PrilaSpace.xl, PrilaSpace.xl, PrilaSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: StudentPerksCarousel(slides: slides, onPageChanged: (i) => setState(() => _index = i)),
                  ),
                  const SizedBox(height: PrilaSpace.lg),
                  PerkDots(count: slides.length, index: _index),
                  const SizedBox(height: PrilaSpace.xl),
                  PrilaButton(label: l10n.uploadCollegeId, onPressed: _upload),
                  const SizedBox(height: PrilaSpace.sm),
                  PrilaButton(label: l10n.perkSkipForNow, kind: PrilaButtonKind.secondary, onPressed: _skip),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
