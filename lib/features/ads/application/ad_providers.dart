import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/features/ads/data/ads_repository.dart';
import 'package:customer/features/ads/domain/ad_banner.dart';

/// The district ads are targeted by: the rider's current city from bootstrap (null while loading = untargeted ads only).
final adDistrictProvider = Provider<String?>((ref) {
  final b = ref.watch(bootstrapProvider).valueOrNull;
  final name = b?.cityName?.trim();
  if (name != null && name.isNotEmpty) return name;
  final slug = b?.citySlug?.trim();
  return (slug == null || slug.isEmpty) ? null : slug;
});

typedef AdQuery = ({AdSlot slot, String? district, String lang});

final activeAdsProvider = FutureProvider.autoDispose.family<List<AdBanner>, AdQuery>(
  (ref, q) => ref.watch(adsRepositoryProvider).fetchActive(q.slot, district: q.district, lang: q.lang),
);

/// How a creative is drawn. Overridable so tests never touch the network or the image cache database.
typedef AdImageBuilder = Widget Function(String url, {required VoidCallback onLoaded, required VoidCallback onError});

final adImageBuilderProvider = Provider<AdImageBuilder>(
  (ref) => (url, {required onLoaded, required onError}) => CachedNetworkImage(
    imageUrl: url,
    fit: BoxFit.cover,
    fadeInDuration: const Duration(milliseconds: 120),
    imageBuilder: (context, provider) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onLoaded());
      return Image(image: provider, fit: BoxFit.cover);
    },
    placeholder: (_, _) => const SizedBox.expand(),
    errorWidget: (_, _, _) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onError());
      return const SizedBox.shrink();
    },
  ),
);
