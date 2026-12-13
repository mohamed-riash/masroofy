import 'package:masroofy/core/ui.dart';
import 'package:masroofy/services/update_service.dart';
import 'package:masroofy/ui/common/app_scope.dart';
import 'package:url_launcher/url_launcher.dart';

/// Shows the "new version" dialog for [update].
///
/// A required update cannot be dismissed: the only way out is the download
/// page. Otherwise "Later" snoozes this version for a few days.
Future<void> showUpdateDialog(
  BuildContext context,
  AppUpdate update,
  UpdateService service,
) async {
  final s = context.s;
  final required = update.isRequired;
  await service.markSeen(update);
  if (!context.mounted) return;

  Future<void> open(BuildContext ctx) async {
    var opened = false;
    try {
      opened = await launchUrl(Uri.parse(update.url),
          mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!opened && ctx.mounted) ctx.toast(s.couldNotOpenLink, error: true);
    // A required update keeps the dialog up for when the user comes back.
    if (!required && ctx.mounted) Navigator.pop(ctx, false);
  }

  // CHANGELOG notes are written in English only.
  final notes = s.isArabic ? '' : update.notes;

  final later = await showDialog<bool>(
    context: context,
    barrierDismissible: !required,
    builder: (ctx) => PopScope(
      canPop: !required,
      child: AlertDialog(
        icon: Icon(Icons.system_update_rounded,
            size: 36, color: ctx.colors.primary),
        title: Text(s.updateAvailableTitle(update.version)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(required ? s.updateRequiredBody : s.updateAvailableBody),
              if (notes.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(s.whatsNew, style: ctx.text.titleSmall),
                const SizedBox(height: 4),
                Text(notes,
                    textDirection: TextDirection.ltr,
                    style: ctx.text.bodySmall),
              ],
            ],
          ),
        ),
        actions: [
          if (!required)
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.later),
            ),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
            onPressed: () => open(ctx),
            icon: const Icon(Icons.download_rounded),
            label: Text(s.updateNow),
          ),
        ],
      ),
    ),
  );
  // "Later" or tapping outside; not after opening the download page.
  if (later != false) await service.snooze(update);
}
