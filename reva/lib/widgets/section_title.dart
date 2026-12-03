import 'package:flutter/material.dart';
import '../theme/reva_theme.dart';

/// A page or section heading in the website's style: a blue-to-snow accent
/// bar, bold uppercase navy text and a hairline underneath.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.padding = const EdgeInsets.fromLTRB(20, 24, 20, 16)});

  final String text;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Container(
        padding: const EdgeInsets.only(bottom: 14),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: RevaTheme.border)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 4,
              height: 30,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [RevaTheme.primary, RevaTheme.snow],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text.toUpperCase(),
                style: const TextStyle(
                  color: RevaTheme.navy,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
