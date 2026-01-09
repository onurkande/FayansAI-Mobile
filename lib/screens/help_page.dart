import 'package:flutter/material.dart';

/// Help Page - Yardım ve rehber sayfası
class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Yardım & Rehber'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Nasıl taramalıyım?
            _buildSection(
              title: 'Nasıl Taramalıyım?',
              icon: Icons.camera_alt_outlined,
              children: [
                _buildTip('Yavaş ve düzenli hareket edin'),
                _buildTip('İyi ışıklandırma kullanın'),
                _buildTip('Tüm köşeleri ve duvarları tarayın'),
                _buildTip('Parlamayı azaltın'),
                _buildTip('Telefonu sabit tutun'),
              ],
            ),

            const SizedBox(height: 32),

            // En iyi sonuç için ipuçları
            _buildSection(
              title: 'En İyi Sonuç İçin İpuçları',
              icon: Icons.lightbulb_outline,
              children: [
                _buildTip('Banyo temiz ve düzenli olsun'),
                _buildTip('Kapı ve pencereler açık olsun'),
                _buildTip('Yeterli ışık olduğundan emin olun'),
                _buildTip('Tüm alanları kapsamlı şekilde tarayın'),
                _buildTip('Tarama sırasında telefonu düşürmeyin'),
              ],
            ),

            const SizedBox(height: 32),

            // SSS
            _buildSection(
              title: 'Sık Sorulan Sorular',
              icon: Icons.help_outline,
              children: [
                _buildFAQ(
                  question: 'Tarama ne kadar sürer?',
                  answer: 'Ortalama bir banyo taraması 2-5 dakika sürer.',
                ),
                _buildFAQ(
                  question: 'Hangi telefonlar destekleniyor?',
                  answer: 'ARCore destekleyen Android telefonlar ve ARKit destekleyen iPhone\'lar.',
                ),
                _buildFAQ(
                  question: 'Render ne kadar sürer?',
                  answer: 'Render işlemi genellikle 2-5 dakika arasında sürer.',
                ),
                _buildFAQ(
                  question: 'Tasarımları paylaşabilir miyim?',
                  answer: 'Evet, tasarımlarınızı sosyal medyada paylaşabilirsiniz.',
                ),
              ],
            ),

            const SizedBox(height: 32),

            // Video tutorial
            Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.play_circle_outline, size: 40, color: Colors.blue),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Video Tutorial',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Detaylı kullanım videoları yakında eklenecek',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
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

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.blue, size: 28),
            const SizedBox(width: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: children),
          ),
        ),
      ],
    );
  }

  Widget _buildTip(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_outline, color: Colors.green, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFAQ({required String question, required String answer}) {
    return ExpansionTile(
      title: Text(question),
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            answer,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
            ),
          ),
        ),
      ],
    );
  }
}

