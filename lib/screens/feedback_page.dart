import 'package:flutter/material.dart';

/// Feedback Page - Geri bildirim sayfası
class FeedbackPage extends StatefulWidget {
  const FeedbackPage({super.key});

  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  final _formKey = GlobalKey<FormState>();
  final _feedbackController = TextEditingController();
  String _feedbackType = 'comment'; // comment, bug, feature

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  void _submitFeedback() {
    if (_formKey.currentState!.validate()) {
      // Geri bildirim gönderme işlemi (ileride API'ye bağlanacak)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Geri bildiriminiz için teşekkürler!'),
          backgroundColor: Colors.green,
        ),
      );
      _feedbackController.clear();
      setState(() {
        _feedbackType = 'comment';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Geri Bildirim'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Geri Bildirim Gönder',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Görüşleriniz bizim için çok değerli',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 32),

              // Geri bildirim türü
              const Text(
                'Geri Bildirim Türü',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'comment',
                    label: Text('Yorum'),
                    icon: Icon(Icons.comment_outlined),
                  ),
                  ButtonSegment(
                    value: 'bug',
                    label: Text('Hata'),
                    icon: Icon(Icons.bug_report_outlined),
                  ),
                  ButtonSegment(
                    value: 'feature',
                    label: Text('Özellik'),
                    icon: Icon(Icons.lightbulb_outline),
                  ),
                ],
                selected: {_feedbackType},
                onSelectionChanged: (Set<String> newSelection) {
                  setState(() {
                    _feedbackType = newSelection.first;
                  });
                },
              ),
              const SizedBox(height: 24),

              // Geri bildirim alanı
              TextFormField(
                controller: _feedbackController,
                maxLines: 8,
                decoration: InputDecoration(
                  labelText: _getFeedbackLabel(),
                  hintText: _getFeedbackHint(),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Lütfen geri bildiriminizi yazın';
                  }
                  if (value.length < 10) {
                    return 'Geri bildirim en az 10 karakter olmalıdır';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),

              // Gönder butonu
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _submitFeedback,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'Gönder',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Bilgi kartı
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
                          'Geri bildiriminiz incelendikten sonra size dönüş yapacağız.',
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

  String _getFeedbackLabel() {
    switch (_feedbackType) {
      case 'comment':
        return 'Yorumunuz';
      case 'bug':
        return 'Hata Açıklaması';
      case 'feature':
        return 'Özellik Önerisi';
      default:
        return 'Geri Bildirim';
    }
  }

  String _getFeedbackHint() {
    switch (_feedbackType) {
      case 'comment':
        return 'Uygulama hakkındaki görüşlerinizi paylaşın...';
      case 'bug':
        return 'Karşılaştığınız hatayı detaylı şekilde açıklayın...';
      case 'feature':
        return 'Eklenmesini istediğiniz özelliği açıklayın...';
      default:
        return 'Geri bildiriminizi yazın...';
    }
  }
}

