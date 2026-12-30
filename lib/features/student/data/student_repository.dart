import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/network/api_client.dart';

final studentRepositoryProvider = Provider<StudentRepository>(
  (ref) => StudentRepository(ref.watch(dioProvider)),
);

/// Student ID verification. Photos go straight to private storage through a presigned URL
/// (same pipeline as pilot KYC); the API only receives the storage keys.
class StudentRepository {
  StudentRepository(this._dio);
  final Dio _dio;

  static const _types = {'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'webp': 'image/webp'};

  /// Body of `POST /uploads/presign`. `sizeBytes` is signed into the URL as Content-Length, so the
  /// PUT body must be exactly this long.
  static Map<String, dynamic> presignBody({required String type, required String ext, required int sizeBytes}) => {
        'folder': 'student',
        'contentType': type,
        'extension': _types.containsKey(ext) ? ext : 'jpg',
        'sizeBytes': sizeBytes,
      };

  /// The presigned PUT target must be https (the photo is a college ID). Debug builds also allow plain
  /// http to a local storage emulator (localhost / Android emulator host) for development.
  static bool isSafeUploadUrl(String? raw, {bool release = kReleaseMode}) {
    final uri = raw == null ? null : Uri.tryParse(raw);
    if (uri == null || uri.host.isEmpty || uri.userInfo.isNotEmpty) return false;
    if (uri.scheme == 'https') return true;
    const devHosts = {'localhost', '127.0.0.1', '10.0.2.2'};
    return !release && uri.scheme == 'http' && devHosts.contains(uri.host);
  }

  Future<String> uploadPhoto(File file) async {
    final ext = file.path.split('.').last.toLowerCase();
    final type = _types[ext] ?? 'image/jpeg';
    try {
      final bytes = await file.readAsBytes();
      final presign = await _dio.post<Map<String, dynamic>>(
        '/uploads/presign',
        data: presignBody(type: type, ext: ext, sizeBytes: bytes.length),
      );
      final data = presign.data ?? {};
      final uploadUrl = data['uploadUrl'] as String?;
      final key = data['key'] as String?;
      if (uploadUrl == null || key == null) throw StateError('Presign failed');
      if (!isSafeUploadUrl(uploadUrl)) throw StateError('Presign returned an insecure upload URL');
      await Dio().put<void>(
        uploadUrl,
        data: Stream.fromIterable([bytes]),
        options: Options(headers: {Headers.contentTypeHeader: type, Headers.contentLengthHeader: bytes.length}),
      );
      return key;
    } catch (e) {
      throw mapDioError(e);
    }
  }

  /// `POST /rider/student-verification`. The server sets the status to pending.
  Future<void> submit({required String collegeName, required String frontKey, required String backKey}) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        '/rider/student-verification',
        data: {'collegeName': collegeName, 'frontKey': frontKey, 'backKey': backKey},
      );
    } catch (e) {
      throw mapDioError(e);
    }
  }
}
