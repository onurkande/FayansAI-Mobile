import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../utils/constants.dart';

/// Scan Page - AR tarama sayfası (placeholder)
/// Gerçek ARCore/ARKit entegrasyonu daha sonra eklenecek
class ScanPage extends StatefulWidget {
  final String projectId;

  const ScanPage({
    super.key,
    required this.projectId,
  });

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  double _coveragePercentage = 0.0;
  bool _isScanning = false;

  void _startScanning() {
    setState(() {
      _isScanning = true;
      _coveragePercentage = 0.0;
    });

    // Simüle edilmiş tarama ilerlemesi
    _simulateScanning();
  }

  void _simulateScanning() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted && _isScanning) {
        setState(() {
          _coveragePercentage += 2.0;
          if (_coveragePercentage > 100) {
            _coveragePercentage = 100;
            _isScanning = false;
          }
        });
        if (_coveragePercentage < 100) {
          _simulateScanning();
        }
      }
    });
  }

  void _finishScanning() {
    setState(() {
      _isScanning = false;
    });
    context.push('${AppConstants.routeScanReview}/${widget.projectId}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Banyo Tarama'),
      ),
      body: Stack(
        children: [
          // Kamera preview placeholder
          Container(
            color: Colors.black,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.camera_alt_outlined,
                    size: 80,
                    color: Colors.white.withOpacity(0.5),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Kamera Önizlemesi',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '(ARCore/ARKit entegrasyonu yakında eklenecek)',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.5),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Üst overlay - Yönlendirmeler
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Card(
              color: Colors.black.withOpacity(0.7),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.white, size: 20),
                        const SizedBox(width: 8),
                        const Text(
                          'Tarama İpuçları',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildTip('Yavaş ve düzenli hareket edin'),
                    _buildTip('İyi ışıklandırma kullanın'),
                    _buildTip('Tüm köşeleri ve duvarları tarayın'),
                    _buildTip('Parlamayı azaltın'),
                  ],
                ),
              ),
            ),
          ),

          // Alt overlay - Kontroller
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.8),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Tarama yüzdesi
                  Text(
                    'Tarama: ${_coveragePercentage.toStringAsFixed(0)}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: _coveragePercentage / 100,
                    backgroundColor: Colors.grey.shade700,
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
                  ),
                  const SizedBox(height: 24),

                  // Butonlar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      if (!_isScanning)
                        ElevatedButton.icon(
                          onPressed: _startScanning,
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Taramayı Başlat'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                          ),
                        ),
                      if (_isScanning)
                        ElevatedButton.icon(
                          onPressed: _finishScanning,
                          icon: const Icon(Icons.stop),
                          label: const Text('Taramayı Bitir'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTip(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline,
              color: Colors.green.shade300, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

