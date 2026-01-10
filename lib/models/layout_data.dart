enum BathroomItemType {
  showerCabin, // Duşakabin
  sink, // Lavabo
  toilet, // Klozet
  cabinet, // Dolap
  mirror, // Ayna
  bathtub, // Küvet
  towelRack, // Havluluk
}

class BathroomItem {
  final String id;
  final BathroomItemType type;
  final double x; // X pozisyonu
  final double y; // Y pozisyonu
  final double z; // Z pozisyonu
  final double rotation; // Rotasyon (derece)
  final double scale; // Ölçek

  BathroomItem({
    required this.id,
    required this.type,
    required this.x,
    required this.y,
    required this.z,
    this.rotation = 0.0,
    this.scale = 1.0,
  });

  factory BathroomItem.fromJson(Map<String, dynamic> json) {
    return BathroomItem(
      id: json['id'] as String,
      type: BathroomItemType.values.firstWhere(
        (e) => e.toString() == 'BathroomItemType.${json['type']}',
        orElse: () => BathroomItemType.sink,
      ),
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      z: (json['z'] as num).toDouble(),
      rotation: (json['rotation'] as num?)?.toDouble() ?? 0.0,
      scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.toString().split('.').last,
      'x': x,
      'y': y,
      'z': z,
      'rotation': rotation,
      'scale': scale,
    };
  }
}

class LayoutData {
  final String id;
  final String projectId;
  final List<BathroomItem> items;
  final DateTime createdAt;
  final DateTime? updatedAt;

  LayoutData({
    required this.id,
    required this.projectId,
    required this.items,
    required this.createdAt,
    this.updatedAt,
  });

  factory LayoutData.fromJson(Map<String, dynamic> json) {
    return LayoutData(
      id: json['id'] as String,
      projectId: json['project_id'] as String,
      items: (json['items'] as List)
          .map((item) => BathroomItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'project_id': projectId,
      'items': items.map((item) => item.toJson()).toList(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }
}
