import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/reva_theme.dart';
import '../widgets/page_hero.dart';
import 'resource_directory_screen.dart';

/// Discussion intentionally lives off-platform on Facebook (existing
/// moderation tools) rather than as in-app comments — see REVA's
/// content-safety decision. In-app stays to reactions/saves only.
class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key, required this.facebookPageUrl});

  final String facebookPageUrl;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        PageHero(
          badge: 'Safe Harbour',
          title: 'You Are',
          accent: 'Not Alone',
          intro: 'A private, trauma-informed community of survivors who truly '
              'understand complex trauma — because they\'ve lived it too. '
              'No performance, no judgment, no explanations required.',
          action: _FacebookButton(
            onTap: () => launchUrl(
              Uri.parse(facebookPageUrl),
              mode: LaunchMode.externalApplication,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Container(
            decoration: BoxDecoration(
              color: RevaTheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: RevaTheme.border),
              boxShadow: const [
                BoxShadow(color: Color(0x124169E1), blurRadius: 12, offset: Offset(0, 2)),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ResourceDirectoryScreen()),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0x144169E1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.support, color: RevaTheme.primary, size: 26),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Find support',
                              style: TextStyle(
                                color: RevaTheme.navy,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Crisis lines and trauma-informed care directory',
                              style: TextStyle(
                                color: RevaTheme.textSecondary,
                                fontSize: 12,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: RevaTheme.textSecondary),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FacebookButton extends StatelessWidget {
  const _FacebookButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: RevaTheme.facebook,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: const Color(0x33FFFFFF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.facebook, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              const Flexible(
                child: Text(
                  'Join Our Facebook Community',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
