import 'dart:async';
import '../models/ar_models.dart';
import '../models/layout_data.dart';

// Export implementations
export 'ar_session_service_impl.dart';
export 'object_management_service_impl.dart';
export 'plane_detection_service_impl.dart';
export 'collision_detection_service_impl.dart';
export 'anchor_management_service_impl.dart';
export 'export_service_impl.dart';
export 'performance_optimization_service.dart';
export 'ar_loading_service.dart';
export 'frame_rate_monitor.dart';

/// Abstract interface for AR session management
/// Handles ARCore/ARKit session lifecycle, plane detection, and tracking
abstract class ARSessionService {
  /// Initialize the AR session
  /// Returns true if initialization is successful, false otherwise
  Future<bool> initialize();

  /// Start plane detection for horizontal and vertical surfaces
  Future<void> startPlaneDetection();

  /// Pause the AR session (e.g., when app goes to background)
  Future<void> pauseSession();

  /// Resume the AR session (e.g., when app returns to foreground)
  Future<void> resumeSession();

  /// Dispose of the AR session and clean up resources
  Future<void> dispose();

  /// Stream of detected planes (updated in real-time)
  Stream<List<DetectedPlane>> get detectedPlanes;

  /// Stream of AR session state changes
  Stream<ARSessionState> get sessionState;

  /// Stream of AR errors
  Stream<ARError> get errors;

  /// Get current session state
  ARSessionState get currentState;

  /// Get last error (null if no error)
  ARError? get lastError;

  /// Check if AR is supported on this device
  Future<bool> get isARSupported;

  /// Check if camera permissions are granted
  Future<bool> get hasCameraPermission;

  /// Request camera permissions
  Future<bool> requestCameraPermission();

  /// Get scan coverage percentage (0.0 to 1.0)
  double get scanCoverage;

  /// Check if scan is complete (sufficient coverage achieved)
  bool get isScanComplete;

  /// Perform hit test at screen coordinates
  /// Returns world position if hit test succeeds, null otherwise
  Future<Vector3?> hitTest(double screenX, double screenY);

  /// Create an anchor at the specified world position
  /// Returns anchor ID if successful, null otherwise
  Future<String?> createAnchor(Vector3 worldPosition);

  /// Remove an anchor by ID
  Future<void> removeAnchor(String anchorId);

  /// Handle device orientation changes
  void handleOrientationChange();

  /// Handle tracking loss and recovery
  void handleTrackingLoss();

  /// Attempt to recover from error state
  Future<bool> recoverFromError();

  /// Check if current error is recoverable
  bool get canRecover;

  /// Get system health status
  Map<String, dynamic> get systemHealth;

  /// Force restart AR session (for critical errors)
  Future<bool> restartSession();
}

/// Abstract interface for object management in AR space
/// Handles 3D object placement, transformation, and lifecycle management
abstract class ObjectManagementService {
  /// Place an object at the specified position
  /// Returns the placed object ID if successful
  /// Throws ARError for placement failures
  Future<String> placeObject(BathroomItemType type, Vector3 position);

  /// Update the transform of a placed object
  /// Throws ARError for invalid transforms or object not found
  Future<void> updateObjectTransform(String objectId, Transform transform);

  /// Select an object by ID
  /// Throws ARError if object not found
  Future<void> selectObject(String objectId);

  /// Deselect the currently selected object
  Future<void> deselectObject();

  /// Delete a specific object by ID
  /// Throws ARError if object not found
  Future<void> deleteObject(String objectId);

  /// Clear all placed objects
  Future<void> clearAllObjects();

  /// Get all currently placed objects
  List<PlacedObject> get placedObjects;

  /// Stream of object updates (placement, transformation, deletion)
  Stream<List<PlacedObject>> get objectUpdates;

  /// Stream of object management errors
  Stream<ARError> get errors;

  /// Get the currently selected object ID (null if none selected)
  String? get selectedObjectId;

  /// Stream of selection changes
  Stream<String?> get selectionUpdates;

  /// Check if an object can be placed at the specified position
  /// Returns true if placement is valid, false if it would cause collision
  bool canPlaceObjectAt(BathroomItemType type, Vector3 position);

  /// Get objects that would collide with placement at position
  List<PlacedObject> getCollidingObjects(
    BathroomItemType type,
    Vector3 position,
  );

  /// Validate object transform (check boundaries, collisions, etc.)
  bool isValidTransform(String objectId, Transform transform);

  /// Get object by ID
  PlacedObject? getObject(String objectId);

  /// Get objects by type
  List<PlacedObject> getObjectsByType(BathroomItemType type);

  /// Move object to a new position (with collision checking)
  Future<bool> moveObject(String objectId, Vector3 newPosition);

  /// Scale object uniformly
  Future<bool> scaleObject(String objectId, double scaleFactor);

  /// Rotate object around Y-axis
  Future<bool> rotateObject(String objectId, double rotationDegrees);

  /// Get current object count
  int get objectCount;

  /// Get maximum allowed objects
  int get maxObjects;

  /// Check if object limit would be exceeded
  bool get wouldExceedLimit;

  /// Get memory usage statistics
  Map<String, dynamic> get memoryUsage;

  /// Validate all objects and fix any issues
  Future<List<ARError>> validateAndFixObjects();

  /// Get suggested placement positions for object type
  List<Vector3> getSuggestedPlacements(BathroomItemType type);
}

/// Abstract interface for data export functionality
/// Manages serialization and export of AR placement data
abstract class ExportService {
  /// Generate complete export data including all placed objects and AR reference data
  Future<ARExportData> generateExportData();

  /// Validate export data format and completeness
  Future<bool> validateExportData(ARExportData data);

  /// Export data to JSON string
  Future<String> exportToJson();

  /// Export data compatible with existing project structure
  Future<Map<String, dynamic>> exportToProjectFormat(String projectId);

  /// Convert AR data to legacy LayoutData format
  Future<LayoutData> convertToLayoutData(String projectId);

  /// Get export metadata (device info, timestamps, etc.)
  Future<ExportMetadata> getExportMetadata();

  /// Validate that all required data is present for export
  bool get canExport;

  /// Get export validation errors (empty list if valid)
  List<String> get validationErrors;

  /// Stream of export progress (0.0 to 1.0)
  Stream<double> get exportProgress;

  /// Cancel ongoing export operation
  Future<void> cancelExport();
}

/// Abstract interface for plane detection and management
/// Specialized service for AR plane detection functionality
abstract class PlaneDetectionService {
  /// Stream of horizontal planes (floors, tables, etc.)
  Stream<List<DetectedPlane>> get horizontalPlanes;

  /// Stream of vertical planes (walls, doors, etc.)
  Stream<List<DetectedPlane>> get verticalPlanes;

  /// Get all currently detected planes
  List<DetectedPlane> get allPlanes;

  /// Get scan coverage as a percentage (0.0 to 100.0)
  double get scanCoverage;

  /// Check if scan is complete based on coverage and plane quality
  bool get isScanComplete;

  /// Get the largest horizontal plane (typically the floor)
  DetectedPlane? get primaryFloorPlane;

  /// Get all wall planes
  List<DetectedPlane> get wallPlanes;

  /// Check if a point is within any detected plane boundaries
  bool isPointOnPlane(Vector3 point);

  /// Find the closest plane to a given point
  DetectedPlane? findClosestPlane(Vector3 point);

  /// Get plane by ID
  DetectedPlane? getPlane(String planeId);

  /// Calculate total scanned area
  double get totalScannedArea;

  /// Get scan quality metrics
  Map<String, dynamic> get scanMetrics;

  /// Check if minimum scan requirements are met
  bool get meetsMinimumRequirements;
}

/// Abstract interface for collision detection
/// Handles spatial collision detection between objects and boundaries
abstract class CollisionDetectionService {
  /// Check if two objects would collide
  bool checkObjectCollision(PlacedObject obj1, PlacedObject obj2);

  /// Check if an object at the given transform would collide with existing objects
  bool checkCollisionAtTransform(
    BathroomItemType type,
    Transform transform, {
    String? excludeObjectId,
  });

  /// Get all objects that would collide with the given object
  List<PlacedObject> getCollidingObjects(PlacedObject object);

  /// Check if an object is within plane boundaries
  bool isWithinPlaneBoundaries(PlacedObject object, List<DetectedPlane> planes);

  /// Get the bounding box for an object type
  Map<String, Vector3> getBoundingBox(BathroomItemType type);

  /// Check if a position is valid for object placement
  bool isValidPlacement(
    BathroomItemType type,
    Vector3 position,
    List<DetectedPlane> planes,
  );

  /// Get suggested placement positions that avoid collisions
  List<Vector3> getSuggestedPlacements(
    BathroomItemType type,
    List<DetectedPlane> planes,
  );

  /// Calculate minimum distance between objects for the given types
  double getMinimumDistance(BathroomItemType type1, BathroomItemType type2);
}

/// Abstract interface for AR anchor management
/// Handles creation, tracking, and lifecycle of AR anchors
abstract class AnchorManagementService {
  /// Create an anchor at the specified world position
  Future<String?> createAnchor(Vector3 worldPosition);

  /// Remove an anchor by ID
  Future<void> removeAnchor(String anchorId);

  /// Get anchor position by ID
  Vector3? getAnchorPosition(String anchorId);

  /// Check if an anchor is still being tracked
  bool isAnchorTracked(String anchorId);

  /// Get all active anchor IDs
  List<String> get activeAnchors;

  /// Stream of anchor tracking updates
  Stream<Map<String, bool>> get anchorTrackingUpdates;

  /// Update anchor position (for tracking updates)
  void updateAnchorPosition(String anchorId, Vector3 newPosition);

  /// Handle anchor tracking loss
  void handleAnchorLoss(String anchorId);

  /// Cleanup all anchors
  Future<void> clearAllAnchors();
}
