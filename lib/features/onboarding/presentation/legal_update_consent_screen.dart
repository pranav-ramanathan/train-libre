import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../services/telemetry/telemetry_service.dart';
import '../../app/presentation/legal_screen.dart';
import '../data/telemetry_consent_prompt.dart';
import 'telemetry_consent_sheet.dart';
import 'widgets/privacy_consent_card.dart';

/// Re-consent screen displayed when the Privacy Policy or Terms of Service
/// have been updated to a new version (e.g. v1.6).
class LegalUpdateConsentScreen extends StatelessWidget {
  final Widget nextScreen;

  const LegalUpdateConsentScreen({super.key, required this.nextScreen});

  Future<void> _acceptAndProceed(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasAcceptedConsent', true);
    final isOptedIn = await TelemetryService.instance.isOptedIn();
    if (!context.mounted) return;
    if (!isOptedIn) {
      final optedIn = await showTelemetryConsentSheet(context) ?? false;
      if (optedIn) {
        await TelemetryService.instance.optIn();
      }
      // This update prompt also counts as the optional follow-up, avoiding a
      // second reminder immediately after the user has made a choice.
      await TelemetryConsentPrompt.instance.markFollowUpShown();
    }
    await prefs.setString('acceptedLegalVersion', kCurrentLegalVersion);

    if (context.mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, _, _) => nextScreen,
          transitionsBuilder: (_, anim, _, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PrivacyConsentCard(
      isUpdate: true,
      onAccept: () => _acceptAndProceed(context),
    );
  }
}
