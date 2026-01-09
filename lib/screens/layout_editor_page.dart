import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/layout_data.dart';
import '../utils/constants.dart';

/// Layout Editor Page - 3D yerleşim editörü
/// Üst: 3D sahne viewer (placeholder)
/// Alt: Obje paneli (Duşakabin, Lavabo, Klozet, Dolap, Ayna)
class LayoutEditorPage extends StatefulWidget {
  final String projectId;

  const LayoutEditorPage({
    super.key,
    required this.projectId,
  });

  @override
  State<LayoutEditorPage> createState() => _LayoutEditorPageState();
}

class _LayoutEditorPageState extends State<LayoutEditorPage> {
  final List<BathroomItem> _placedItems = [];
  BathroomItem? _selectedItem;

  final List<BathroomItemType> _availableItems = [
    BathroomItemType.showerCabin,
    BathroomItemType.sink,
    BathroomItemType.toilet,
    BathroomItemType.cabinet,
    BathroomItemType.mirror,
  ];

  String _getItemName(BathroomItemType type) {
    switch (type) {
      case BathroomItemType.showerCabin:
        return 'Duşakabin';
      case BathroomItemType.sink:
        return 'Lavabo';
      case BathroomItemType.toilet:
        return 'Klozet';
      case BathroomItemType.cabinet:
        return 'Dolap';
      case BathroomItemType.mirror:
        return 'Ayna';
    }
  }

  IconData _getItemIcon(BathroomItemType type) {
    switch (type) {
      case BathroomItemType.showerCabin:
        return Icons.shower_outlined;
      case BathroomItemType.sink:
        return Icons.water_drop_outlined;
      case BathroomItemType.toilet:
        return Icons.wc_outlined;
      case BathroomItemType.cabinet:
        return Icons.warehouse_outlined;
      case BathroomItemType.mirror:
        return Icons.image_outlined;
    }
  }

  void _addItem(BathroomItemType type) {
    final newItem = BathroomItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: type,
      x: 0.0,
      y: 0.0,
      z: 0.0,
    );
    setState(() {
      _placedItems.add(newItem);
      _selectedItem = newItem;
    });
  }

  void _deleteItem(String itemId) {
    setState(() {
      _placedItems.removeWhere((item) => item.id == itemId);
      if (_selectedItem?.id == itemId) {
        _selectedItem = null;
      }
    });
  }

  void _continueToStyle() {
    if (_placedItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen en az bir eleman yerleştirin'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    context.go('${AppConstants.routeStyleSelection}/${widget.projectId}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Yerleşim Editörü'),
        actions: [
          if (_selectedItem != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () {
                _deleteItem(_selectedItem!.id);
              },
            ),
        ],
      ),
      body: Column(
        children: [
          // 3D Viewer (Üst)
          Expanded(
            flex: 2,
            child: Container(
              color: Colors.grey.shade900,
              child: Stack(
                children: [
                  // 3D sahne placeholder
                  Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.view_in_ar,
                            size: 100,
                            color: Colors.white.withOpacity(0.3),
                          ),
                        const SizedBox(height: 16),
                        Text(
                          '3D Sahne Görünümü',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '(Unity/3D engine entegrasyonu yakında eklenecek)',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.3),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Yerleştirilmiş objeler (placeholder)
                  ..._placedItems.map((item) {
                    return Positioned(
                      left: 50.0 + (item.x * 10),
                      top: 50.0 + (item.y * 10),
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedItem = item;
                          });
                        },
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _selectedItem?.id == item.id
                                ? Colors.blue
                                : Colors.blue.shade300,
                            border: Border.all(
                              color: Colors.white,
                              width: 2,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            _getItemIcon(item.type),
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
          ),

          // Obje Paneli (Alt)
          Container(
            height: 200,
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
                // Seçili obje bilgisi
                if (_selectedItem != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    color: Colors.blue.shade50,
                    child: Row(
                      children: [
                        Icon(
                          _getItemIcon(_selectedItem!.type),
                          color: Colors.blue,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _getItemName(_selectedItem!.type),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () {
                            setState(() {
                              _selectedItem = null;
                            });
                          },
                        ),
                      ],
                    ),
                  ),

                // Obje listesi
                Expanded(
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.all(16),
                    children: _availableItems.map((type) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: InkWell(
                          onTap: () => _addItem(type),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 100,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.grey.shade300,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _getItemIcon(type),
                                  size: 40,
                                  color: Colors.blue,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _getItemName(type),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                // Yerleştirilmiş objeler listesi
                if (_placedItems.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        Text(
                          'Yerleştirilen: ${_placedItems.length}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: _continueToStyle,
                          icon: const Icon(Icons.arrow_forward, size: 16),
                          label: const Text('Devam Et'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

