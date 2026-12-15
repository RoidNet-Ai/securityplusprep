import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/billing/billing.dart';
import '../paywall/paywall_page.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';

class DisclaimerPage extends ConsumerWidget {
  const DisclaimerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accepted = ref.watch(progressProvider).disclaimerAccepted;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('disclaimerTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Icon(Icons.verified_user_outlined,
              size: 48, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 16),
          Text(context.tr('disclaimerBody'),
              style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 24),
          if (!accepted)
            FilledButton(
              onPressed: () async {
                final router = GoRouter.of(context);
                final notifier = ref.read(progressProvider.notifier);
                final billingNotifier = ref.read(billingProvider.notifier);
                final firstShown = ref.read(progressProvider).firstPaywallShown;
                await notifier.acceptDisclaimer();
                router.go('/home');
                if (firstShown) return;
                // The one post-onboarding paywall, at most once, and never
                // to a subscriber: wait for the first entitlement check to
                // settle (cached Pro already counts) before deciding.
                // After the timeout the gate is fail-closed.
                try {
                  await billingNotifier
                      .ensureReady()
                      .timeout(const Duration(seconds: 10));
                } catch (_) {}
                final billing = ref.read(billingProvider);
                await notifier.markPaywall(first: true);
                if (billing.gating) {
                  router.push('/paywall',
                      extra: const PaywallArgs(
                          source: PaywallSource.onboarding));
                }
              },
              child: Text(context.tr('disclaimerAccept')),
            ),
        ],
      ),
    );
  }
}
