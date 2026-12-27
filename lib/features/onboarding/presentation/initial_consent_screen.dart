import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../services/telemetry/telemetry_service.dart';
import '../../app/presentation/legal_screen.dart';
import '../data/telemetry_consent_prompt.dart';
import 'telemetry_consent_sheet.dart';
import 'widgets/privacy_consent_card.dart';

class InitialConsentScreen extends StatelessWidget {
  final Widget nextScreen;

  const InitialConsentScreen({super.key, required this.nextScreen});

  Future<void> _acceptAndProceed(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasAcceptedConsent', true);
    await prefs.setString('acceptedLegalVersion', kCurrentLegalVersion);

    // Off unless the user says otherwise in the sheet below. Written before
    // asking so that a force-quit mid-question leaves telemetry disabled.
    await TelemetryService.instance.optOut();

    // Asked separately from the consent above, and only once the obligatory
    // part is settled: an optional choice bundled into a form the user has to
    // accept to use the app at all is hard to call freely given.
    if (context.mounted) {
      final optedIn = await showTelemetryConsentSheet(context) ?? false;
      if (optedIn) {
        await TelemetryService.instance.optIn();
      }
      await TelemetryConsentPrompt.instance.recordOnboardingAnswer(
        optedIn: optedIn,
      );
    }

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
      isUpdate: false,
      onAccept: () => _acceptAndProceed(context),
    );
  }
}
