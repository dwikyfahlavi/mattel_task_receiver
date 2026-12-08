import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../l10n/generated/app_localizations.dart';
import '../layout/device_profile.dart';
import '../version_text.dart';
import 'app_button.dart';
import 'status_widgets.dart';

/// Blocking "restart to update" screen (D-29). A Shorebird patch has been
/// downloaded in the background; it only runs after a restart, so the app
/// cannot be used until the user restarts it. Shows the installed version and
/// the patch now running and the one that starts after the restart.
///
/// Not dismissible. Where the app cannot restart itself (iOS), it tells the
/// user to close and reopen the app instead of offering the button.
class PatchRestartScreen extends StatefulWidget {
  const PatchRestartScreen({
    required this.onRestart,
    required this.canRestartItself,
    this.appVersion,
    this.buildNumber,
    this.currentPatch,
    this.nextPatch,
    this.failureDelay = const Duration(seconds: 3),
    super.key,
  });

  /// Android confirms the restart before it kills the process, so the
  /// failure message only appears if the app is still alive after this.
  final Duration failureDelay;

  /// Restarts the process. Completes only if the restart did not happen.
  final Future<void> Function() onRestart;
  final bool canRestartItself;
  final String? appVersion;
  final int? buildNumber;
  final int? currentPatch;
  final int? nextPatch;

  @override
  State<PatchRestartScreen> createState() => _PatchRestartScreenState();
}

class _PatchRestartScreenState extends State<PatchRestartScreen> {
  bool _restarting = false;
  bool _failed = false;

  Future<void> _restart() async {
    if (_restarting) return;
    setState(() {
      _restarting = true;
      _failed = false;
    });
    await widget.onRestart();
    await Future<void>.delayed(widget.failureDelay);
    // Still alive: the platform refused or the restart did not happen.
    if (mounted) {
      setState(() {
        _restarting = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final theme = Theme.of(context).textTheme;
    final watch = context.isWatch;

    final version =
        releaseVersionText(widget.appVersion, widget.buildNumber) ??
        l10n.patchUnknown;

    final details = Container(
      width: double.infinity,
      padding: EdgeInsets.all(watch ? 10 : 14),
      decoration: BoxDecoration(
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(AppShape.cardRadius),
      ),
      child: Column(
        children: [
          _DetailRow(label: l10n.patchAppVersion, value: version),
          const SizedBox(height: 8),
          _DetailRow(
            label: l10n.patchCurrent,
            value: widget.currentPatch == null
                ? l10n.patchNone
                : '${widget.currentPatch}',
          ),
          const SizedBox(height: 8),
          _DetailRow(
            label: l10n.patchNext,
            value: widget.nextPatch == null
                ? l10n.patchUnknown
                : '${widget.nextPatch}',
            highlight: true,
          ),
        ],
      ),
    );

    final action = widget.canRestartItself
        ? AppButton(
            label: l10n.patchRestartButton,
            icon: LucideIcons.rotateCw,
            loading: _restarting,
            onPressed: _restart,
          )
        : NoticeBanner(message: l10n.patchReopenApp, tone: NoticeTone.warning);

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!watch) ...[
          Icon(LucideIcons.download, size: 48, color: c.primary),
          const SizedBox(height: 16),
        ],
        Text(
          l10n.patchTitle,
          style: watch ? theme.titleLarge : theme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        SizedBox(height: watch ? 4 : 8),
        Text(
          l10n.patchBody,
          textAlign: TextAlign.center,
          style: theme.bodyMedium?.copyWith(color: c.textMuted),
        ),
        SizedBox(height: watch ? 10 : 20),
        details,
        if (_failed) ...[
          const SizedBox(height: 12),
          NoticeBanner(
            message: l10n.patchRestartFailed,
            tone: NoticeTone.blocking,
          ),
        ],
      ],
    );

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: watch
              // Watch: content scrolls, the action stays pinned (A.3).
              ? Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                        child: content,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                      child: action,
                    ),
                  ],
                )
              : Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: MaxWidth(
                      maxWidth: 440,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [content, const SizedBox(height: 20), action],
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final theme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.bodyMedium?.copyWith(color: c.textMuted),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: highlight ? c.primary : c.text,
            ),
          ),
        ),
      ],
    );
  }
}
