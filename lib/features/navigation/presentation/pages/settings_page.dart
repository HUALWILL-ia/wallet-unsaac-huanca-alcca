import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/config/app_env.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/trash_view.dart';

/// Reto 3: secciones válidas de `/settings/:section`.
///
/// El parámetro de ruta llega como texto libre (cualquiera puede escribir la
/// URL), así que se valida contra este enum antes de usarlo.
enum SettingsSection {
  tema('Tema', Icons.palette_outlined),
  privacidad('Privacidad', Icons.visibility_off_outlined),
  // Sesión 6 · Reto 3: /settings/papelera.
  papelera('Papelera', Icons.delete_outline_rounded),
  acerca('Acerca de', Icons.info_outline_rounded);

  const SettingsSection(this.label, this.icon);

  final String label;
  final IconData icon;

  /// `null` si el texto no corresponde a ninguna sección.
  static SettingsSection? tryParse(String value) {
    for (final section in values) {
      if (section.name == value) return section;
    }
    return null;
  }
}

/// Reto 3: lista de secciones. Navega con `goNamed` y el parámetro.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final section in SettingsSection.values)
            Card(
              child: ListTile(
                key: Key('settings_${section.name}'),
                leading: Icon(section.icon),
                title: Text(section.label),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.goNamed(
                  AppRoutes.settingsSectionName,
                  pathParameters: {'section': section.name},
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Reto 3: pantalla de una sección. Si el parámetro no es válido, muestra un
/// estado de error con salida en lugar de fallar.
class SettingsSectionPage extends StatelessWidget {
  const SettingsSectionPage({super.key, required this.section});

  /// Valor crudo recibido como parámetro de ruta.
  final String section;

  @override
  Widget build(BuildContext context) {
    final parsed = SettingsSection.tryParse(section);
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.goNamed(AppRoutes.settingsName),
        ),
        title: Text(parsed?.label ?? 'Ajustes'),
      ),
      body: switch (parsed) {
        null => _InvalidSection(section: section),
        SettingsSection.tema => const _ThemeSection(),
        SettingsSection.privacidad => const _PrivacySection(),
        SettingsSection.papelera => const TrashView(),
        SettingsSection.acerca => const _AboutSection(),
      },
    );
  }
}

class _ThemeSection extends StatelessWidget {
  const _ThemeSection();

  @override
  Widget build(BuildContext context) {
    final mode = context.select<ThemeCubit, ThemeMode>(
      (cubit) => cubit.state.mode,
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final option in ThemeMode.values)
          ListTile(
            key: Key('settings_theme_${option.name}'),
            leading: Icon(
              option == mode
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
            ),
            title: Text(switch (option) {
              ThemeMode.system => 'Igual que el sistema',
              ThemeMode.light => 'Claro',
              ThemeMode.dark => 'Oscuro',
            }),
            selected: option == mode,
            onTap: () => context.read<ThemeCubit>().setMode(option),
          ),
      ],
    );
  }
}

class _PrivacySection extends StatelessWidget {
  const _PrivacySection();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PrivacyCubit, PrivacyState>(
      builder: (context, state) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            key: const Key('settings_privacy_switch'),
            title: const Text('Ocultar importes'),
            subtitle: const Text('Muestra S/ •••••• en la billetera.'),
            value: state.hidden,
            onChanged: (_) => context.read<PrivacyCubit>().toggle(),
          ),
        ],
      ),
    );
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        ListTile(
          leading: Icon(Icons.account_balance_wallet_rounded),
          // H7: versión tomada de la compilación, no escrita a mano.
          title: Text('Wallet UNSAAC ${AppEnv.version}'),
          subtitle: Text('Desarrollo de Software II · IF616BIN · 2026-II'),
        ),
        ListTile(
          leading: Icon(Icons.person_outline_rounded),
          title: Text('Jhon William Huanca Alcca'),
          subtitle: Text('Código 225421'),
        ),
      ],
    );
  }
}

class _InvalidSection extends StatelessWidget {
  const _InvalidSection({required this.section});

  final String section;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.rule_rounded, size: 52),
            const SizedBox(height: 12),
            const Text(
              'Sección no válida',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            const SizedBox(height: 6),
            Text('«$section» no es una sección de ajustes.'),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('settings_invalid_back'),
              onPressed: () => context.goNamed(AppRoutes.settingsName),
              child: const Text('Ver ajustes'),
            ),
          ],
        ),
      ),
    );
  }
}
