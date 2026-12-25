import 'dart:io';

import 'package:dio/dio.dart';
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
