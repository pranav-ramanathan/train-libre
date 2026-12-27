import 'dart:io';

import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../generated/app_localizations.dart';
import '../../../../widgets/common/app_button.dart';
import '../../../../widgets/common/summary_card.dart';

class WelcomeSlide extends StatelessWidget {
  final bool isRestoring;
  final VoidCallback onContinue;
  final VoidCallback onRestore;
  final VoidCallback? onRestoreICloud;
  final bool hasICloudBackup;

  const WelcomeSlide({
    super.key,
    required this.isRestoring,
    required this.onContinue,
    required this.onRestore,
    this.onRestoreICloud,
    this.hasICloudBackup = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final features = [
      (
        'dumbbell',
        l10n.onboardingFeatureWorkoutTitle,
        l10n.onboardingFeatureWorkoutBody,
      ),
      (
        'apple',
        l10n.onboardingFeatureNutritionTitle,
        l10n.onboardingFeatureNutritionBody,
      ),
      (
        'chart',
        l10n.onboardingFeatureTdeeTitle,
        l10n.onboardingFeatureTdeeBody,
      ),
      (
        null,
        l10n.onboardingFeaturePrivacyTitle,
        l10n.onboardingFeaturePrivacyBody,
      ),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SummaryCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Image.asset(
                          'assets/upstride/shoe.png',
                          width: 72,
                          height: 72,
                          filterQuality: FilterQuality.none,
                          excludeFromSemantics: true,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              l10n.onboardingWelcomeTitle,
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontFamily: 'Headline Serif',
                                fontWeight: FontWeight.normal,
                                fontSize: 33,
                                letterSpacing: -0.9,
                                height: 1.1,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    AppButton.primary(
                      key: const Key('onboarding_continue_setup_button'),
                      onPressed: isRestoring ? null : onContinue,
                      label: l10n.onboardingContinueSetup,
                      icon: LucideIcons.user,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.onboardingSettingsHint,
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              SummaryCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                child: Column(
                  children: [
                    for (final (asset, title, description) in features)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            if (asset != null)
                              Image.asset(
                                'assets/upstride/$asset.png',
                                width: 36,
                                height: 36,
                                filterQuality: FilterQuality.none,
                                excludeFromSemantics: true,
                              )
                            else
                              SizedBox(
                                width: 36,
                                child: Icon(
                                  LucideIcons.shield_check,
                                  color: theme.colorScheme.primary,
                                  size: 28,
                                ),
                              ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    description,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: muted,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              AppButton.secondary(
                onPressed: isRestoring ? null : onRestore,
                label: isRestoring
                    ? l10n.onboardingRestoreImporting
                    : l10n.onboardingRestoreFromBackup,
                icon: LucideIcons.folder_open,
              ),
              if ((Platform.isIOS || Platform.isMacOS) &&
                  onRestoreICloud != null) ...[
                const SizedBox(height: 10),
                AppButton.secondary(
                  onPressed: isRestoring ? null : onRestoreICloud,
                  label: hasICloudBackup
                      ? '${l10n.onboardingRestoreFromICloud} ✓'
                      : l10n.onboardingRestoreFromICloud,
                  icon: LucideIcons.cloud_download,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
