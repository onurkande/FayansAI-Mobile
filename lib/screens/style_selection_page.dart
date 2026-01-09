import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../utils/constants.dart';

/// Style Selection Page - Tasarım stili seçimi
class StyleSelectionPage extends StatefulWidget {
  final String projectId;

  const StyleSelectionPage({
    super.key,
    required this.projectId,
  });

  @override
  State<StyleSelectionPage> createState() => _StyleSelectionPageState();
}

class _StyleSelectionPageState extends State<StyleSelectionPage> {
  String? _selectedStyle;

  final List<StyleOption> _styles = [
    StyleOption(
      id: 'modern',
      name: 'Modern',
      description: 'Çizgisel ve minimal tasarım',
      color: Colors.blue,
      icon: Icons.architecture_outlined,
    ),
    StyleOption(
      id: 'minimal',
      name: 'Minimal',
      description: 'Sade ve fonksiyonel',
      color: Colors.grey,
      icon: Icons.cleaning_services_outlined,
    ),
    StyleOption(
      id: 'scandinavian',
      name: 'Scandinavian',
      description: 'Doğal ve sıcak',
      color: Colors.brown,
      icon: Icons.forest_outlined,
    ),
    StyleOption(
      id: 'luxury',
      name: 'Luxury',
      description: 'Lüks ve şık',
      color: Colors.amber,
      icon: Icons.diamond_outlined,
    ),
  ];

  void _continueToPrompt() {
    if (_selectedStyle == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen bir stil seçin'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    context.go('${AppConstants.routePrompt}/${widget.projectId}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stil Seçimi'),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tasarım Stilini Seçin',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Banyonuz için bir stil seçin',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Stil kartları
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: _styles.length,
                    itemBuilder: (context, index) {
                      final style = _styles[index];
                      final isSelected = _selectedStyle == style.id;
                      return _buildStyleCard(style, isSelected);
                    },
                  ),
                ],
              ),
            ),
          ),

          // Devam butonu
          Container(
            padding: const EdgeInsets.all(24),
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
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _continueToPrompt,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
                child: const Text(
                  'Devam Et',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStyleCard(StyleOption style, bool isSelected) {
    return InkWell(
      onTap: () {
        setState(() {
          _selectedStyle = style.id;
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: isSelected
              ? style.color.withOpacity(0.1)
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? style.color : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: style.color.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                style.icon,
                color: style.color,
                size: 30,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              style.name,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isSelected ? style.color : Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                style.description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
            if (isSelected) ...[
              const SizedBox(height: 8),
              Icon(
                Icons.check_circle,
                color: style.color,
                size: 24,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class StyleOption {
  final String id;
  final String name;
  final String description;
  final Color color;
  final IconData icon;

  StyleOption({
    required this.id,
    required this.name,
    required this.description,
    required this.color,
    required this.icon,
  });
}

