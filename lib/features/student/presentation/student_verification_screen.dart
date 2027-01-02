import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/ui/app_transitions.dart';
import 'package:customer/core/errors/error_text.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/storage/picker_cache.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/profile/data/account_profile.dart';
import 'package:customer/features/profile/application/profile_controller.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/features/student/data/student_repository.dart';
import 'package:customer/features/student/domain/perk_slide.dart';
import 'package:customer/features/student/presentation/student_perks_carousel.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Upload the front and back of a college ID. Photos are compressed on-device by the picker
/// (max width 1280 px, JPEG quality 80) so they upload fast on district 4G.
///
/// The picker's temporary files are deleted through [PickerCache] once uploaded, replaced or discarded;
/// if the app is killed before that, at the next start.
class StudentVerificationScreen extends ConsumerStatefulWidget {
  const StudentVerificationScreen({super.key});

  @override
  ConsumerState<StudentVerificationScreen> createState() => _StudentVerificationScreenState();
}

class _StudentVerificationScreenState extends ConsumerState<StudentVerificationScreen> {
  final _college = TextEditingController();
  late final PickerCache _photos;
  File? _front;
  File? _back;
  bool _busy = false;
  bool _submitted = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _photos = ref.read(pickerCacheProvider);
    _college.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _college.dispose();
    // Left without submitting (or after success): drop the ID photos. An upload still running needs
    // them; _submit drops them when it ends.
    if (!_busy) unawaited(_photos.release([_front, _back]));
    super.dispose();
  }

  bool get _ready => _college.text.trim().length >= 3 && _front != null && _back != null && !_busy;

  Future<void> _pick({required bool front}) async {
    final l10n = AppLocalizations.of(context);
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      sheetAnimationStyle: AppTransitions.sheetStyle(context),
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.camera),
              title: Text(l10n.studentTakePhoto),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(LucideIcons.image),
              title: Text(l10n.studentChooseGallery),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final photo = await _photos.pick(source: source, maxWidth: 1280, imageQuality: 80);
      if (photo == null) return;
      if (!mounted) {
        unawaited(_photos.release([photo]));
        return;
      }
      final old = front ? _front : _back;
      setState(() => front ? _front = photo : _back = photo);
      // The same gallery photo picked for both sides is one file: keep it while either side shows it.
      if (old != null && old.path != _front?.path && old.path != _back?.path) unawaited(_photos.release([old]));
    } catch (e) {
      if (mounted) setState(() => _error = errorText(AppLocalizations.of(context), e));
    }
  }

  void _preview(File f, String title) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: context.prilaColors.obsidian,
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(maxScale: 5, child: Image.file(f, fit: BoxFit.contain)),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  tooltip: title,
                  color: context.prilaColors.onObsidian,
                  icon: const Icon(LucideIcons.x),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repo = ref.read(studentRepositoryProvider);
      final keys = await Future.wait([repo.uploadPhoto(_front!), repo.uploadPhoto(_back!)]);
      await repo.submit(collegeName: _college.text.trim(), frontKey: keys[0], backKey: keys[1]);
      ref.invalidate(accountProfileProvider);
      // Uploaded: the cached copies are no longer needed.
      await _photos.release([_front, _back]);
      if (mounted) setState(() => _submitted = true);
    } catch (e) {
      // The two photos are kept so the rider can retry without re-taking them; anything else goes.
      unawaited(_photos.sweep());
      if (mounted) setState(() => _error = errorText(AppLocalizations.of(context), e));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      } else {
        unawaited(_photos.release([_front, _back])); // left during the upload
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final name = ref.watch(accountProfileProvider).valueOrNull?.name ?? ref.watch(riderProfileProvider).name ?? '';

    if (_submitted) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.studentScreenTitle)),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(PrilaSpace.xl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(LucideIcons.clock, size: 56, color: c.warnAccent),
                const SizedBox(height: PrilaSpace.lg),
                Text(l10n.studentSubmittedTitle, textAlign: TextAlign.center, style: text.headlineSmall),
                const SizedBox(height: PrilaSpace.sm),
                Text(
                  l10n.studentSubmittedBody,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(color: c.textSecondary),
                ),
                const SizedBox(height: PrilaSpace.xxl),
                FilledButton(onPressed: () => context.pop(), child: Text(l10n.studentDone)),
              ],
            ),
          ),
        ),
      );
    }

    final rules = <(IconData, String)>[
      (LucideIcons.flipHorizontal2, l10n.studentRule1),
      (LucideIcons.sun, l10n.studentRule2),
      (LucideIcons.scanText, l10n.studentRule3),
      (LucideIcons.userCheck, l10n.studentRule4(name.isEmpty ? '—' : name)),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.studentScreenTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(PrilaSpace.lg),
          children: [
            PrilaMaxWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Same slider as the post-signup showcase, so the perks read the same everywhere.
                  StudentPerksCarousel(
                    showDots: true,
                    slides:
                        ref.watch(bootstrapProvider.select((b) => b.valueOrNull?.studentPerkSlides)) ??
                        defaultPerkSlides,
                  ),
                  const SizedBox(height: PrilaSpace.lg),
                  Container(
                    padding: const EdgeInsets.all(PrilaSpace.lg),
                    decoration: BoxDecoration(
                      color: c.bgSecondary,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: c.borderDefault),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.studentGuidelinesTitle,
                          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: PrilaSpace.md),
                        for (final r in rules)
                          Padding(
                            padding: const EdgeInsets.only(bottom: PrilaSpace.md),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(r.$1, size: 20, color: c.brandAccent),
                                const SizedBox(width: PrilaSpace.md),
                                Expanded(child: Text(r.$2, style: text.bodyMedium)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: PrilaSpace.xl),
                  TextField(
                    controller: _college,
                    enabled: !_busy,
                    maxLength: 120,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(labelText: l10n.studentCollegeLabel, hintText: l10n.studentCollegeHint),
                  ),
                  const SizedBox(height: PrilaSpace.md),
                  _UploadBox(
                    title: l10n.studentFrontTitle,
                    caption: l10n.studentFrontCaption,
                    file: _front,
                    enabled: !_busy,
                    onPick: () => _pick(front: true),
                    onPreview: () => _preview(_front!, l10n.studentFrontTitle),
                  ),
                  const SizedBox(height: PrilaSpace.md),
                  _UploadBox(
                    title: l10n.studentBackTitle,
                    caption: l10n.studentBackCaption,
                    file: _back,
                    enabled: !_busy,
                    onPick: () => _pick(front: false),
                    onPreview: () => _preview(_back!, l10n.studentBackTitle),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: PrilaSpace.md),
                    Text(_error!, style: text.bodyMedium?.copyWith(color: c.dropRed)),
                  ],
                  const SizedBox(height: PrilaSpace.xl),
                  FilledButton(
                    onPressed: _ready ? _submit : null,
                    child: _busy
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                              const SizedBox(width: 10),
                              Text(l10n.studentUploading),
                            ],
                          )
                        : Text(l10n.studentSubmit),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UploadBox extends StatelessWidget {
  const _UploadBox({
    required this.title,
    required this.caption,
    required this.file,
    required this.enabled,
    required this.onPick,
    required this.onPreview,
  });

  final String title;
  final String caption;
  final File? file;
  final bool enabled;
  final VoidCallback onPick;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final f = file;
    return Container(
      decoration: BoxDecoration(
        color: c.bgSecondary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: f == null ? c.borderStrong : c.pickupGreen),
      ),
      clipBehavior: Clip.antiAlias,
      child: f == null
          ? InkWell(
              onTap: enabled ? onPick : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 28, horizontal: PrilaSpace.lg),
                child: Column(
                  children: [
                    Icon(LucideIcons.imagePlus, size: 32, color: c.brandAccent),
                    const SizedBox(height: PrilaSpace.sm),
                    Text(title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                      caption,
                      textAlign: TextAlign.center,
                      style: text.bodySmall?.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GestureDetector(
                  onTap: onPreview,
                  child: AspectRatio(
                    aspectRatio: 16 / 10,
                    child: Image.file(f, fit: BoxFit.cover),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(PrilaSpace.md),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                      ),
                      TextButton.icon(
                        onPressed: enabled ? onPick : null,
                        icon: const Icon(LucideIcons.refreshCw, size: 16),
                        label: Text(l10n.studentRetake),
                      ),
                      TextButton.icon(
                        onPressed: onPreview,
                        icon: const Icon(LucideIcons.maximize, size: 16),
                        label: Text(l10n.studentPreviewFullscreen),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
