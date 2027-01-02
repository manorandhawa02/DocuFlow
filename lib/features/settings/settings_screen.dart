
import 'package:flutter/material.dart';

import '../../core/theme/theme_provider.dart';
import '../../core/theme/app_colors.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String selectedLanguage = 'English';

  Widget _sectionTitle(String title, Color textColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: textColor,
        ),
      ),
    );
  }

  Widget _settingsTile({
    required IconData icon,
    required String title,
    required Color surfaceColor,
    required Color textColor,
    required Color secondaryTextColor,
    required Color iconBackgroundColor,
    required Color iconColor,
    String? subtitle,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return Material(
      color: surfaceColor,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 5,
        ),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: iconBackgroundColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: iconColor,
            size: 21,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
        subtitle: subtitle == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: secondaryTextColor,
                  ),
                ),
              ),
        trailing: trailing ??
            Icon(
              Icons.chevron_right_rounded,
              color: secondaryTextColor,
              size: 23,
            ),
        onTap: onTap,
      ),
    );
  }

  Future<void> _selectLanguage() async {
    final language = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final colors = Theme.of(dialogContext).colorScheme;

        return SimpleDialog(
          backgroundColor: colors.surface,
          title: Text(
            'Select Language',
            style: TextStyle(color: colors.onSurface),
          ),
          children: [
            for (final lang in [
              'English',
              'Urdu',
              'Arabic',
              'Spanish',
              'French',
              'German',
            ])
              SimpleDialogOption(
                onPressed: () {
                  Navigator.pop(dialogContext, lang);
                },
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        lang,
                        style: TextStyle(
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                    if (selectedLanguage == lang)
                      Icon(
                        Icons.check_circle_rounded,
                        color: colors.primary,
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );

    if (language != null && mounted) {
      setState(() {
        selectedLanguage = language;
      });
    }
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature will be available soon.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDarkMode = theme.brightness == Brightness.dark;
    final themeController = ThemeProvider.of(context);

    final surfaceColor = colors.surface;
    final textColor = colors.onSurface;
    final secondaryTextColor = colors.onSurfaceVariant;

    final iconBackgroundColor = isDarkMode
        ? AppColors.darkSurfaceAlt
        : AppColors.primaryLight;

    final iconColor = isDarkMode
        ? AppColors.secondary
        : AppColors.primary;

    final borderColor = colors.outline;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,

      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),

      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
        children: [
          Text(
            'Customize your DocuFlow experience',
            style: TextStyle(
              fontSize: 13,
              color: secondaryTextColor,
            ),
          ),

          const SizedBox(height: 22),

          // Premium banner
          Container(
            padding: const EdgeInsets.all(19),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppColors.primary,
                  AppColors.primaryDark,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.workspace_premium_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),

                const SizedBox(width: 14),

                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DocuFlow Premium',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Explore additional document tools',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),

                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 17,
                  color: Colors.white,
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          _sectionTitle('Preferences', textColor),

          // Preferences container
          Container(
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                _settingsTile(
                  icon: Icons.language_rounded,
                  title: 'Language',
                  subtitle: selectedLanguage,
                  surfaceColor: surfaceColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                  iconBackgroundColor: iconBackgroundColor,
                  iconColor: iconColor,
                  onTap: _selectLanguage,
                ),

                Divider(
                  height: 1,
                  indent: 70,
                  color: theme.dividerTheme.color,
                ),

                _settingsTile(
                  icon: Icons.dark_mode_rounded,
                  title: 'Dark Mode',
                  subtitle: 'Change the appearance of the app',
                  surfaceColor: surfaceColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                  iconBackgroundColor: iconBackgroundColor,
                  iconColor: iconColor,
                  trailing: Switch(
                    value: themeController.isDarkMode,
                    onChanged: (value) {
                      themeController.setDarkMode(value);
                    },
                    activeThumbColor: colors.primary,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 26),

          _sectionTitle('Support & Information', textColor),

          // Support container
          Container(
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                _settingsTile(
                  icon: Icons.star_outline_rounded,
                  title: 'Rate DocuFlow',
                  subtitle: 'Share your feedback with us',
                  surfaceColor: surfaceColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                  iconBackgroundColor: iconBackgroundColor,
                  iconColor: iconColor,
                  onTap: () => _showComingSoon('App rating'),
                ),

                Divider(
                  height: 1,
                  indent: 70,
                  color: theme.dividerTheme.color,
                ),

                _settingsTile(
                  icon: Icons.feedback_outlined,
                  title: 'Send Feedback',
                  subtitle: 'Tell us how we can improve',
                  surfaceColor: surfaceColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                  iconBackgroundColor: iconBackgroundColor,
                  iconColor: iconColor,
                  onTap: () => _showComingSoon('Feedback'),
                ),

                Divider(
                  height: 1,
                  indent: 70,
                  color: theme.dividerTheme.color,
                ),

                _settingsTile(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy Policy',
                  surfaceColor: surfaceColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                  iconBackgroundColor: iconBackgroundColor,
                  iconColor: iconColor,
                  onTap: () => _showComingSoon('Privacy policy'),
                ),

                Divider(
                  height: 1,
                  indent: 70,
                  color: theme.dividerTheme.color,
                ),

                _settingsTile(
                  icon: Icons.restore_rounded,
                  title: 'Restore Purchase',
                  surfaceColor: surfaceColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                  iconBackgroundColor: iconBackgroundColor,
                  iconColor: iconColor,
                  onTap: () => _showComingSoon('Restore purchase'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // App information
          Center(
            child: Column(
              children: [
                Icon(
                  Icons.description_rounded,
                  color: colors.primary,
                  size: 30,
                ),

                const SizedBox(height: 8),

                Text(
                  'DocuFlow',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  'Version 1.0.0',
                  style: TextStyle(
                    fontSize: 12,
                    color: secondaryTextColor,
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
