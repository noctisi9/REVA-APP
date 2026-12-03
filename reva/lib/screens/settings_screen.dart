import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/reva_theme.dart';
import '../widgets/section_title.dart';
import 'legal/cookies_screen.dart';
import 'legal/privacy_screen.dart';
import 'legal/terms_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.authService});

  final AuthService authService;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const SectionTitle('Settings'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Container(
            decoration: BoxDecoration(
              color: RevaTheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: RevaTheme.border),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _row(
                    context,
                    label: 'Terms & Conditions',
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const TermsScreen())),
                  ),
                  const Divider(),
                  _row(
                    context,
                    label: 'Privacy Policy',
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const PrivacyScreen())),
                  ),
                  const Divider(),
                  _row(
                    context,
                    label: 'Cookies Policy',
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const CookiesScreen())),
                  ),
                  const Divider(),
                  _row(
                    context,
                    label: 'Sign out',
                    color: RevaTheme.danger,
                    chevron: false,
                    onTap: authService.signOut,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _row(
    BuildContext context, {
    required String label,
    required VoidCallback onTap,
    Color color = RevaTheme.navy,
    bool chevron = true,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      title: Text(
        label,
        style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w700),
      ),
      trailing: chevron
          ? const Icon(Icons.chevron_right, color: RevaTheme.textSecondary)
          : null,
      onTap: onTap,
    );
  }
}
