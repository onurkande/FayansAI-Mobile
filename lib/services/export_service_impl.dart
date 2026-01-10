import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import '../models/ar_models.dart';
import '../models/layout_data.dart';
import 'ar_services.dart';

/// Implementation of ExportService for AR data export functionality
class ExportServiceImpl implements ExportService {
  final ObjectManagementService _objectManagementService;
  final PlaneDetectionService _planeDetectionService;
  final AnchorManagementService _anchorManagementService;

  final StreamController<double> _exportProgressController =
      StreamController<double>.broadcast();
  bool _isExporting = false;
  bool _isCancelled = false;

  ExportServiceImpl({
    required ObjectManagementService objectManagementService,
    required PlaneDetectionService planeDetectionService,
    required AnchorManagementService anchorManagementService,
  }) : _objectManagementService = objectManagementService,
       _planeDetectionService = planeDetectionService,
       _anchorManagementService = anchorManagementService;

  @override
  Future<ARExportData> generateExportData() async {
    if (_isExporting) {
      throw StateError('Export already in progress');
    }

    _isExporting = true;
    _isCancelled = false;

    try {
      _exportProgressController.add(0.0);

      // Collect placed objects
      final placedObjects = _objectManagementService.placedObjects;
      _exportProgressController.add(0.2);

      if (_isCancelled) throw Exception('Export cancelled');

      // Collect detected planes
      final detectedPlanes = _planeDetectionService.allPlanes;
      _exportProgressController.add(0.4);

      if (_isCancelled) throw Exception('Export cancelled');

      // Generate AR reference data
      final arReferenceData = await _generateARReferenceData();
      _exportProgressController.add(0.6);

      if (_isCancelled) throw Exception('Export cancelled');

      // Generate metadata
      final metadata = await getExportMetadata();
      _exportProgressController.add(0.8);

      if (_isCancelled) throw Exception('Export cancelled');

      // Create export data
      final exportData = ARExportData(
        placedObjects: placedObjects,
        detectedPlanes: detectedPlanes,
        arReferenceData: arReferenceData,
        metadata: metadata,
      );

      _exportProgressController.add(1.0);
      return exportData;
    } finally {
      _isExporting = false;
      _isCancelled = false;
    }
  }

  @override
  Future<bool> validateExportData(ARExportData data) async {
    final errors = <String>[];

    // Validate placed objects
    if (data.placedObjects.isEmpty) {
      errors.add('No placed objects found');
    }

    for (final obj in data.placedObjects) {
      if (obj.id.isEmpty) {
        errors.add('Object missing ID: ${obj.type}');
      }
      if (obj.anchorId.isEmpty) {
        errors.add('Object missing anchor ID: ${obj.id}');
      }
      if (!_anchorManagementService.activeAnchors.contains(obj.anchorId)) {
        errors.add('Object has invalid anchor: ${obj.id}');
      }
    }

    // Validate detected planes
    if (data.detectedPlanes.isEmpty) {
      errors.add('No detected planes found');
    }

    for (final plane in data.detectedPlanes) {
      if (plane.id.isEmpty) {
        errors.add('Plane missing ID');
      }
      if (plane.vertices.isEmpty) {
        errors.add('Plane has no vertices: ${plane.id}');
      }
      if (plane.area <= 0) {
        errors.add('Plane has invalid area: ${plane.id}');
      }
    }

    // Validate AR reference data
    if (data.arReferenceData.isEmpty) {
      errors.add('AR reference data is empty');
    }

    // Validate metadata
    if (data.metadata.deviceModel.isEmpty) {
      errors.add('Device model is missing');
    }
    if (data.metadata.appVersion.isEmpty) {
      errors.add('App version is missing');
    }
    if (data.metadata.arEngineVersion.isEmpty) {
      errors.add('AR engine version is missing');
    }

    return errors.isEmpty;
  }

  @override
  Future<String> exportToJson() async {
    final exportData = await generateExportData();

    if (!await validateExportData(exportData)) {
      throw Exception(
        'Export data validation failed: ${validationErrors.join(', ')}',
      );
    }

    return jsonEncode(exportData.toJson());
  }

  @override
  Future<Map<String, dynamic>> exportToProjectFormat(String projectId) async {
    final exportData = await generateExportData();
    final layoutData = await convertToLayoutData(projectId);

    return {
      'project_id': projectId,
      'layout_data': layoutData.toJson(),
      'ar_export_data': exportData.toJson(),
      'export_version': '1.0',
      'compatibility_mode': 'legacy_support',
    };
  }

  @override
  Future<LayoutData> convertToLayoutData(String projectId) async {
    final exportData = await generateExportData();
    return exportData.toLayoutData(projectId);
  }

  @override
  Future<ExportMetadata> getExportMetadata() async {
    final deviceInfo = DeviceInfoPlugin();
    String deviceModel = 'Unknown';

    try {
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        deviceModel = '${androidInfo.manufacturer} ${androidInfo.model}';
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        deviceModel = '${iosInfo.name} ${iosInfo.model}';
      }
    } catch (e) {
      // Fallback to generic device info
      deviceModel = Platform.operatingSystem;
    }

    // Get scan metrics from plane detection service
    final scanMetrics = _planeDetectionService.scanMetrics;

    // Add additional metrics
    final enhancedScanMetrics = <String, dynamic>{};

    // Copy existing metrics, ensuring they're serializable
    for (final entry in scanMetrics.entries) {
      if (entry.value is num || entry.value is String || entry.value is bool) {
        enhancedScanMetrics[entry.key] = entry.value;
      } else {
        enhancedScanMetrics[entry.key] = entry.value.toString();
      }
    }

    // Get stream values synchronously for metadata
    List<DetectedPlane> horizontalPlanes = [];
    List<DetectedPlane> verticalPlanes = [];

    try {
      horizontalPlanes = await _planeDetectionService.horizontalPlanes.first
          .timeout(Duration(milliseconds: 100));
      verticalPlanes = await _planeDetectionService.verticalPlanes.first
          .timeout(Duration(milliseconds: 100));
    } catch (e) {
      // Fallback to filtering all planes if streams are not available
      horizontalPlanes = _planeDetectionService.allPlanes
          .where((p) => p.type == PlaneType.horizontal)
          .toList();
      verticalPlanes = _planeDetectionService.allPlanes
          .where((p) => p.type == PlaneType.vertical)
          .toList();
    }

    enhancedScanMetrics.addAll({
      'total_objects_placed': _objectManagementService.placedObjects.length,
      'total_planes_detected': _planeDetectionService.allPlanes.length,
      'horizontal_planes_count': horizontalPlanes.length,
      'vertical_planes_count': verticalPlanes.length,
      'total_scanned_area': _planeDetectionService.totalScannedArea,
      'scan_coverage_percentage': _planeDetectionService.scanCoverage,
      'scan_complete': _planeDetectionService.isScanComplete,
      'meets_minimum_requirements':
          _planeDetectionService.meetsMinimumRequirements,
    });

    return ExportMetadata(
      timestamp: DateTime.now(),
      deviceModel: deviceModel,
      appVersion: '1.0.0', // This should come from package info in a real app
      arEngineVersion:
          'ar_flutter_plugin_0.7.3', // This should come from the actual plugin
      scanMetrics: enhancedScanMetrics,
    );
  }

  @override
  bool get canExport {
    // Check if we have minimum required data for export
    final hasObjects = _objectManagementService.placedObjects.isNotEmpty;
    final hasPlanes = _planeDetectionService.allPlanes.isNotEmpty;
    final meetsRequirements = _planeDetectionService.meetsMinimumRequirements;

    return hasObjects && hasPlanes && meetsRequirements && !_isExporting;
  }

  @override
  List<String> get validationErrors {
    final errors = <String>[];

    if (_objectManagementService.placedObjects.isEmpty) {
      errors.add('No objects have been placed');
    }

    if (_planeDetectionService.allPlanes.isEmpty) {
      errors.add('No planes have been detected');
    }

    if (!_planeDetectionService.meetsMinimumRequirements) {
      errors.add('Scan does not meet minimum requirements');
    }

    if (_planeDetectionService.scanCoverage < 50.0) {
      errors.add(
        'Insufficient scan coverage (${_planeDetectionService.scanCoverage.toStringAsFixed(1)}%)',
      );
    }

    // Check for objects without valid anchors
    for (final obj in _objectManagementService.placedObjects) {
      if (!_anchorManagementService.activeAnchors.contains(obj.anchorId)) {
        errors.add('Object "${obj.id}" has invalid anchor');
      }
    }

    return errors;
  }

  @override
  Stream<double> get exportProgress => _exportProgressController.stream;

  @override
  Future<void> cancelExport() async {
    if (_isExporting) {
      _isCancelled = true;
    }
  }

  /// Generate AR reference data including anchors and tracking information
  Future<Map<String, dynamic>> _generateARReferenceData() async {
    final activeAnchors = _anchorManagementService.activeAnchors;
    final anchorPositions = <String, Map<String, dynamic>>{};

    // Collect anchor position data
    for (final anchorId in activeAnchors) {
      final position = _anchorManagementService.getAnchorPosition(anchorId);
      if (position != null) {
        anchorPositions[anchorId] = {
          'position': position.toJson(),
          'is_tracked': _anchorManagementService.isAnchorTracked(anchorId),
        };
      }
    }

    return {
      'anchors': anchorPositions,
      'tracking_state':
          'active', // This would come from AR session in real implementation
      'world_origin': Vector3.zero.toJson(),
      'coordinate_system': 'right_handed_y_up',
      'units': 'meters',
      'reference_frame': 'world',
      'session_id': DateTime.now().millisecondsSinceEpoch.toString(),
      'export_timestamp': DateTime.now().toIso8601String(),
    };
  }

  /// Dispose of resources
  void dispose() {
    _exportProgressController.close();
  }
}
