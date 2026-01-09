class ScanData {
  final String id;
  final String projectId;
  final double coveragePercentage; // Tarama yüzdesi (0-100)
  final List<String> keyframeImages; // Keyframe görselleri
  final DateTime scannedAt;
  final Map<String, dynamic>? meshData; // 3D mesh verisi (placeholder)

  ScanData({
    required this.id,
    required this.projectId,
    required this.coveragePercentage,
    required this.keyframeImages,
    required this.scannedAt,
    this.meshData,
  });

  factory ScanData.fromJson(Map<String, dynamic> json) {
    return ScanData(
      id: json['id'] as String,
      projectId: json['project_id'] as String,
      coveragePercentage: (json['coverage_percentage'] as num).toDouble(),
      keyframeImages: List<String>.from(json['keyframe_images'] as List),
      scannedAt: DateTime.parse(json['scanned_at'] as String),
      meshData: json['mesh_data'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'project_id': projectId,
      'coverage_percentage': coveragePercentage,
      'keyframe_images': keyframeImages,
      'scanned_at': scannedAt.toIso8601String(),
      'mesh_data': meshData,
    };
  }
}

