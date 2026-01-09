import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../utils/constants.dart';

/// Result Page - Sonuç görüntüleme sayfası
/// Önce/Sonra karşılaştırma, farklı varyasyonlar
class ResultPage extends StatefulWidget {
  final String projectId;

  const ResultPage({
    super.key,
    required this.projectId,
  });

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  int _selectedVariation = 0;
  bool _showBeforeAfter = true;

  // Mock varyasyonlar (gerçek uygulamada API'den gelecek)
  final List<String> _variations = [
    'Varyasyon 1',
    'Varyasyon 2',
    'Varyasyon 3',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasarım Sonucu'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              // Paylaş işlevi
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Paylaş özelliği yakında eklenecek')),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Önce/Sonra toggle
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey.shade100,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _showBeforeAfter = true;
                    });
                  },
                  icon: Icon(
                    Icons.compare_outlined,
                    color: _showBeforeAfter ? Colors.blue : Colors.grey,
                  ),
                  label: Text(
                    'Önce/Sonra',
                    style: TextStyle(
                      color: _showBeforeAfter ? Colors.blue : Colors.grey,
                      fontWeight: _showBeforeAfter ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _showBeforeAfter = false;
                    });
                  },
                  icon: Icon(
                    Icons.image_outlined,
                    color: !_showBeforeAfter ? Colors.blue : Colors.grey,
                  ),
                  label: Text(
                    'Sadece Sonuç',
                    style: TextStyle(
                      color: !_showBeforeAfter ? Colors.blue : Colors.grey,
                      fontWeight: !_showBeforeAfter ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Görsel gösterimi
          Expanded(
            child: _showBeforeAfter
                ? _buildBeforeAfterView()
                : _buildSingleImageView(),
          ),

          // Varyasyon seçimi
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text(
                  'Varyasyonlar',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: _variations.asMap().entries.map((entry) {
                    final index = entry.key;
                    final variation = entry.value;
                    final isSelected = _selectedVariation == index;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() {
                              _selectedVariation = index;
                            });
                          },
                          style: OutlinedButton.styleFrom(
                            backgroundColor: isSelected
                                ? Colors.blue.shade50
                                : Colors.white,
                            side: BorderSide(
                              color: isSelected ? Colors.blue : Colors.grey.shade300,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Text(variation),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          // Yeni varyasyon oluştur
                          context.go('${AppConstants.routePrompt}/${widget.projectId}');
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Yeni Varyasyon'),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          context.push('${AppConstants.routeProjectSummary}/${widget.projectId}');
                        },
                        icon: const Icon(Icons.summarize),
                        label: const Text('Proje Özeti'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBeforeAfterView() {
    return Row(
      children: [
        // Önce
        Expanded(
          child: Container(
            color: Colors.grey.shade200,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.camera_alt_outlined, size: 60, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                Text(
                  'ÖNCE',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '(Orijinal banyo görüntüsü)',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
        ),
        // Ayırıcı
        Container(
          width: 4,
          color: Colors.blue,
        ),
        // Sonra
        Expanded(
          child: Container(
            color: Colors.blue.shade50,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.auto_awesome, size: 60, color: Colors.blue),
                const SizedBox(height: 16),
                const Text(
                  'SONRA',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '(AI tasarım sonucu)',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.blue.shade700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSingleImageView() {
    return Container(
      color: Colors.blue.shade50,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_outlined, size: 100, color: Colors.blue),
            const SizedBox(height: 16),
            const Text(
              'Tasarım Sonucu',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Varyasyon ${_selectedVariation + 1}',
              style: TextStyle(
                fontSize: 16,
                color: Colors.blue.shade700,
              ),
            ),
            const SizedBox(height: 24),
            IconButton(
              icon: const Icon(Icons.fullscreen, size: 40),
              onPressed: () {
                // Tam ekran görüntüleme
              },
            ),
          ],
        ),
      ),
    );
  }
}

