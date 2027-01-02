import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

final pickerCacheProvider = Provider<PickerCache>((ref) => PickerCache());

/// Every photo pick goes through here, so the temporary copies `image_picker` leaves behind (full-size
/// ID photos included) can be deleted without touching a photo that is still needed.
///
/// What the plugin writes (image_picker_android 0.8.13+25, image_picker_ios 0.8.13+15):
///  - Android gallery: `<cacheDir>/<uuid>/<original name>`, never deleted by the plugin when it returns
///    a resized copy instead,
///  - Android camera: `<cacheDir>/<uuid><digits>.jpg`, left behind if the app is killed meanwhile,
///  - Android resized copy: `<cacheDir>/scaled_<name>`,
///  - iOS: `<tmp>/image_picker_<globally unique id>.<jpg|png|gif>`.
///
/// Only direct children of that directory with those names are deleted; links are never followed.
/// Nothing here throws except [pick], which passes on the picker's own error.
class PickerCache {
  PickerCache({
    ImagePicker? picker,
    @visibleForTesting Future<Directory?> Function()? directory,
    @visibleForTesting this._lostData,
  }) : _picker = picker ?? ImagePicker(),
       _directory = directory ?? _pluginDirectory;

  final ImagePicker _picker;
  final Future<Directory?> Function() _directory;
  final Future<LostDataResponse> Function()? _lostData;

  static const _uuid = '[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}';
  static final _uuidDir = RegExp('^$_uuid\$');
  static final _pickedFile = RegExp(
    '^(?:scaled_.+|$_uuid-?[0-9]+\\.jpg|image_picker_[0-9A-Fa-f-]{36,}\\.(?:jpg|png|gif))\$',
  );

  /// Photos handed out by [pick] and not yet passed to [release].
  final _held = <String>{};
  var _picking = 0;

  /// Null on any other platform (tests, desktop): the system temp folder there is not ours to clean.
  static Future<Directory?> _pluginDirectory() async {
    if (Platform.isAndroid) return getTemporaryDirectory(); // Context.getCacheDir()
    if (Platform.isIOS) return Directory.systemTemp; // NSTemporaryDirectory(); path_provider gives Caches
    return null;
  }

  /// Picks a photo and keeps it until [release]. Null when the rider cancels.
  Future<File?> pick({required ImageSource source, double? maxWidth, int? imageQuality}) async {
    _picking++;
    try {
      final x = await _picker.pickImage(source: source, maxWidth: maxWidth, imageQuality: imageQuality);
      if (x == null) return null;
      _held.add(x.path);
      return File(x.path);
    } finally {
      _picking--;
      unawaited(sweep()); // the full-size original of a gallery pick
    }
  }

  /// These photos are no longer needed (uploaded, replaced or discarded): deletes them and any leftovers.
  Future<void> release(Iterable<File?> photos) async {
    final done = photos.nonNulls.toList();
    _held.removeAll(done.map((f) => f.path));
    for (final f in done) {
      await _delete(f);
    }
    await sweep();
  }

  /// App start. On Android also collects the photo of a pick that was cut short when the system killed the
  /// app: no screen is restored to show it, so it is deleted.
  Future<void> cleanAtStartup() async {
    try {
      final lostData = _lostData ?? (Platform.isAndroid ? _picker.retrieveLostData : null);
      if (lostData != null && _picking == 0) {
        final lost = await lostData();
        for (final x in lost.files ?? [?lost.file]) {
          if (_picking == 0 && !_inUse(x.path)) await _delete(File(x.path));
        }
      }
    } catch (_) {} // plugin missing, or no activity yet
    await sweep();
  }

  /// Deletes picker leftovers except photos still held. Does nothing while a pick is running (its files
  /// have no known name yet); the end of that pick sweeps again.
  Future<void> sweep() async {
    try {
      final dir = await _directory();
      if (dir == null || !await dir.exists()) return;
      await for (final e in dir.list(followLinks: false)) {
        final name = _name(e.path);
        if (e is File && _pickedFile.hasMatch(name)) {
          if (_picking > 0) return;
          if (!_inUse(e.path)) await _delete(e);
        } else if (e is Directory && _uuidDir.hasMatch(name)) {
          await _deletePickDir(e);
        }
      }
    } catch (_) {}
  }

  /// The plugin's per-pick folder holds one file at most. Anything else is not from the picker: left alone.
  Future<void> _deletePickDir(Directory dir) async {
    try {
      final entries = await dir.list(followLinks: false).toList();
      if (entries.length > 1 || entries.any((e) => e is! File)) return;
      if (_picking > 0 || entries.any((e) => _inUse(e.path))) return;
      for (final e in entries) {
        await _delete(e);
      }
      await dir.delete(); // not recursive
    } catch (_) {}
  }

  /// By folder + name, because Android can spell the same cache folder two ways (/data/data, /data/user/0).
  bool _inUse(String path) => _held.any((h) => _tail(h) == _tail(path));

  static List<String> _parts(String path) => path.split(RegExp(r'[/\\]'));
  static String _name(String path) => _parts(path).last;
  static String _tail(String path) => _parts(path).reversed.take(2).join('/');

  static Future<void> _delete(FileSystemEntity f) async {
    try {
      await f.delete();
    } catch (_) {} // already gone
  }
}
