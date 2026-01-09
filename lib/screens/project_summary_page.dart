import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../utils/constants.dart';

/// Project Summary Page - Proje özeti sayfası
/// Kullanılan stil, yerleşim özeti, render görselleri
class ProjectSummaryPage extends StatefulWidget {
  final String projectId;

  const ProjectSummaryPage({
    super.key,
    required this.projectId,
  });

  @override
  State<ProjectSummaryPage> createState() => _ProjectSummaryPageState();
}

class _ProjectSummaryPageState extends State<ProjectSummaryPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Proje Özeti'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Paylaş özelliği yakında eklenecek')),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Proje başlığı
            const Text(
              'Proje Özeti',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 32),

            // Kullanılan stil
            _buildSection(
              title: 'Kullanılan Stil',
              child: Card(
                child: ListTile(
                  leading: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.architecture_outlined, color: Colors.blue),
                  ),
                  title: const Text('Modern'),
                  subtitle: const Text('Çizgisel ve minimal tasarım'),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Yerleşim özeti
            _buildSection(
              title: 'Yerleştirilen Elemanlar',
              child: Card(
                child: Column(
                  children: [
                    _buildItemRow(Icons.shower_outlined, 'Duşakabin'),
                    const Divider(),
                    _buildItemRow(Icons.water_drop_outlined, 'Lavabo'),
                    const Divider(),
                    _buildItemRow(Icons.wc_outlined, 'Klozet'),
                    const Divider(),
                    _buildItemRow(Icons.warehouse_outlined, 'Dolap'),
                    const Divider(),
                    _buildItemRow(Icons.image_outlined, 'Ayna'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Render görselleri
            _buildSection(
              title: 'Render Görselleri',
              child: SizedBox(
                height: 200,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: List.generate(3, (index) {
                    return Container(
                      width: 200,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.image_outlined, size: 60, color: Colors.blue),
                          const SizedBox(height: 8),
                          Text(
                            'Varyasyon ${index + 1}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Aksiyon butonları
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      context.go('${AppConstants.routeResult}/${widget.projectId}');
                    },
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Sonuçlara Dön'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      context.go(AppConstants.routeHome);
                    },
                    icon: const Icon(Icons.home),
                    label: const Text('Ana Sayfa'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // İleride eklenecek: Ürün listesi
            Card(
              color: Colors.grey.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.grey.shade600),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Ürün listesi özelliği yakında eklenecek',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({required String title, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        child,
      ],
    );
  }

  Widget _buildItemRow(IconData icon, String name) {
    return ListTile(
      leading: Icon(icon, color: Colors.blue),
      title: Text(name),
      trailing: Icon(Icons.check_circle, color: Colors.green),
    );
  }
}

