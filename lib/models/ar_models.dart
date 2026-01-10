import 'dart:math' as math;
import 'layout_data.dart';

/// 3D Vector class for AR positioning and calculations
class Vector3 {
  final double x;
  final double y;
  final double z;

  const Vector3(this.x, this.y, this.z);

  /// Zero vector
  static const Vector3 zero = Vector3(0, 0, 0);

  /// Unit vectors
  static const Vector3 unitX = Vector3(1, 0, 0);
  static const Vector3 unitY = Vector3(0, 1, 0);
  static const Vector3 unitZ = Vector3(0, 0, 1);

  /// Vector addition
  Vector3 operator +(Vector3 other) {
    return Vector3(x + other.x, y + other.y, z + other.z);
  }

  /// Vector subtraction
  Vector3 operator -(Vector3 other) {
    return Vector3(x - other.x, y - other.y, z - other.z);
  }

  /// Scalar multiplication
  Vector3 operator *(double scalar) {
    return Vector3(x * scalar, y * scalar, z * scalar);
  }

  /// Scalar division
  Vector3 operator /(double scalar) {
    return Vector3(x / scalar, y / scalar, z / scalar);
  }

  /// Dot product
  double dot(Vector3 other) {
    return x * other.x + y * other.y + z * other.z;
  }

  /// Cross product
  Vector3 cross(Vector3 other) {
    return Vector3(
      y * other.z - z * other.y,
      z * other.x - x * other.z,
      x * other.y - y * other.x,
    );
  }

  /// Vector magnitude (length)
  double get magnitude {
    return math.sqrt(x * x + y * y + z * z);
  }

  /// Squared magnitude (more efficient when comparing distances)
  double get magnitudeSquared {
    return x * x + y * y + z * z;
  }

  /// Normalized vector (unit vector)
  Vector3 get normalized {
    final mag = magnitude;
    if (mag == 0) return Vector3.zero;
    return this / mag;
  }

  /// Distance to another vector
  double distanceTo(Vector3 other) {
    return (this - other).magnitude;
  }

  /// Linear interpolation between two vectors
  Vector3 lerp(Vector3 other, double t) {
    return Vector3(
      x + (other.x - x) * t,
      y + (other.y - y) * t,
      z + (other.z - z) * t,
    );
  }

  /// Create from JSON
  factory Vector3.fromJson(Map<String, dynamic> json) {
    return Vector3(
      (json['x'] as num).toDouble(),
      (json['y'] as num).toDouble(),
      (json['z'] as num).toDouble(),
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {'x': x, 'y': y, 'z': z};
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Vector3 && other.x == x && other.y == y && other.z == z;
  }

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() => 'Vector3($x, $y, $z)';
}

/// Transform class representing position, rotation, and scale
class Transform {
  final Vector3 position;
  final Vector3 rotation; // Euler angles in degrees
  final Vector3 scale;

  const Transform({
    required this.position,
    required this.rotation,
    required this.scale,
  });

  /// Identity transform
  static const Transform identity = Transform(
    position: Vector3.zero,
    rotation: Vector3.zero,
    scale: Vector3(1, 1, 1),
  );

  /// Linear interpolation between transforms
  Transform lerp(Transform other, double t) {
    return Transform(
      position: position.lerp(other.position, t),
      rotation: rotation.lerp(other.rotation, t),
      scale: scale.lerp(other.scale, t),
    );
  }

  /// Create a copy with modified values
  Transform copyWith({Vector3? position, Vector3? rotation, Vector3? scale}) {
    return Transform(
      position: position ?? this.position,
      rotation: rotation ?? this.rotation,
      scale: scale ?? this.scale,
    );
  }

  /// Create from JSON
  factory Transform.fromJson(Map<String, dynamic> json) {
    return Transform(
      position: Vector3.fromJson(json['position'] as Map<String, dynamic>),
      rotation: Vector3.fromJson(json['rotation'] as Map<String, dynamic>),
      scale: Vector3.fromJson(json['scale'] as Map<String, dynamic>),
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'position': position.toJson(),
      'rotation': rotation.toJson(),
      'scale': scale.toJson(),
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Transform &&
        other.position == position &&
        other.rotation == rotation &&
        other.scale == scale;
  }

  @override
  int get hashCode => Object.hash(position, rotation, scale);

  @override
  String toString() =>
      'Transform(position: $position, rotation: $rotation, scale: $scale)';
}

/// Enum for different types of detected planes
enum PlaneType { horizontal, vertical, unknown }

/// Represents a detected AR plane (floor, wall, etc.)
class DetectedPlane {
  final String id;
  final PlaneType type;
  final List<Vector3> vertices; // Plane boundary vertices
  final Vector3 center; // Center point of the plane
  final Vector3 normal; // Normal vector of the plane
  final double area; // Area of the plane in square meters
  final DateTime detectedAt;

  const DetectedPlane({
    required this.id,
    required this.type,
    required this.vertices,
    required this.center,
    required this.normal,
    required this.area,
    required this.detectedAt,
  });

  /// Check if a point is within the plane boundaries
  bool containsPoint(Vector3 point) {
    // Simple bounding box check for now
    // In a real implementation, this would use proper polygon containment
    if (vertices.isEmpty) return false;

    double minX = vertices.first.x;
    double maxX = vertices.first.x;
    double minZ = vertices.first.z;
    double maxZ = vertices.first.z;

    for (final vertex in vertices) {
      minX = math.min(minX, vertex.x);
      maxX = math.max(maxX, vertex.x);
      minZ = math.min(minZ, vertex.z);
      maxZ = math.max(maxZ, vertex.z);
    }

    return point.x >= minX &&
        point.x <= maxX &&
        point.z >= minZ &&
        point.z <= maxZ;
  }

  /// Get the bounding box of the plane
  Map<String, Vector3> get boundingBox {
    if (vertices.isEmpty) {
      return {'min': Vector3.zero, 'max': Vector3.zero};
    }

    double minX = vertices.first.x;
    double maxX = vertices.first.x;
    double minY = vertices.first.y;
    double maxY = vertices.first.y;
    double minZ = vertices.first.z;
    double maxZ = vertices.first.z;

    for (final vertex in vertices) {
      minX = math.min(minX, vertex.x);
      maxX = math.max(maxX, vertex.x);
      minY = math.min(minY, vertex.y);
      maxY = math.max(maxY, vertex.y);
      minZ = math.min(minZ, vertex.z);
      maxZ = math.max(maxZ, vertex.z);
    }

    return {'min': Vector3(minX, minY, minZ), 'max': Vector3(maxX, maxY, maxZ)};
  }

  /// Create from JSON
  factory DetectedPlane.fromJson(Map<String, dynamic> json) {
    return DetectedPlane(
      id: json['id'] as String,
      type: PlaneType.values.firstWhere(
        (e) => e.toString() == 'PlaneType.${json['type']}',
        orElse: () => PlaneType.unknown,
      ),
      vertices: (json['vertices'] as List)
          .map((v) => Vector3.fromJson(v as Map<String, dynamic>))
          .toList(),
      center: Vector3.fromJson(json['center'] as Map<String, dynamic>),
      normal: Vector3.fromJson(json['normal'] as Map<String, dynamic>),
      area: (json['area'] as num).toDouble(),
      detectedAt: DateTime.parse(json['detected_at'] as String),
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.toString().split('.').last,
      'vertices': vertices.map((v) => v.toJson()).toList(),
      'center': center.toJson(),
      'normal': normal.toJson(),
      'area': area,
      'detected_at': detectedAt.toIso8601String(),
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DetectedPlane &&
        other.id == id &&
        other.type == type &&
        other.center == center &&
        other.normal == normal &&
        other.area == area;
  }

  @override
  int get hashCode => Object.hash(id, type, center, normal, area);

  @override
  String toString() => 'DetectedPlane(id: $id, type: $type, area: $area)';
}

/// Enhanced bathroom item with AR-specific properties
class PlacedObject {
  final String id;
  final BathroomItemType type;
  final Transform transform;
  final String anchorId; // AR anchor ID for stable positioning
  final DateTime placedAt;
  final DateTime? lastModified;
  final Map<String, dynamic>? metadata; // Additional AR-specific data

  const PlacedObject({
    required this.id,
    required this.type,
    required this.transform,
    required this.anchorId,
    required this.placedAt,
    this.lastModified,
    this.metadata,
  });

  /// Get position as Vector3 (convenience getter)
  Vector3 get position => transform.position;

  /// Get rotation as Vector3 (convenience getter)
  Vector3 get rotation => transform.rotation;

  /// Get scale as Vector3 (convenience getter)
  Vector3 get scale => transform.scale;

  /// Create a copy with modified transform
  PlacedObject copyWith({
    String? id,
    BathroomItemType? type,
    Transform? transform,
    String? anchorId,
    DateTime? placedAt,
    DateTime? lastModified,
    Map<String, dynamic>? metadata,
  }) {
    return PlacedObject(
      id: id ?? this.id,
      type: type ?? this.type,
      transform: transform ?? this.transform,
      anchorId: anchorId ?? this.anchorId,
      placedAt: placedAt ?? this.placedAt,
      lastModified: lastModified ?? this.lastModified,
      metadata: metadata ?? this.metadata,
    );
  }

  /// Update transform and set lastModified
  PlacedObject updateTransform(Transform newTransform) {
    return copyWith(transform: newTransform, lastModified: DateTime.now());
  }

  /// Convert to legacy BathroomItem for compatibility
  BathroomItem toBathroomItem() {
    return BathroomItem(
      id: id,
      type: type,
      x: transform.position.x,
      y: transform.position.y,
      z: transform.position.z,
      rotation: transform.rotation.y, // Use Y-axis rotation for compatibility
      scale: transform.scale.x, // Use uniform scale for compatibility
    );
  }

  /// Create from legacy BathroomItem
  factory PlacedObject.fromBathroomItem(
    BathroomItem item, {
    required String anchorId,
    DateTime? placedAt,
  }) {
    return PlacedObject(
      id: item.id,
      type: item.type,
      transform: Transform(
        position: Vector3(item.x, item.y, item.z),
        rotation: Vector3(0, item.rotation, 0), // Y-axis rotation only
        scale: Vector3(item.scale, item.scale, item.scale), // Uniform scale
      ),
      anchorId: anchorId,
      placedAt: placedAt ?? DateTime.now(),
    );
  }

  /// Create from JSON
  factory PlacedObject.fromJson(Map<String, dynamic> json) {
    return PlacedObject(
      id: json['id'] as String,
      type: BathroomItemType.values.firstWhere(
        (e) => e.toString() == 'BathroomItemType.${json['type']}',
        orElse: () => BathroomItemType.sink,
      ),
      transform: Transform.fromJson(json['transform'] as Map<String, dynamic>),
      anchorId: json['anchor_id'] as String,
      placedAt: DateTime.parse(json['placed_at'] as String),
      lastModified: json['last_modified'] != null
          ? DateTime.parse(json['last_modified'] as String)
          : null,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.toString().split('.').last,
      'transform': transform.toJson(),
      'anchor_id': anchorId,
      'placed_at': placedAt.toIso8601String(),
      'last_modified': lastModified?.toIso8601String(),
      'metadata': metadata,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PlacedObject &&
        other.id == id &&
        other.type == type &&
        other.transform == transform &&
        other.anchorId == anchorId;
  }

  @override
  int get hashCode => Object.hash(id, type, transform, anchorId);

  @override
  String toString() =>
      'PlacedObject(id: $id, type: $type, position: $position)';
}

/// AR Session state enumeration
enum ARSessionState {
  uninitialized,
  initializing,
  ready,
  tracking,
  paused,
  error,
}

/// AR Error types for comprehensive error handling
enum ARErrorType {
  // Device/Platform errors
  arNotSupported,
  arCoreUnavailable,
  arKitUnavailable,
  deviceNotSupported,

  // Permission errors
  cameraPermissionDenied,
  cameraPermissionRestricted,
  cameraUnavailable,

  // Session errors
  sessionInitializationFailed,
  sessionInterrupted,
  sessionConfigurationFailed,

  // Tracking errors
  trackingLost,
  trackingLimitedMotion,
  trackingLimitedFeatures,
  trackingRelocalizationFailed,

  // Resource errors
  insufficientMemory,
  insufficientStorage,
  batteryLow,
  deviceOverheating,

  // Network/Service errors
  networkUnavailable,
  serviceUnavailable,

  // Object management errors
  invalidPlacement,
  objectLimitExceeded,
  transformOutOfBounds,
  anchorCreationFailed,
  collisionDetected,
  objectNotFound,

  // Unknown/Generic errors
  unknown,
}

/// Comprehensive AR error information
class ARError {
  final ARErrorType type;
  final String message;
  final String? details;
  final DateTime timestamp;
  final Map<String, dynamic>? metadata;
  final Exception? originalException;

  const ARError({
    required this.type,
    required this.message,
    this.details,
    required this.timestamp,
    this.metadata,
    this.originalException,
  });

  /// Create error for ARCore unavailability
  factory ARError.arCoreUnavailable({String? details}) {
    return ARError(
      type: ARErrorType.arCoreUnavailable,
      message: 'ARCore is not available on this device',
      details:
          details ??
          'This device does not support ARCore or ARCore services are not installed',
      timestamp: DateTime.now(),
    );
  }

  /// Create error for camera permission denied
  factory ARError.cameraPermissionDenied({String? details}) {
    return ARError(
      type: ARErrorType.cameraPermissionDenied,
      message: 'Camera permission is required for AR functionality',
      details:
          details ??
          'Please grant camera permission in device settings to use AR features',
      timestamp: DateTime.now(),
    );
  }

  /// Create error for tracking loss
  factory ARError.trackingLost({
    String? details,
    Map<String, dynamic>? metadata,
  }) {
    return ARError(
      type: ARErrorType.trackingLost,
      message: 'AR tracking has been lost',
      details:
          details ??
          'Move the device slowly and ensure good lighting conditions',
      timestamp: DateTime.now(),
      metadata: metadata,
    );
  }

  /// Create error for session interruption
  factory ARError.sessionInterrupted({String? details}) {
    return ARError(
      type: ARErrorType.sessionInterrupted,
      message: 'AR session was interrupted',
      details:
          details ??
          'The AR session was interrupted by another app or system event',
      timestamp: DateTime.now(),
    );
  }

  /// Create error for insufficient resources
  factory ARError.insufficientMemory({String? details}) {
    return ARError(
      type: ARErrorType.insufficientMemory,
      message: 'Insufficient memory for AR operations',
      details:
          details ?? 'Close other apps to free up memory for AR functionality',
      timestamp: DateTime.now(),
    );
  }

  /// Create generic error from exception
  factory ARError.fromException(Exception exception, {String? context}) {
    return ARError(
      type: ARErrorType.unknown,
      message: context ?? 'An unexpected error occurred',
      details: exception.toString(),
      timestamp: DateTime.now(),
      originalException: exception,
    );
  }

  /// Create error for invalid object placement
  factory ARError.invalidPlacement({
    String? details,
    Map<String, dynamic>? metadata,
  }) {
    return ARError(
      type: ARErrorType.invalidPlacement,
      message: 'Object cannot be placed at the specified location',
      details:
          details ??
          'The placement location is outside valid plane boundaries or would cause collision',
      timestamp: DateTime.now(),
      metadata: metadata,
    );
  }

  /// Create error for object limit exceeded
  factory ARError.objectLimitExceeded({
    String? details,
    Map<String, dynamic>? metadata,
  }) {
    return ARError(
      type: ARErrorType.objectLimitExceeded,
      message: 'Maximum number of objects exceeded',
      details: details ?? 'Remove some objects before placing new ones',
      timestamp: DateTime.now(),
      metadata: metadata,
    );
  }

  /// Create error for transform out of bounds
  factory ARError.transformOutOfBounds({
    String? details,
    Map<String, dynamic>? metadata,
  }) {
    return ARError(
      type: ARErrorType.transformOutOfBounds,
      message: 'Object transform is outside valid bounds',
      details:
          details ??
          'Scale, position, or rotation values are outside acceptable limits',
      timestamp: DateTime.now(),
      metadata: metadata,
    );
  }

  /// Create error for anchor creation failure
  factory ARError.anchorCreationFailed({
    String? details,
    Map<String, dynamic>? metadata,
  }) {
    return ARError(
      type: ARErrorType.anchorCreationFailed,
      message: 'Failed to create AR anchor',
      details:
          details ?? 'Unable to create stable anchor at the specified position',
      timestamp: DateTime.now(),
      metadata: metadata,
    );
  }

  /// Create error for collision detection
  factory ARError.collisionDetected({
    String? details,
    Map<String, dynamic>? metadata,
  }) {
    return ARError(
      type: ARErrorType.collisionDetected,
      message: 'Object placement would cause collision',
      details: details ?? 'The object would overlap with existing objects',
      timestamp: DateTime.now(),
      metadata: metadata,
    );
  }

  /// Create error for object not found
  factory ARError.objectNotFound({
    String? details,
    Map<String, dynamic>? metadata,
  }) {
    return ARError(
      type: ARErrorType.objectNotFound,
      message: 'Object not found',
      details: details ?? 'The specified object ID does not exist',
      timestamp: DateTime.now(),
      metadata: metadata,
    );
  }

  /// Check if error is recoverable
  bool get isRecoverable {
    switch (type) {
      case ARErrorType.trackingLost:
      case ARErrorType.trackingLimitedMotion:
      case ARErrorType.trackingLimitedFeatures:
      case ARErrorType.sessionInterrupted:
      case ARErrorType.networkUnavailable:
      case ARErrorType.invalidPlacement:
      case ARErrorType.transformOutOfBounds:
      case ARErrorType.collisionDetected:
        return true;

      case ARErrorType.arNotSupported:
      case ARErrorType.arCoreUnavailable:
      case ARErrorType.arKitUnavailable:
      case ARErrorType.deviceNotSupported:
      case ARErrorType.cameraPermissionDenied:
      case ARErrorType.cameraPermissionRestricted:
      case ARErrorType.objectLimitExceeded:
      case ARErrorType.anchorCreationFailed:
      case ARErrorType.objectNotFound:
        return false;

      default:
        return false;
    }
  }

  /// Get user-friendly error message
  String get userMessage {
    switch (type) {
      case ARErrorType.arCoreUnavailable:
        return 'AR is not supported on this device. Please use a device with ARCore support.';

      case ARErrorType.cameraPermissionDenied:
        return 'Camera access is required. Please enable camera permissions in Settings.';

      case ARErrorType.trackingLost:
        return 'AR tracking lost. Move slowly and ensure good lighting.';

      case ARErrorType.sessionInterrupted:
        return 'AR session was interrupted. Please restart the AR experience.';

      case ARErrorType.insufficientMemory:
        return 'Not enough memory available. Please close other apps and try again.';

      case ARErrorType.deviceOverheating:
        return 'Device is overheating. Please let it cool down before continuing.';

      case ARErrorType.invalidPlacement:
        return 'Cannot place object here. Try a different location on a detected surface.';

      case ARErrorType.objectLimitExceeded:
        return 'Too many objects placed. Remove some objects before adding new ones.';

      case ARErrorType.transformOutOfBounds:
        return 'Object size or position is invalid. Please adjust the object.';

      case ARErrorType.anchorCreationFailed:
        return 'Unable to place object securely. Try a different location.';

      case ARErrorType.collisionDetected:
        return 'Object would overlap with existing objects. Choose a different position.';

      case ARErrorType.objectNotFound:
        return 'The selected object no longer exists.';

      default:
        return message;
    }
  }

  /// Get suggested recovery actions
  List<String> get recoveryActions {
    switch (type) {
      case ARErrorType.cameraPermissionDenied:
        return [
          'Go to Settings > Apps > [App Name] > Permissions',
          'Enable Camera permission',
          'Restart the app',
        ];

      case ARErrorType.trackingLost:
        return [
          'Move the device slowly',
          'Ensure good lighting conditions',
          'Point camera at textured surfaces',
          'Avoid reflective or transparent surfaces',
        ];

      case ARErrorType.arCoreUnavailable:
        return [
          'Check if your device supports ARCore',
          'Update Google Play Services',
          'Install ARCore from Google Play Store',
        ];

      case ARErrorType.insufficientMemory:
        return [
          'Close other running apps',
          'Restart the device',
          'Clear app cache if needed',
        ];

      case ARErrorType.invalidPlacement:
        return [
          'Move to a detected surface (floor or wall)',
          'Ensure the surface is well-lit',
          'Try a different location',
        ];

      case ARErrorType.objectLimitExceeded:
        return [
          'Delete some existing objects',
          'Use the reset function to clear all objects',
          'Consider grouping similar objects',
        ];

      case ARErrorType.transformOutOfBounds:
        return [
          'Reduce object scale',
          'Move object closer to surface center',
          'Reset object to default size',
        ];

      case ARErrorType.collisionDetected:
        return [
          'Move object to avoid overlap',
          'Scale down the object',
          'Delete overlapping objects first',
        ];

      case ARErrorType.anchorCreationFailed:
        return [
          'Improve lighting conditions',
          'Point camera at textured surfaces',
          'Try a different location',
        ];

      default:
        return ['Restart the app', 'Try again later'];
    }
  }

  /// Create from JSON
  factory ARError.fromJson(Map<String, dynamic> json) {
    return ARError(
      type: ARErrorType.values.firstWhere(
        (e) => e.toString() == 'ARErrorType.${json['type']}',
        orElse: () => ARErrorType.unknown,
      ),
      message: json['message'] as String,
      details: json['details'] as String?,
      timestamp: DateTime.parse(json['timestamp'] as String),
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'type': type.toString().split('.').last,
      'message': message,
      'details': details,
      'timestamp': timestamp.toIso8601String(),
      'metadata': metadata,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ARError &&
        other.type == type &&
        other.message == message &&
        other.timestamp == timestamp;
  }

  @override
  int get hashCode => Object.hash(type, message, timestamp);

  @override
  String toString() => 'ARError(type: $type, message: $message)';
}

/// Export metadata for AR data
class ExportMetadata {
  final DateTime timestamp;
  final String deviceModel;
  final String appVersion;
  final String arEngineVersion;
  final Map<String, dynamic> scanMetrics;

  const ExportMetadata({
    required this.timestamp,
    required this.deviceModel,
    required this.appVersion,
    required this.arEngineVersion,
    required this.scanMetrics,
  });

  /// Create from JSON
  factory ExportMetadata.fromJson(Map<String, dynamic> json) {
    return ExportMetadata(
      timestamp: DateTime.parse(json['timestamp'] as String),
      deviceModel: json['device_model'] as String,
      appVersion: json['app_version'] as String,
      arEngineVersion: json['ar_engine_version'] as String,
      scanMetrics: Map<String, dynamic>.from(json['scan_metrics'] as Map),
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'timestamp': timestamp.toIso8601String(),
      'device_model': deviceModel,
      'app_version': appVersion,
      'ar_engine_version': arEngineVersion,
      'scan_metrics': scanMetrics,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ExportMetadata &&
        other.timestamp == timestamp &&
        other.deviceModel == deviceModel &&
        other.appVersion == appVersion &&
        other.arEngineVersion == arEngineVersion;
  }

  @override
  int get hashCode =>
      Object.hash(timestamp, deviceModel, appVersion, arEngineVersion);

  @override
  String toString() =>
      'ExportMetadata(timestamp: $timestamp, device: $deviceModel)';
}

/// Complete AR export data structure
class ARExportData {
  final List<PlacedObject> placedObjects;
  final List<DetectedPlane> detectedPlanes;
  final Map<String, dynamic> arReferenceData;
  final ExportMetadata metadata;

  const ARExportData({
    required this.placedObjects,
    required this.detectedPlanes,
    required this.arReferenceData,
    required this.metadata,
  });

  /// Get total number of objects
  int get objectCount => placedObjects.length;

  /// Get total scanned area
  double get totalScannedArea {
    return detectedPlanes.fold(0.0, (sum, plane) => sum + plane.area);
  }

  /// Get objects by type
  List<PlacedObject> getObjectsByType(BathroomItemType type) {
    return placedObjects.where((obj) => obj.type == type).toList();
  }

  /// Get horizontal planes only
  List<DetectedPlane> get horizontalPlanes {
    return detectedPlanes
        .where((plane) => plane.type == PlaneType.horizontal)
        .toList();
  }

  /// Get vertical planes only
  List<DetectedPlane> get verticalPlanes {
    return detectedPlanes
        .where((plane) => plane.type == PlaneType.vertical)
        .toList();
  }

  /// Convert to legacy LayoutData for compatibility
  LayoutData toLayoutData(String projectId) {
    return LayoutData(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      projectId: projectId,
      items: placedObjects.map((obj) => obj.toBathroomItem()).toList(),
      createdAt: metadata.timestamp,
    );
  }

  /// Create from JSON
  factory ARExportData.fromJson(Map<String, dynamic> json) {
    return ARExportData(
      placedObjects: (json['placed_objects'] as List)
          .map((obj) => PlacedObject.fromJson(obj as Map<String, dynamic>))
          .toList(),
      detectedPlanes: (json['detected_planes'] as List)
          .map((plane) => DetectedPlane.fromJson(plane as Map<String, dynamic>))
          .toList(),
      arReferenceData: Map<String, dynamic>.from(
        json['ar_reference_data'] as Map,
      ),
      metadata: ExportMetadata.fromJson(
        json['metadata'] as Map<String, dynamic>,
      ),
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'placed_objects': placedObjects.map((obj) => obj.toJson()).toList(),
      'detected_planes': detectedPlanes.map((plane) => plane.toJson()).toList(),
      'ar_reference_data': arReferenceData,
      'metadata': metadata.toJson(),
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ARExportData &&
        other.placedObjects.length == placedObjects.length &&
        other.detectedPlanes.length == detectedPlanes.length &&
        other.metadata == metadata;
  }

  @override
  int get hashCode =>
      Object.hash(placedObjects.length, detectedPlanes.length, metadata);

  @override
  String toString() =>
      'ARExportData(objects: ${objectCount}, planes: ${detectedPlanes.length})';
}
