import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../utils/constants.dart';

/// Render Loading Page - Render yükleniyor sayfası
class RenderLoadingPage extends StatefulWidget {
  final String projectId;

  const RenderLoadingPage({
    super.key,
    required this.projectId,
  });

  @override
  State<RenderLoadingPage> createState() => _RenderLoadingPageState();
}

class _RenderLoadingPageState extends State<RenderLoadingPage> {
  double _progress = 0.0;
  String _statusMessage = 'Tasarım hazırlanıyor...';

  @override
  void initState() {
    super.initState();
    _simulateRender();
  }

  void _simulateRender() {
    // Simüle edilmiş render işlemi
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) {
        setState(() {
          _progress += 0.05;
          if (_progress < 0.3) {
            _statusMessage = '3D model işleniyor...';
          } else if (_progress < 0.6) {
            _statusMessage = 'Yapay zeka tasarım oluşturuyor...';
          } else if (_progress < 0.9) {
            _statusMessage = 'Render alınıyor...';
          } else {
            _statusMessage = 'Neredeyse tamamlandı...';
          }
        });

        if (_progress < 1.0) {
          _simulateRender();
        } else {
          // Render tamamlandı, sonuç sayfasına git
          Future.delayed(const Duration(seconds: 1), () {
            if (mounted) {
              context.go('${AppConstants.routeResult}/${widget.projectId}');
            }
          });
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasarım Oluşturuluyor'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Animasyonlu ikon
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(seconds: 2),
                builder: (context, value, child) {
                  return Transform.rotate(
                    angle: value * 2 * 3.14159,
                    child: Icon(
                      Icons.auto_awesome,
                      size: 100,
                      color: Colors.blue,
                    ),
                  );
                },
              ),
              const SizedBox(height: 48),

              // Durum mesajı
              Text(
                _statusMessage,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // İlerleme çubuğu
              SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    LinearProgressIndicator(
                      value: _progress,
                      backgroundColor: Colors.grey.shade300,
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
                      minHeight: 8,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${(_progress * 100).toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 48),

              // Bilgi mesajı
              Card(
                color: Colors.blue.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Bu işlem birkaç dakika sürebilir. Lütfen bekleyin...',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.blue.shade900,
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
      ),
    );
  }
}

