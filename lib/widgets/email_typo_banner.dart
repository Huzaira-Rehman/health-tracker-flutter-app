import 'package:flutter/material.dart';

import '../utils/app_themes.dart';
import '../utils/validators.dart';

/// Non-intrusive inline banner suggesting a likely domain typo correction.
/// Never silently replaces the user's input — only updates the field when the
/// user explicitly taps "Use `<suggestedEmail>`".
class EmailTypoBanner extends StatelessWidget {
  final EmailTypoSuggestion suggestion;
  final VoidCallback onUseSuggestion;

  const EmailTypoBanner({
    super.key,
    required this.suggestion,
    required this.onUseSuggestion,
  });

  static const Color _orange = Color(0xFFFF6536);

  @override
  Widget build(BuildContext context) {
    final dark = AppColors.dynamicText(const Color(0xFF182235));
    final peach = AppColors.dynamicPeach(const Color(0xFFFFF3EC));

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: peach,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFD8C4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.warning_amber_rounded,
              color: _orange,
              size: 18,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  suggestion.message,
                  style: TextStyle(
                    color: dark,
                    fontSize: 12,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: onUseSuggestion,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      'Use ${suggestion.suggestedEmail}',
                      style: const TextStyle(
                        color: _orange,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        decoration: TextDecoration.underline,
                        decorationColor: _orange,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows a confirmation dialog before sending an email request when a common
/// mistyped domain is detected. Returns `true` only if the user explicitly
/// corrects to the suggested email or (for check-only domains like `.co`)
/// confirms keeping the typed address.
///
/// The returned `String?` is the email address to proceed with, or `null` if
/// the user cancelled to edit the email manually.
Future<String?> confirmEmailTypoDialog(
  BuildContext context, {
  required String typedEmail,
  required EmailTypoSuggestion suggestion,
}) {
  final dark = AppColors.dynamicText(const Color(0xFF182235));
  final muted = AppColors.dynamicMuted(const Color(0xFF65718A));
  const orange = Color(0xFFFF6536);

  return showDialog<String>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: AppColors.dynamicCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: Text(
          suggestion.checkOnly
              ? 'Check your email domain'
              : 'Possible email typo',
          style: TextStyle(
            color: dark,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          suggestion.checkOnly
              ? 'You entered $typedEmail.\n\nPlease check whether you meant ${suggestion.suggestedEmail}.'
              : 'You entered $typedEmail.\n\nDid you mean ${suggestion.suggestedEmail}? Please correct the address before continuing.',
          style: TextStyle(
            color: muted,
            fontSize: 13,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, null),
            child: Text(
              'Edit email',
              style: TextStyle(color: dark),
            ),
          ),
          if (suggestion.checkOnly)
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, typedEmail),
              child: Text(
                'Keep typed',
                style: TextStyle(color: muted),
              ),
            ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(dialogContext, suggestion.suggestedEmail),
            style: ElevatedButton.styleFrom(
              backgroundColor: orange,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Use ${suggestion.suggestedDomain}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      );
    },
  );
}
