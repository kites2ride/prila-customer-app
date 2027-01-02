// Only image_picker's own leftovers are deleted from the cache folder; a photo still in use never is.
import 'dart:async';
import 'dart:io';

import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/storage/picker_cache.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/profile/data/account_profile.dart';
import 'package:customer/features/student/data/student_repository.dart';
import 'package:customer/features/student/presentation/student_verification_screen.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

const _uuid = '3f2504e0-4f89-41d3-9a0c-0305e82c3301';
const _uuid2 = '9b2504e0-4f89-41d3-8a0c-0305e82c3302';

class _Picker extends ImagePicker {
  _Picker(this.onPick);
  final Future<XFile?> Function() onPick;
  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) => onPick();
}

/// Hands out numbered photos and records what the screen gives back.
class _FakeCache extends PickerCache {
  final released = <String>[];
  var picks = 0;
  var sweeps = 0;
  String? next;
  @override
  Future<File?> pick({required ImageSource source, double? maxWidth, int? imageQuality}) async =>
      File(next ?? 'scaled_${++picks}.jpg');
  @override
  Future<void> release(Iterable<File?> photos) async => released.addAll(photos.nonNulls.map((f) => f.path));
  @override
  Future<void> sweep() async => sweeps++;
}

class _Student extends StudentRepository {
  _Student() : super(Dio());
  Future<String> Function() onUpload = () async => 'key';
  @override
  Future<String> uploadPhoto(File file) => onUpload();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Bootstrap extends BootstrapController {
  _Bootstrap(super.ref);
  @override
  Future<void> refresh({double? lat, double? lng}) async {}
}

class _Mem extends SecureStore {
  @override
  Future<void> write(String key, String value) async {}
  @override
  Future<String?> read(String key) async => null;
  @override
  Future<void> delete(String key) async {}
}

void main() {
  group('PickerCache', () {
    late Directory dir;
    setUp(() async => dir = await Directory.systemTemp.createTemp('prila_picker'));
    tearDown(() => dir.delete(recursive: true));

    File put(String path) => File('${dir.path}/$path')
      ..createSync(recursive: true)
      ..writeAsBytesSync([1, 2, 3]);
    PickerCache cache({ImagePicker? picker, Future<LostDataResponse> Function()? lostData}) =>
        PickerCache(picker: picker, directory: () async => dir, lostData: lostData);

    test('deletes what the picker leaves behind', () async {
      final files = [
        put('$_uuid/IMG_2041.jpg'),
        put('scaled_IMG_2041.jpg'),
        put('${_uuid}8237462837462.jpg'),
        put('scaled_${_uuid}8237462837462.jpg'),
        put('image_picker_1B9A1D2C-33F4-4D7B-9D0E-0A1B2C3D4E5F-1234-000001A2B3C4D5E6.jpg'),
      ];
      Directory('${dir.path}/$_uuid2').createSync(); // copy failed: empty folder
      await cache().sweep();
      expect(files.where((f) => f.existsSync()), isEmpty);
      expect(dir.listSync(), isEmpty);
    });

    test('leaves everything else in the cache alone', () async {
      final files = [
        put('libCachedImageData/$_uuid.jpg'),
        put('WebView/Default/Cache/scaled_x.jpg'),
        put('com.google.android.gms.maps/data.bin'),
        put('$_uuid.jpg'),
        put('$_uuid.tmp'),
        put('my_scaled_photo.jpg'),
        put('image_picker_notes.txt'),
        put('$_uuid/one.jpg'), // two files: not a pick
        put('$_uuid/two.jpg'),
        put('$_uuid2/nested/one.jpg'), // a sub-folder: not a pick
        put('scaled_folder/keep.jpg'),
      ];
      await cache().sweep();
      expect(files.where((f) => !f.existsSync()), isEmpty);
    });

    test('never follows a link', () async {
      final outside = await Directory.systemTemp.createTemp('prila_outside');
      addTearDown(() => outside.delete(recursive: true));
      final target = File('${outside.path}/photo.jpg')..writeAsBytesSync([1]);
      if (Platform.isWindows) {
        // Symlinks need a special right on Windows; a folder junction does not (Dart lists it as a Link too).
        final r = Process.runSync('cmd', ['/c', 'mklink', '/J', _uuid, outside.path], workingDirectory: dir.path);
        expect(r.exitCode, 0, reason: '${r.stderr}');
      } else {
        Link('${dir.path}/$_uuid').createSync(outside.path);
        Link('${dir.path}/scaled_a.jpg').createSync(target.path);
      }
      await cache().sweep();
      expect(target.existsSync(), isTrue);
    });

    test('keeps picked photos until released, and drops the full-size original at once', () async {
      final paths = ['scaled_front.jpg', '$_uuid2/back.jpg']; // the second was returned unscaled
      final c = cache(picker: _Picker(() async {
        put('$_uuid/front.jpg');
        return XFile(put(paths.removeAt(0)).path);
      }));
      final front = (await c.pick(source: ImageSource.gallery))!;
      final back = (await c.pick(source: ImageSource.gallery))!;
      await c.sweep();
      expect(front.existsSync() && back.existsSync(), isTrue);
      expect(Directory('${dir.path}/$_uuid').existsSync(), isFalse);

      await c.release([front, null]);
      expect(front.existsSync(), isFalse);
      expect(back.existsSync(), isTrue);
      await c.release([back]);
      expect(dir.listSync(), isEmpty);
    });

    test('a pick in progress is not touched; a failed one is cleaned and still reports its error', () async {
      final gate = Completer<XFile?>();
      final c = cache(picker: _Picker(() => gate.future));
      final pick = c.pick(source: ImageSource.camera);
      final f = put('${_uuid}123.jpg');
      final d = put('$_uuid/a.jpg');
      await c.sweep();
      expect(f.existsSync() && d.existsSync(), isTrue);
      gate.completeError(StateError('camera'));
      await expectLater(pick, throwsStateError);
      await c.sweep();
      expect(dir.listSync(), isEmpty);
    });

    test('start-up deletes the photo of an interrupted pick', () async {
      final lost = put('lost.jpg');
      final original = put('${_uuid}123.jpg');
      await cache(
        lostData: () async => LostDataResponse(file: XFile(lost.path), files: [XFile(lost.path)]),
      ).cleanAtStartup();
      expect(lost.existsSync() || original.existsSync(), isFalse);
    });

    test('a missing plugin or folder never throws, and the folder is still cleaned', () async {
      final f = put('scaled_a.jpg');
      await cache(lostData: () async => throw StateError('no plugin')).cleanAtStartup();
      expect(f.existsSync(), isFalse);
      await PickerCache(directory: () async => Directory('${dir.path}/gone')).sweep();
      await PickerCache(directory: () async => throw StateError('no plugin')).sweep();
      await PickerCache().cleanAtStartup(); // desktop / tests: nothing to clean
    });
  });

  group('Student ID screen', () {
    late _FakeCache cache;
    late _Student repo;

    Future<void> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      cache = _FakeCache();
      repo = _Student();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          secureStoreProvider.overrideWithValue(_Mem()),
          pickerCacheProvider.overrideWithValue(cache),
          studentRepositoryProvider.overrideWithValue(repo),
          accountProfileProvider.overrideWith((ref) async => null),
          bootstrapProvider.overrideWith(_Bootstrap.new),
        ],
        child: MaterialApp(
          theme: PrilaTheme.light(),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const StudentVerificationScreen()),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    AppLocalizations l10n(WidgetTester tester) =>
        AppLocalizations.of(tester.element(find.byType(StudentVerificationScreen)));

    Future<void> choose(WidgetTester tester, Finder box) async {
      await tester.tap(box);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text(l10n(tester).studentChooseGallery));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    Future<void> fill(WidgetTester tester) async {
      await choose(tester, find.text(l10n(tester).studentFrontTitle));
      await choose(tester, find.text(l10n(tester).studentBackTitle));
      await tester.enterText(find.byType(TextField), 'City College');
      await tester.pump();
    }

    Future<void> leave(WidgetTester tester) async {
      Navigator.of(tester.element(find.byType(StudentVerificationScreen))).pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('retake deletes only the replaced photo; leaving deletes the rest', (tester) async {
      await pump(tester);
      await fill(tester);
      expect(cache.released, isEmpty);
      await choose(tester, find.text(l10n(tester).studentRetake).first);
      expect(cache.released, ['scaled_1.jpg']);
      await leave(tester);
      expect(cache.released, ['scaled_1.jpg', 'scaled_3.jpg', 'scaled_2.jpg']);
    });

    testWidgets('same file on both sides: replacing one keeps it for the other', (tester) async {
      await pump(tester);
      cache.next = 'scaled_same.jpg';
      await fill(tester);
      cache.next = null;
      await choose(tester, find.text(l10n(tester).studentRetake).first);
      expect(cache.released, isEmpty);
    });

    testWidgets('failed upload: both photos stay for the retry, leftovers are swept', (tester) async {
      await pump(tester);
      await fill(tester);
      repo.onUpload = () async => throw const NetworkFailure();
      await tester.tap(find.text(l10n(tester).studentSubmit));
      await tester.pump();
      await tester.pump();
      expect(cache.sweeps, 1);
      expect(cache.released, isEmpty);
      await leave(tester);
      expect(cache.released, ['scaled_1.jpg', 'scaled_2.jpg']);
    });

    testWidgets('left during the upload: the photos go when it ends, not before', (tester) async {
      await pump(tester);
      await fill(tester);
      final gate = Completer<String>();
      repo.onUpload = () => gate.future;
      await tester.tap(find.text(l10n(tester).studentSubmit));
      await tester.pump();
      await leave(tester);
      expect(cache.released, isEmpty);
      gate.completeError(const NetworkFailure());
      await tester.pump();
      expect(cache.released, ['scaled_1.jpg', 'scaled_2.jpg']);
    });
  });
}
