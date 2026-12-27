import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../generated/app_localizations.dart';
import '../../../../widgets/common/app_button.dart';
import '../../../../widgets/common/summary_card.dart';
import '../../../app/presentation/legal_screen.dart';

/// The same explicit opt-in is required at first use and after policy updates.
class PrivacyConsentCard extends StatefulWidget {
  const PrivacyConsentCard({
    super.key,
    required this.isUpdate,
    required this.onAccept,
  });

  final bool isUpdate;
  final Future<void> Function() onAccept;

  @override
  State<PrivacyConsentCard> createState() => _PrivacyConsentCardState();
}

class _PrivacyConsentCardState extends State<PrivacyConsentCard> {
  bool _accepted = false;
  bool _processing = false;
  late final _legalLink = TapGestureRecognizer()..onTap = _openLegal;

  @override
  void dispose() {
    _legalLink.dispose();
    super.dispose();
  }

  void _openLegal() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const LegalScreen()));
  }

  Future<void> _proceed() async {
    if (_processing || !_accepted) return;
    setState(() => _processing = true);
    try {
      await widget.onAccept();
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final link = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.primary,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
    );
    final update = widget.isUpdate;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SummaryCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Image.asset(
                          'assets/upstride/shoe.png',
                          width: 54,
                          height: 54,
                          filterQuality: FilterQuality.none,
                          excludeFromSemantics: true,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              update
                                  ? l10n.welcome_back_updated_legal_title
                                  : l10n.welcome_privacy_title,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontFamily: 'Headline Serif',
                                fontWeight: FontWeight.normal,
                                fontSize: 28,
                                letterSpacing: -0.6,
                                height: 1.12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      update
                          ? l10n.legal_update_body(kCurrentLegalVersion)
                          : l10n.welcome_privacy_body,
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                    ),
                    TextButton(
                      onPressed: _openLegal,
                      child: Text(
                        '${l10n.legal_notice} & ${l10n.privacy_policy}',
                      ),
                    ),
                    const Divider(),
                    CheckboxListTile(
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      value: _accepted,
                      onChanged: _processing
                          ? null
                          : (value) =>
                                setState(() => _accepted = value ?? false),
                      title: Text(
                        update
                            ? l10n.i_agree_to_updated_privacy_policy(
                                kCurrentLegalVersion,
                              )
                            : l10n.i_agree_to_privacy_policy,
                        style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppButton.primary(
                      onPressed: _accepted && !_processing ? _proceed : null,
                      label: update
                          ? l10n.accept_and_continue
                          : l10n.accept_and_get_started,
                    ),
                    const SizedBox(height: 12),
                    Text.rich(
                      TextSpan(
                        text:
                            '${update ? l10n.by_tapping_accept_continue : l10n.by_tapping_accept} ',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                        children: [
                          TextSpan(
                            text: l10n.terms_of_service,
                            style: link,
                            recognizer: _legalLink,
                          ),
                          TextSpan(text: ' ${l10n.and_acknowledge} '),
                          TextSpan(
                            text: l10n.privacy_policy,
                            style: link,
                            recognizer: _legalLink,
                          ),
                          const TextSpan(text: '.'),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
