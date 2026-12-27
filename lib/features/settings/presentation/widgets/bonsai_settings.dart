import 'package:flutter/foundation.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../generated/app_localizations.dart';
import '../../../../services/bonsai_service.dart';
import '../../../../widgets/common/app_button.dart';
import '../../../app/presentation/widgets/glass_bottom_menu.dart';

/// A download belongs to this provider screen, even while scrolled offscreen.
class BonsaiSettings extends StatefulWidget {
  const BonsaiSettings({
    required this.service,
    required this.onTest,
    required this.isTesting,
    super.key,
  });

  final BonsaiService service;
  final VoidCallback onTest;
  final bool isTesting;

  @override
  State<BonsaiSettings> createState() => _BonsaiSettingsState();
}

class _BonsaiSettingsState extends State<BonsaiSettings>
    with AutomaticKeepAliveClientMixin {
  bool? _installed;
  int? _percent;
  bool _cancelled = false;
  String? _error;

  @override
  bool get wantKeepAlive => _percent != null;

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void dispose() {
    if (_percent != null && !_cancelled) widget.service.cancelDownload();
    super.dispose();
  }

  Future<void> _check() async {
    try {
      final installed = await widget.service.isInstalled();
      if (mounted) setState(() => _installed = installed);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not check model storage.');
    }
  }

  Future<void> _download() async {
    setState(() {
      _percent = 0;
      _cancelled = false;
      _error = null;
    });
    updateKeepAlive();
    try {
      await widget.service.download(
        onProgress: (progress) {
          final percent = (progress * 100).floor().clamp(0, 100);
          if (mounted && _percent != percent) {
            setState(() => _percent = percent);
          }
        },
      );
    } catch (_) {
      if (!_cancelled) {
        _error = 'Download failed. Check your connection and available storage, then try again.';
      }
    } finally {
      if (mounted) await _check();
      if (mounted) {
        setState(() => _percent = null);
        updateKeepAlive();
      }
    }
  }

  Future<void> _remove() async {
    final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final confirmed = await showDeleteConfirmation(
      context,
      title: 'Remove Bonsai 2 9B?',
      content: isIos
          ? 'This removes only the model from this app. Your logs and any Bionic downloads stay on your device.'
          : 'This removes only the on-device model from this app. Your workout and nutrition logs stay on your device.',
    );
    if (!mounted || !confirmed) return;
    setState(() {
      _installed = null;
      _error = null;
    });
    try {
      await widget.service.remove();
      if (mounted) setState(() => _installed = false);
    } catch (_) {
      if (mounted) {
        setState(() {
          _installed = true;
          _error = 'Could not remove the model. Try again after any active requests finish.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null)
          Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
        if (_percent != null) ...[
          Text(
            _cancelled
                ? 'Cancelling…'
                : _percent == 100
                ? 'Verifying model…'
                : 'Downloading Bonsai 2 9B · $_percent%',
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: _percent! / 100),
          TextButton(
            onPressed: _cancelled
                ? null
                : () {
                    setState(() => _cancelled = true);
                    widget.service.cancelDownload();
                  },
            child: Text(l10n.cancel),
          ),
        ] else if (_installed == true) ...[
          AppButton.secondary(
            label: l10n.aiTestConnection,
            onPressed: widget.isTesting ? null : widget.onTest,
            isLoading: widget.isTesting,
          ),
          TextButton(
            onPressed: widget.isTesting ? null : _remove,
            child: const Text('Remove model · 2.56 GB'),
          ),
        ] else if (_installed == false) ...[
          Text(
            !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
                ? 'Bionic stores its models separately. Download a copy for this app over Wi-Fi and keep this screen open until verification finishes.'
                : 'Download an on-device copy for this app over Wi-Fi and keep this screen open until verification finishes.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          AppButton.primary(
            label: 'Download · 2.56 GB',
            icon: LucideIcons.download,
            onPressed: _download,
          ),
        ] else if (_error != null)
          TextButton(
            onPressed: () {
              setState(() => _error = null);
              _check();
            },
            child: Text(l10n.retry),
          )
        else
          const LinearProgressIndicator(),
      ],
    );
  }
}
