import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../utils/constants.dart';

/// Prompt Page - Tasarım prompt sayfası
/// Stil seçimi, renk paleti, malzeme seçenekleri ve serbest metin prompt
class PromptPage extends StatefulWidget {
  final String projectId;

  const PromptPage({
    super.key,
    required this.projectId,
  });

  @override
  State<PromptPage> createState() => _PromptPageState();
}

class _PromptPageState extends State<PromptPage> {
  final _promptController = TextEditingController();
  String? _selectedColorPalette;
  String? _selectedMaterial;

  final List<String> _colorPalettes = [
    'Beyaz & Gri',
    'Sıcak Tonlar',
    'Soğuk Tonlar',
    'Doğal Renkler',
    'Koyu & Dramatik',
  ];

  final List<String> _materials = [
    'Mermer',
    'Beton',
    'Ahşap',
    'Seramik',
    'Cam',
  ];

  final List<String> _examplePrompts = [
    'Modern, şık, sıcak ışık, antrasit detaylar',
    'Minimal, beyaz, doğal aydınlatma',
    'Lüks, mermer, altın aksanlar',
    'Scandinavian, ahşap, sıcak atmosfer',
  ];

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  void _useExamplePrompt(String prompt) {
    setState(() {
      _promptController.text = prompt;
    });
  }

  void _createDesign() {
    if (_promptController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen bir prompt girin veya örnek promptlardan birini seçin'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Render loading sayfasına git
    context.go('${AppConstants.routeRenderLoading}/${widget.projectId}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasarım Prompt'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tasarımınızı Tarif Edin',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Yapay zeka için detaylı bir açıklama yazın',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 32),

            // Renk paleti seçimi (opsiyonel)
            const Text(
              'Renk Paleti (Opsiyonel)',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _colorPalettes.map((palette) {
                final isSelected = _selectedColorPalette == palette;
                return FilterChip(
                  label: Text(palette),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      _selectedColorPalette = selected ? palette : null;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // Malzeme seçimi (opsiyonel)
            const Text(
              'Malzeme (Opsiyonel)',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _materials.map((material) {
                final isSelected = _selectedMaterial == material;
                return FilterChip(
                  label: Text(material),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      _selectedMaterial = selected ? material : null;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // Serbest metin prompt
            const Text(
              'Prompt',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _promptController,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: 'Örn: Modern, şık, sıcak ışık, antrasit detaylar...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
            ),
            const SizedBox(height: 16),

            // Örnek promptlar
            const Text(
              'Örnek Promptlar',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            ..._examplePrompts.map((prompt) {
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(prompt),
                  trailing: IconButton(
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: () => _useExamplePrompt(prompt),
                  ),
                ),
              );
            }),
            const SizedBox(height: 32),

            // Tasarım oluştur butonu
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _createDesign,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
                child: const Text(
                  'Tasarım Oluştur',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

