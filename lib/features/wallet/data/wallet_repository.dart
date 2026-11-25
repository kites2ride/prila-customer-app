import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/network/api_client.dart';
import 'package:customer/features/wallet/domain/wallet_summary.dart';

final walletRepositoryProvider = Provider<WalletRepository>((ref) => WalletRepository(ref.watch(dioProvider)));

class WalletRepository {
  WalletRepository(this._dio);
  final Dio _dio;

  /// `GET /rider/wallet` → `{ creditsPaise, promos[], referral{code,rewardPaise}, rider{name,rating} }`.
  Future<WalletSummary> fetch() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/rider/wallet');
      return WalletSummary.fromJson(res.data ?? const {});
    } catch (e) {
      throw mapDioError(e);
    }
  }

  /// `POST /rider/referral/apply { code }` — the server validates; any failure surfaces as an error.
  Future<void> applyReferral(String code) async {
    try {
      await _dio.post<Map<String, dynamic>>('/rider/referral/apply', data: {'code': code});
    } catch (e) {
      throw mapDioError(e);
    }
  }
}

/// Wallet data for the Wallet and Account tabs.
///
/// Server-driven: with the `wallet` flag off (default) nothing is requested and the screens show
/// their empty states. Any failure also falls back to empty — these screens never show an error wall.
final walletSummaryProvider = FutureProvider.autoDispose<WalletSummary>((ref) async {
  final flags = ref.watch(bootstrapProvider).valueOrNull?.flags ?? const <String, bool>{};
  if (flags['wallet'] != true) return WalletSummary.empty;
  try {
    return await ref.read(walletRepositoryProvider).fetch();
  } catch (_) {
    return WalletSummary.empty;
  }
});
