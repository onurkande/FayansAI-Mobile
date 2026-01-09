import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../providers/app_provider.dart';
import '../utils/constants.dart';

/// Settings Page - Ayarlar sayfası
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ayarlar'),
      ),
      body: ListView(
        children: [
          // Hesap bilgileri
          if (authProvider.user != null)
            _buildSection(
              title: 'Hesap',
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Ad Soyad'),
                  subtitle: Text(authProvider.user!.name),
                ),
                ListTile(
                  leading: const Icon(Icons.email_outlined),
                  title: const Text('E-posta'),
                  subtitle: Text(authProvider.user!.email),
                ),
              ],
            ),

          // Uygulama ayarları
          _buildSection(
            title: 'Uygulama',
            children: [
              Consumer<AppProvider>(
                builder: (context, appProvider, _) {
                  return SwitchListTile(
                    secondary: const Icon(Icons.dark_mode_outlined),
                    title: const Text('Karanlık Tema'),
                    subtitle: const Text('Uygulama temasını değiştir'),
                    value: appProvider.isDarkMode,
                    onChanged: (value) {
                      appProvider.toggleTheme();
                    },
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.language_outlined),
                title: const Text('Dil'),
                subtitle: const Text('Türkçe'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Dil seçimi yakında eklenecek')),
                  );
                },
              ),
              SwitchListTile(
                secondary: const Icon(Icons.notifications_outlined),
                title: const Text('Bildirimler'),
                subtitle: const Text('Bildirimleri aç/kapat'),
                value: true,
                onChanged: (value) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Bildirim ayarları yakında eklenecek')),
                  );
                },
              ),
            ],
          ),

          // Yardım ve Destek
          _buildSection(
            title: 'Yardım ve Destek',
            children: [
              ListTile(
                leading: const Icon(Icons.help_outline),
                title: const Text('Yardım & Rehber'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  context.push(AppConstants.routeHelp);
                },
              ),
              ListTile(
                leading: const Icon(Icons.feedback_outlined),
                title: const Text('Geri Bildirim'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  context.push(AppConstants.routeFeedback);
                },
              ),
            ],
          ),

          // Çıkış
          if (authProvider.user != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton.icon(
                onPressed: () async {
                  await authProvider.logout();
                  if (context.mounted) {
                    context.go(AppConstants.routeLogin);
                  }
                },
                icon: const Icon(Icons.logout),
                label: const Text('Çıkış Yap'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade600,
            ),
          ),
        ),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(children: children),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

