enum ProjectStatus {
  created, // Proje oluşturuldu
  scanned, // Tarama yapıldı
  layoutDone, // Yerleşim yapıldı
  promptDone, // Prompt hazır
  rendering, // Render alınıyor
  completed, // Tamamlandı
}

class Project {
  final String id;
  final String name;
  final String userId;
  final ProjectStatus status;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? bathroomType;
  final String? thumbnailUrl;

  Project({
    required this.id,
    required this.name,
    required this.userId,
    required this.status,
    required this.createdAt,
    this.updatedAt,
    this.bathroomType,
    this.thumbnailUrl,
  });

  factory Project.fromJson(Map<String, dynamic> json) {
    return Project(
      id: json['id'] as String,
      name: json['name'] as String,
      userId: json['user_id'] as String,
      status: ProjectStatus.values.firstWhere(
        (e) => e.toString() == 'ProjectStatus.${json['status']}',
        orElse: () => ProjectStatus.created,
      ),
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
      bathroomType: json['bathroom_type'] as String?,
      thumbnailUrl: json['thumbnail_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'user_id': userId,
      'status': status.toString().split('.').last,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'bathroom_type': bathroomType,
      'thumbnail_url': thumbnailUrl,
    };
  }

  Project copyWith({
    String? id,
    String? name,
    String? userId,
    ProjectStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? bathroomType,
    String? thumbnailUrl,
  }) {
    return Project(
      id: id ?? this.id,
      name: name ?? this.name,
      userId: userId ?? this.userId,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      bathroomType: bathroomType ?? this.bathroomType,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
    );
  }
}

