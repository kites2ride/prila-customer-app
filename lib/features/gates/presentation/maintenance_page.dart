import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/gates/presentation/back_to_ride_button.dart';
import 'package:customer/l10n/app_localizations.dart';

class MaintenancePage extends ConsumerWidget {
  const MaintenancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final cfg = ref.watch(bootstrapProvider).valueOrNull;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(l10n.maintenanceTitle, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              Text(cfg?.maintenanceMessage ?? l10n.maintenanceBody, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              PrilaButton(
                label: l10n.retry,
                onPressed: () => ref.read(bootstrapProvider.notifier).refresh(),
              ),
              // A live ride stays reachable during maintenance (tracking, SOS, chat).
              const BackToRideButton(),
            ],
          ),
        ),
      ),
    );
  }
}
