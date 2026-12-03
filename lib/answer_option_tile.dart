import 'package:flutter/material.dart';

/// How an answer option looks: before answering, or after (correct answer,
/// the user's wrong pick, or another option).
enum AnswerState { idle, correct, wrong, dimmed }

/// One lettered answer option (A, B, C, D) in quiz and challenge modes.
class AnswerOptionTile extends StatelessWidget {
  final String label;
  final String text;
  final AnswerState state;
  final VoidCallback onTap;

  const AnswerOptionTile({
    super.key,
    required this.label,
    required this.text,
    required this.state,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (Color border, Color fill, IconData? icon) = switch (state) {
      AnswerState.correct => (
        Colors.green,
        Colors.green.withValues(alpha: 0.15),
        Icons.check_circle,
      ),
      AnswerState.wrong => (
        Colors.red,
        Colors.red.withValues(alpha: 0.12),
        Icons.cancel,
      ),
      AnswerState.dimmed => (scheme.outlineVariant, Colors.transparent, null),
      AnswerState.idle => (scheme.outline, Colors.transparent, null),
    };

    return Opacity(
      opacity: state == AnswerState.dimmed ? 0.55 : 1,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: state == AnswerState.idle ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: border.withValues(alpha: 0.15),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(text, style: const TextStyle(fontSize: 16)),
                ),
                if (icon != null) Icon(icon, color: border),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
