import 'dart:async';
import 'package:flutter/material.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/data/models/journal_models.dart';

/// Soft banner displayed temporarily after completing a day's stream.
class DayCompletedBanner extends StatelessWidget {
  const DayCompletedBanner({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = BreezeColors.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        color: colors.streakAccent.withValues(alpha: 0.12),
        child: Text(
          'Day completed ✨ — you can still add thoughts anytime.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: colors.streakAccent,
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
  }
}

/// Confirmation dialog for deleting multiple selected entries.
Future<bool> confirmBulkDeleteDialog(BuildContext context, int count) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Delete $count thoughts?'),
      content: const Text('You can still undo right after deleting.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return confirmed == true;
}

/// Shows a 4-second Undo SnackBar for deleted entries and triggers [onPermanent]
/// if the user does not undo before dismissal.
void showUndoDeleteSnackBar(
  BuildContext context, {
  required List<JournalEntry> deleted,
  required VoidCallback onUndo,
  required Future<void> Function(Set<String> mediaPaths) onPermanent,
}) {
  final mediaPaths =
      deleted.expand((e) => e.media.map((m) => m.relativePath)).toSet();

  final messenger = ScaffoldMessenger.of(context)..clearSnackBars();
  final controller = messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 4),
      content: Text(
        deleted.length == 1
            ? 'Thought deleted'
            : '${deleted.length} thoughts deleted',
      ),
      action: SnackBarAction(
        label: 'Undo',
        onPressed: onUndo,
      ),
    ),
  );

  unawaited(
    controller.closed.then((reason) {
      if (reason != SnackBarClosedReason.action && mediaPaths.isNotEmpty) {
        return onPermanent(mediaPaths);
      }
      return Future<void>.value();
    }),
  );
}
