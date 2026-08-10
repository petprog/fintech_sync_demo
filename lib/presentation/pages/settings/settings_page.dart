import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../cubit/locale/locale_cubit.dart';
import '../../cubit/theme/theme_cubit.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const SizedBox(height: 8),

          // ─── Appearance ───────────────────────────────────────────
          _buildSectionHeader(theme, 'Appearance'),
          _buildThemeToggle(context, theme),
          _buildLocalePicker(context, theme),

          // ─── Security ─────────────────────────────────────────────
          _buildSectionHeader(theme, 'Security'),
          ListTile(
            leading: const Icon(Icons.pin),
            title: const Text('Change PIN'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.fingerprint),
            title: const Text('Biometric Authentication'),
            trailing: Switch(
              value: false,
              onChanged: (_) {},
              activeThumbColor: AppTheme.syncSynced,
            ),
          ),

          // ─── Developer / Performance (debug only) ─────────────────
          if (kDebugMode) ...[
            _buildSectionHeader(theme, 'Developer'),
            ListTile(
              leading: const Icon(Icons.speed),
              title: const Text('Performance Overlay'),
              subtitle: const Text('Show FPS and GPU raster time'),
              trailing: Switch(
                value: false,
                onChanged: (_) {},
                activeThumbColor: AppTheme.syncSynced,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.memory),
              title: const Text('Use Isolate for Compute'),
              subtitle: const Text('Toggle main-thread vs background isolate'),
              trailing: Switch(
                value: true,
                onChanged: (_) {},
                activeThumbColor: AppTheme.syncSynced,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.build),
              title: const Text('Optimized Rendering'),
              subtitle: const Text('BlocSelector + RepaintBoundary'),
              trailing: Switch(
                value: true,
                onChanged: (_) {},
                activeThumbColor: AppTheme.syncSynced,
              ),
            ),
          ],

          // ─── About ────────────────────────────────────────────────
          _buildSectionHeader(theme, 'About'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('App Version'),
            trailing: Text(
              '1.0.0',
              style: theme.textTheme.bodySmall,
            ),
          ),

          // ─── Sign Out ─────────────────────────────────────────────
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: OutlinedButton(
              onPressed: () {
                context.read<AuthBloc>().add(AuthSignOutRequested());
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.syncFailed,
                side: const BorderSide(color: AppTheme.syncFailed),
              ),
              child: const Text('Sign Out'),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(ThemeData theme, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          letterSpacing: 1.2,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildThemeToggle(BuildContext context, ThemeData theme) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (context, themeMode) {
        return ListTile(
          leading: Icon(
            themeMode == ThemeMode.dark
                ? Icons.dark_mode
                : Icons.light_mode,
          ),
          title: const Text('Dark Mode'),
          trailing: Switch(
            value: themeMode == ThemeMode.dark,
            onChanged: (_) {
              context.read<ThemeCubit>().toggleTheme();
            },
            activeThumbColor: AppTheme.syncSynced,
          ),
        );
      },
    );
  }

  Widget _buildLocalePicker(BuildContext context, ThemeData theme) {
    return BlocBuilder<LocaleCubit, Locale>(
      builder: (context, currentLocale) {
        return ListTile(
          leading: const Icon(Icons.language),
          title: const Text('Language'),
          trailing: DropdownButton<Locale>(
            value: currentLocale,
            underline: const SizedBox.shrink(),
            items: const [
              DropdownMenuItem(
                value: Locale('en'),
                child: Text('English'),
              ),
              DropdownMenuItem(
                value: Locale('fr'),
                child: Text('Français'),
              ),
              DropdownMenuItem(
                value: Locale('ar'),
                child: Text('العربية'),
              ),
            ],
            onChanged: (locale) {
              if (locale != null) {
                context.read<LocaleCubit>().changeLocale(locale);
              }
            },
          ),
        );
      },
    );
  }
}
