import 'package:final_project_app/screens/auth/login_screen.dart';
import 'package:final_project_app/services/auth_service.dart';
import 'package:final_project_app/services/settings_service.dart';
import 'package:final_project_app/utils/app_theme.dart';
import 'package:final_project_app/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppTheme.spaceXL),
        children: [
          const _SectionHeader('Appearance'),
          _Card(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.spaceM,
                  AppTheme.spaceM,
                  AppTheme.spaceM,
                  AppTheme.spaceS,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.palette_outlined, size: 20),
                    const SizedBox(width: AppTheme.spaceM - 2),
                    const Expanded(
                      child: Text(
                        'Theme',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.spaceM,
                  0,
                  AppTheme.spaceM,
                  AppTheme.spaceM,
                ),
                child: SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.brightness_auto_rounded, size: 18),
                      label: Text('System'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_rounded, size: 18),
                      label: Text('Light'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_rounded, size: 18),
                      label: Text('Dark'),
                    ),
                  ],
                  selected: {settings.themeMode},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) =>
                      settings.setThemeMode(selection.first),
                ),
              ),
            ],
          ),
          const _SectionHeader('Privacy'),
          _Card(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.done_all_rounded),
                title: const Text('Read receipts'),
                subtitle: const Text(
                  'Let people see when you have read their message',
                ),
                value: settings.readReceipts,
                onChanged: settings.setReadReceipts,
              ),
              const Divider(height: 1, indent: AppTheme.spaceM),
              SwitchListTile(
                secondary: const Icon(Icons.visibility_outlined),
                title: const Text('Show online status'),
                subtitle: const Text(
                  'Display your presence dot and last seen time',
                ),
                value: settings.showOnlineStatus,
                onChanged: settings.setShowOnlineStatus,
              ),
            ],
          ),
          const _SectionHeader('Connection'),
          _Card(
            children: [
              ListTile(
                leading: Icon(
                  AppConstants.isZegoConfigured
                      ? Icons.check_circle_rounded
                      : Icons.error_outline_rounded,
                  color: AppConstants.isZegoConfigured
                      ? AppTheme.success
                      : AppTheme.warning,
                ),
                title: const Text('Chat and calling'),
                subtitle: Text(
                  AppConstants.isZegoConfigured
                      ? 'Connected'
                      : 'Zego credentials are missing',
                ),
              ),
            ],
          ),
          const _SectionHeader('Danger zone'),
          _Card(
            children: [
              ListTile(
                leading: const Icon(
                  Icons.delete_forever_outlined,
                  color: AppTheme.danger,
                ),
                title: const Text(
                  'Delete account',
                  style: TextStyle(
                    color: AppTheme.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text('Permanently removes your profile'),
                onTap: () => _confirmDelete(context),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceL),
          Center(
            child: Text(
              '${AppConstants.appName} v${AppConstants.appVersion}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: AppTheme.danger),
        title: const Text('Delete your account?'),
        content: const Text(
          'Your profile and sign-in details will be permanently deleted. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      await context.read<AuthService>().deleteAccount();
      navigator.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('$e'), backgroundColor: AppTheme.danger),
      );
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.spaceL,
        AppTheme.spaceL,
        AppTheme.spaceL,
        AppTheme.spaceS,
      ),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final List<Widget> children;

  const _Card({required this.children});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppTheme.spaceM),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(children: children),
    );
  }
}
