import 'dart:async';
import 'dart:math' as math;

import '../models/ar_models.dart';
import 'ar_services.dart';

/// Concrete implementation of PlaneDetectionService
/// Handles specialized plane detection and management functionality
class PlaneDetectionServiceImpl implements PlaneDetectionService {
  // Plane storage and management
  final List<DetectedPlane> _allPlanes = [];
  final StreamController<List<DetectedPlane>> _horizontalPlanesController =
      StreamController<List<DetectedPlane>>.broadcast();
  final StreamController<List<DetectedPlane>> _verticalPlanesController =
      StreamController<List<DetectedPlane>>.broadcast();

  // Scan metrics
  double _scanCoverage = 0.0;
  final Map<String, dynamic> _scanMetrics = {};

  // Configuration constants
  static const double _minimumPlaneArea = 0.1; // 0.1 square meters minimum
  static const double _minimumScanCoverage = 0.7; // 70% coverage required
  static const double _minimumFloorArea = 2.0; // 2 square meters minimum
  static const double _targetScanArea = 10.0; // 10 square meters target

  @override
  Stream<List<DetectedPlane>> get horizontalPlanes =>
      _horizontalPlanesController.stream;

  @override
  Stream<List<DetectedPlane>> get verticalPlanes =>
      _verticalPlanesController.stream;

  @override
  List<DetectedPlane> get allPlanes => List.unmodifiable(_allPlanes);

  @override
  double get scanCoverage => _scanCoverage;

  @override
  bool get isScanComplete =>
      _scanCoverage >= _minimumScanCoverage &&
      totalScannedArea >= _minimumFloorArea &&
      meetsMinimumRequirements;

  @override
  DetectedPlane? get primaryFloorPlane {
    final horizontalPlanes = _allPlanes
        .where((plane) => plane.type == PlaneType.horizontal)
        .toList();

    if (horizontalPlanes.isEmpty) return null;

    // Return the largest horizontal plane (likely the floor)
    horizontalPlanes.sort((a, b) => b.area.compareTo(a.area));
    return horizontalPlanes.first;
  }

  @override
  List<DetectedPlane> get wallPlanes {
    return _allPlanes
        .where((plane) => plane.type == PlaneType.vertical)
        .toList();
  }

  @override
  bool isPointOnPlane(Vector3 point) {
    for (final plane in _allPlanes) {
      if (plane.containsPoint(point)) {
        return true;
      }
    }
    return false;
  }

  @override
  DetectedPlane? findClosestPlane(Vector3 point) {
    if (_allPlanes.isEmpty) return null;

    DetectedPlane? closestPlane;
    double minDistance = double.infinity;

    for (final plane in _allPlanes) {
      final distance = point.distanceTo(plane.center);
      if (distance < minDistance) {
        minDistance = distance;
        closestPlane = plane;
      }
    }

    return closestPlane;
  }

  @override
  DetectedPlane? getPlane(String planeId) {
    try {
      return _allPlanes.firstWhere((plane) => plane.id == planeId);
    } catch (e) {
      return null;
    }
  }

  @override
  double get totalScannedArea {
    return _allPlanes.fold(0.0, (sum, plane) => sum + plane.area);
  }

  @override
  Map<String, dynamic> get scanMetrics => Map.unmodifiable(_scanMetrics);

  @override
  bool get meetsMinimumRequirements {
    final horizontalArea = _allPlanes
        .where((plane) => plane.type == PlaneType.horizontal)
        .fold(0.0, (sum, plane) => sum + plane.area);

    // Minimum requirements:
    // - At least one significant horizontal plane (floor)
    // - At least 2 square meters of horizontal area
    // - At least one vertical plane (wall) is preferred but not required
    return horizontalArea >= _minimumFloorArea &&
        _allPlanes.where((p) => p.type == PlaneType.horizontal).isNotEmpty;
  }

  /// Update the detected planes from AR session
  void updateDetectedPlanes(List<DetectedPlane> newPlanes) {
    // Filter out planes that are too small
    final filteredPlanes = newPlanes
        .where((plane) => plane.area >= _minimumPlaneArea)
        .toList();

    // Classify and merge planes
    final classifiedPlanes = _classifyPlanes(filteredPlanes);

    // Update internal storage
    _allPlanes.clear();
    _allPlanes.addAll(classifiedPlanes);

    // Update scan coverage and metrics
    _updateScanCoverage();
    _updateScanMetrics();

    // Notify listeners
    _notifyPlaneUpdates();
  }

  /// Classify planes based on their normal vectors and positions
  List<DetectedPlane> _classifyPlanes(List<DetectedPlane> planes) {
    final classifiedPlanes = <DetectedPlane>[];

    for (final plane in planes) {
      final classifiedPlane = _classifyPlane(plane);
      classifiedPlanes.add(classifiedPlane);
    }

    // Merge similar planes to reduce noise
    return _mergeSimilarPlanes(classifiedPlanes);
  }

  /// Classify a single plane based on its normal vector
  DetectedPlane _classifyPlane(DetectedPlane plane) {
    final normal = plane.normal.normalized;

    // Check if it's horizontal (normal points up or down)
    final upDot = normal.dot(const Vector3(0, 1, 0)).abs();
    final downDot = normal.dot(const Vector3(0, -1, 0)).abs();

    if (upDot > 0.8 || downDot > 0.8) {
      // Horizontal plane (floor or ceiling)
      return DetectedPlane(
        id: plane.id,
        type: PlaneType.horizontal,
        vertices: plane.vertices,
        center: plane.center,
        normal: plane.normal,
        area: plane.area,
        detectedAt: plane.detectedAt,
      );
    }

    // Check if it's vertical (normal is roughly horizontal)
    final verticalDot = normal.dot(const Vector3(0, 1, 0)).abs();
    if (verticalDot < 0.3) {
      // Vertical plane (wall)
      return DetectedPlane(
        id: plane.id,
        type: PlaneType.vertical,
        vertices: plane.vertices,
        center: plane.center,
        normal: plane.normal,
        area: plane.area,
        detectedAt: plane.detectedAt,
      );
    }

    // Unknown orientation
    return DetectedPlane(
      id: plane.id,
      type: PlaneType.unknown,
      vertices: plane.vertices,
      center: plane.center,
      normal: plane.normal,
      area: plane.area,
      detectedAt: plane.detectedAt,
    );
  }

  /// Merge similar planes to reduce noise and improve stability
  List<DetectedPlane> _mergeSimilarPlanes(List<DetectedPlane> planes) {
    final mergedPlanes = <DetectedPlane>[];
    final processed = <bool>[];

    for (int i = 0; i < planes.length; i++) {
      processed.add(false);
    }

    for (int i = 0; i < planes.length; i++) {
      if (processed[i]) continue;

      final currentPlane = planes[i];
      final similarPlanes = <DetectedPlane>[currentPlane];
      processed[i] = true;

      // Find similar planes
      for (int j = i + 1; j < planes.length; j++) {
        if (processed[j]) continue;

        final otherPlane = planes[j];
        if (_arePlanesSimilar(currentPlane, otherPlane)) {
          similarPlanes.add(otherPlane);
          processed[j] = true;
        }
      }

      // Merge similar planes if we found any
      if (similarPlanes.length > 1) {
        final mergedPlane = _mergePlanes(similarPlanes);
        mergedPlanes.add(mergedPlane);
      } else {
        mergedPlanes.add(currentPlane);
      }
    }

    return mergedPlanes;
  }

  /// Check if two planes are similar enough to be merged
  bool _arePlanesSimilar(DetectedPlane plane1, DetectedPlane plane2) {
    // Must be the same type
    if (plane1.type != plane2.type) return false;

    // Check normal vector similarity
    final normalSimilarity = plane1.normal.normalized.dot(
      plane2.normal.normalized,
    );
    if (normalSimilarity < 0.9) return false; // Normals must be very similar

    // Check distance between centers
    final centerDistance = plane1.center.distanceTo(plane2.center);
    if (centerDistance > 1.0) return false; // Centers must be close

    return true;
  }

  /// Merge multiple similar planes into one
  DetectedPlane _mergePlanes(List<DetectedPlane> planes) {
    if (planes.isEmpty) throw ArgumentError('Cannot merge empty plane list');
    if (planes.length == 1) return planes.first;

    // Use the largest plane as the base
    planes.sort((a, b) => b.area.compareTo(a.area));
    final basePlane = planes.first;

    // Calculate merged properties
    final totalArea = planes.fold(0.0, (sum, plane) => sum + plane.area);

    // Average the centers weighted by area
    Vector3 weightedCenter = Vector3.zero;
    for (final plane in planes) {
      final weight = plane.area / totalArea;
      weightedCenter = weightedCenter + (plane.center * weight);
    }

    // Average the normals
    Vector3 averageNormal = Vector3.zero;
    for (final plane in planes) {
      averageNormal = averageNormal + plane.normal;
    }
    averageNormal = averageNormal.normalized;

    // Use the earliest detection time
    DateTime earliestTime = planes.first.detectedAt;
    for (final plane in planes) {
      if (plane.detectedAt.isBefore(earliestTime)) {
        earliestTime = plane.detectedAt;
      }
    }

    return DetectedPlane(
      id: '${basePlane.id}_merged',
      type: basePlane.type,
      vertices: basePlane.vertices, // Use base plane vertices for simplicity
      center: weightedCenter,
      normal: averageNormal,
      area: totalArea,
      detectedAt: earliestTime,
    );
  }

  /// Update scan coverage calculation
  void _updateScanCoverage() {
    final horizontalArea = _allPlanes
        .where((plane) => plane.type == PlaneType.horizontal)
        .fold(0.0, (sum, plane) => sum + plane.area);

    // Calculate coverage as percentage of target area
    _scanCoverage = (horizontalArea / _targetScanArea).clamp(0.0, 1.0);
  }

  /// Update scan metrics for analysis and debugging
  void _updateScanMetrics() {
    final horizontalPlanes = _allPlanes
        .where((plane) => plane.type == PlaneType.horizontal)
        .toList();
    final verticalPlanes = _allPlanes
        .where((plane) => plane.type == PlaneType.vertical)
        .toList();

    _scanMetrics.clear();
    _scanMetrics.addAll({
      'total_planes': _allPlanes.length,
      'horizontal_planes': horizontalPlanes.length,
      'vertical_planes': verticalPlanes.length,
      'total_area': totalScannedArea,
      'horizontal_area': horizontalPlanes.fold(0.0, (sum, p) => sum + p.area),
      'vertical_area': verticalPlanes.fold(0.0, (sum, p) => sum + p.area),
      'scan_coverage': _scanCoverage,
      'largest_plane_area': _allPlanes.isEmpty
          ? 0.0
          : _allPlanes.map((p) => p.area).reduce(math.max),
      'average_plane_area': _allPlanes.isEmpty
          ? 0.0
          : totalScannedArea / _allPlanes.length,
      'scan_quality': _calculateScanQuality(),
    });
  }

  /// Calculate overall scan quality score (0.0 to 1.0)
  double _calculateScanQuality() {
    if (_allPlanes.isEmpty) return 0.0;

    double quality = 0.0;

    // Coverage contributes 40% to quality
    quality += _scanCoverage * 0.4;

    // Plane count contributes 30% (more planes = better coverage)
    final planeCountScore = (_allPlanes.length / 10.0).clamp(0.0, 1.0);
    quality += planeCountScore * 0.3;

    // Area distribution contributes 30% (balanced horizontal/vertical is better)
    final horizontalArea = _allPlanes
        .where((plane) => plane.type == PlaneType.horizontal)
        .fold(0.0, (sum, plane) => sum + plane.area);
    final verticalArea = _allPlanes
        .where((plane) => plane.type == PlaneType.vertical)
        .fold(0.0, (sum, plane) => sum + plane.area);

    if (totalScannedArea > 0) {
      final horizontalRatio = horizontalArea / totalScannedArea;
      final verticalRatio = verticalArea / totalScannedArea;

      // Ideal ratio is around 60% horizontal, 40% vertical
      final idealHorizontal = 0.6;
      final idealVertical = 0.4;

      final horizontalScore =
          1.0 - (horizontalRatio - idealHorizontal).abs() / idealHorizontal;
      final verticalScore =
          1.0 - (verticalRatio - idealVertical).abs() / idealVertical;

      final distributionScore = (horizontalScore + verticalScore) / 2.0;
      quality += distributionScore.clamp(0.0, 1.0) * 0.3;
    }

    return quality.clamp(0.0, 1.0);
  }

  /// Notify listeners of plane updates
  void _notifyPlaneUpdates() {
    final horizontalPlanes = _allPlanes
        .where((plane) => plane.type == PlaneType.horizontal)
        .toList();
    final verticalPlanes = _allPlanes
        .where((plane) => plane.type == PlaneType.vertical)
        .toList();

    if (!_horizontalPlanesController.isClosed) {
      _horizontalPlanesController.add(horizontalPlanes);
    }
    if (!_verticalPlanesController.isClosed) {
      _verticalPlanesController.add(verticalPlanes);
    }
  }

  /// Dispose of resources
  Future<void> dispose() async {
    _allPlanes.clear();
    _scanMetrics.clear();

    if (!_horizontalPlanesController.isClosed) {
      await _horizontalPlanesController.close();
    }
    if (!_verticalPlanesController.isClosed) {
      await _verticalPlanesController.close();
    }
  }
}
