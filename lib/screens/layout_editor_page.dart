import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/layout_data.dart';
import '../theme/app_theme.dart';

/// Layout Editor Page - Simplified version for build fix
/// AR functionality temporarily disabled
class LayoutEditorPage extends StatefulWidget {
  final String projectId;
  final Map<String, dynamic>? scanData;

  const LayoutEditorPage({super.key, required this.projectId, this.scanData});

  @override
  State<LayoutEditorPage> createState() => _LayoutEditorPageState();
}

class _LayoutEditorPageState extends State<LayoutEditorPage> {
  List<BathroomItemType> _availableItems = [
    BathroomItemType.sink,
    BathroomItemType.toilet,
    BathroomItemType.showerCabin,
    BathroomItemType.bathtub,
    BathroomItemType.cabinet,
    BathroomItemType.mirror,
    BathroomItemType.towelRack,
  ];

  BathroomItemType? _selectedItemType;
  bool _isPlacementMode = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Layout Editor'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => _showHelp(),
          ),
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () => _exportLayout(),
          ),
        ],
      ),
      body: Column(
        children: [
          // AR Scene View (Top) - Placeholder
          Expanded(
            flex: 2,
            child: Container(
              color: Colors.black87,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.view_in_ar, size: 64, color: Colors.white54),
                    SizedBox(height: 16),
                    Text(
                      'AR Layout Editor\n(Temporarily Disabled)',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54, fontSize: 16),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'AR functionality will be restored after\nbuild configuration is fixed',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white38, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Object Panel (Bottom)
          Expanded(
            flex: 1,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 10,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Handle bar
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  // Panel content
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bathroom Items',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),

                          // Item grid
                          Expanded(
                            child: GridView.builder(
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 3,
                                    childAspectRatio: 1,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                  ),
                              itemCount: _availableItems.length,
                              itemBuilder: (context, index) {
                                final item = _availableItems[index];
                                final isSelected = _selectedItemType == item;

                                return GestureDetector(
                                  onTap: () => _selectItem(item),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AppColors.primary.withOpacity(0.1)
                                          : Colors.grey[50],
                                      border: Border.all(
                                        color: isSelected
                                            ? AppColors.primary
                                            : Colors.grey[300]!,
                                        width: isSelected ? 2 : 1,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          _getIconForItemType(item),
                                          size: 32,
                                          color: isSelected
                                              ? AppColors.primary
                                              : Colors.grey[600],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          _getDisplayNameForItemType(item),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: isSelected
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                            color: isSelected
                                                ? AppColors.primary
                                                : Colors.grey[700],
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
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
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _proceedToPrompt(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.arrow_forward),
        label: const Text('Continue to Prompt'),
      ),
    );
  }

  void _selectItem(BathroomItemType item) {
    setState(() {
      _selectedItemType = item;
      _isPlacementMode = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Selected ${_getDisplayNameForItemType(item)} - AR placement will be available soon',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showHelp() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Layout Editor Help'),
        content: const Text(
          'This is the layout editor where you can place bathroom items in your scanned space.\n\n'
          'AR functionality is temporarily disabled while we fix build configuration issues.\n\n'
          'You can still select items and proceed to the next step.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _exportLayout() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Export functionality will be available after AR integration is restored',
        ),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _proceedToPrompt() {
    context.go('/prompt/${widget.projectId}');
  }

  IconData _getIconForItemType(BathroomItemType type) {
    switch (type) {
      case BathroomItemType.sink:
        return Icons.wash;
      case BathroomItemType.toilet:
        return Icons.wc;
      case BathroomItemType.showerCabin:
        return Icons.shower;
      case BathroomItemType.bathtub:
        return Icons.bathtub;
      case BathroomItemType.cabinet:
        return Icons.kitchen;
      case BathroomItemType.mirror:
        return Icons.crop_square; // Mirror icon alternative
      case BathroomItemType.towelRack:
        return Icons.dry_cleaning;
    }
  }

  String _getDisplayNameForItemType(BathroomItemType type) {
    switch (type) {
      case BathroomItemType.sink:
        return 'Sink';
      case BathroomItemType.toilet:
        return 'Toilet';
      case BathroomItemType.showerCabin:
        return 'Shower';
      case BathroomItemType.bathtub:
        return 'Bathtub';
      case BathroomItemType.cabinet:
        return 'Cabinet';
      case BathroomItemType.mirror:
        return 'Mirror';
      case BathroomItemType.towelRack:
        return 'Towel Rack';
    }
  }
}
