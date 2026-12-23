import 'package:flutter/material.dart';

enum FeedbackType { success, error, info, warning }

class FeedbackAction {
  final String text;
  final VoidCallback? onPressed;
  final bool destructive;
  final bool outlined;

  const FeedbackAction({
    required this.text,
    this.onPressed,
    this.destructive = false,
    this.outlined = false,
  });
}

Future<void> showFeedbackDialog(
  BuildContext context, {
  required String title,
  required String message,
  FeedbackType type = FeedbackType.info,
  List<FeedbackAction>? actions,
}) {
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;

  final IconData icon;
  final Color iconColor;
  switch (type) {
    case FeedbackType.success:
      icon = Icons.check_circle_rounded;
      iconColor = const Color(0xFF10B981);
      break;
    case FeedbackType.error:
      icon = Icons.error_rounded;
      iconColor = scheme.error;
      break;
    case FeedbackType.warning:
      icon = Icons.warning_rounded;
      iconColor = scheme.secondary;
      break;
    case FeedbackType.info:
      icon = Icons.info_rounded;
      iconColor = scheme.primary;
      break;
  }

  final effectiveActions =
      actions ?? const [FeedbackAction(text: 'OK')];

  return showDialog<void>(
    context: context,
    builder: (dialogCtx) => Dialog(
      backgroundColor: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 40, color: iconColor),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: effectiveActions.map((action) {
                  void handleTap() {
                    Navigator.of(dialogCtx).pop();
                    action.onPressed?.call();
                  }

                  if (action.outlined) {
                    return OutlinedButton(
                      onPressed: handleTap,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(100, 44),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(action.text),
                    );
                  }
                  return FilledButton(
                    onPressed: handleTap,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(100, 44),
                      shape: const StadiumBorder(),
                      backgroundColor:
                          action.destructive ? scheme.error : scheme.primary,
                      foregroundColor:
                          action.destructive ? scheme.onError : scheme.onPrimary,
                    ),
                    child: Text(action.text),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogCtx) {
      final scheme = Theme.of(dialogCtx).colorScheme;
      return AlertDialog(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: destructive ? scheme.error : scheme.primary,
              foregroundColor: destructive ? scheme.onError : scheme.onPrimary,
              minimumSize: const Size(88, 40),
            ),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return result == true;
}
