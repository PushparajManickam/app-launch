import 'package:material_ui/material_ui.dart';

/// Asks before something is lost. True if the user chooses [goAhead].
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String keep,
  required String goAhead,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actionsPadding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        actionsOverflowButtonSpacing: 12,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(keep),
          ),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(goAhead),
          ),
        ],
      ),
    ) ??
    false;
