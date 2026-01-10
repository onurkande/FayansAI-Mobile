# Design Document: ARCore Integration

## Overview

This design document outlines the integration of ARCore functionality into the existing Flutter bathroom design application. The integration will transform the current mock-based scanning and layout editor pages into fully functional AR-powered experiences using `ar_flutter_plugin_engine` for cross-platform AR capabilities and ARCore-specific features for Android devices.

The system will enable users to scan their physical bathroom spaces using AR technology, place 3D bathroom fixtures in the scanned environment, and export the placement data for further processing by AI systems. The design emphasizes user experience, performance, and data consistency while maintaining compatibility with the existing project structure.

## Architecture

### High-Level Architecture

```mermaid
graph TB
    UI[Flutter UI Layer] --> ARS[AR Session Service]
    UI --> OMS[Object Management Service]
    UI --> EXS[Export Service]
    
    ARS --> ARPE[ar_flutter_plugin_engine]
    ARS --> PDS[Plane Detection Service]
    ARS --> AMS[Anchor Management Service]
    
    OMS --> OTS[Object Transform Service]
    OMS --> CDS[Collision Detection Service]
    
    EXS --> JES[JSON Export Service]
    EXS --> VDS[Validation Service]
    
    ARPE --> ARCore[ARCore SDK]
    ARPE --> ARKit[ARKit SDK]
```

### Service Layer Architecture

The AR integration follows a service-oriented architecture with clear separation of concerns:

1. **AR Session Service**: Manages ARCore/ARKit session lifecycle, plane detection, and tracking
2. **Object Management Service**: Handles 3D object placement, transformation, and state management
3. **Export Service**: Manages data serialization and export functionality
4. **Validation Service**: Ensures data integrity and format compliance

### Data Flow

```mermaid
sequenceDiagram
    participant User
    participant ScanPage
    participant ARSessionService
    participant LayoutEditor
    participant ObjectManager
    participant ExportService
    
    User->>ScanPage: Start Scanning
    ScanPage->>ARSessionService: Initialize AR Session
    ARSessionService->>ARSessionService: Detect Planes
    ARSessionService->>ScanPage: Update Coverage
    User->>ScanPage: Complete Scan
    ScanPage->>LayoutEditor: Navigate with Scan Data
    
    User->>LayoutEditor: Select Object
    User->>LayoutEditor: Tap to Place
    LayoutEditor->>ObjectManager: Place Object
    ObjectManager->>ObjectManager: Create Anchor
    User->>LayoutEditor: Transform Object
    ObjectManager->>ObjectManager: Update Transform
    
    User->>LayoutEditor: Export
    LayoutEditor->>ExportService: Generate Export Data
    ExportService->>ExportService: Validate Data
    ExportService->>LayoutEditor: Return JSON
```

## Components and Interfaces

### AR Session Service

**Purpose**: Manages the AR session lifecycle and core AR functionality.

**Key Responsibilities**:
- Initialize and manage ARCore/ARKit sessions
- Handle plane detection and tracking
- Manage camera permissions and lifecycle
- Provide session state management

**Interface**:
```dart
abstract class ARSessionService {
  Future<bool> initialize();
  Future<void> startPlaneDetection();
  Future<void> pauseSession();
  Future<void> resumeSession();
  Stream<List<ARPlane>> get detectedPlanes;
  Stream<ARSessionState> get sessionState;
  Future<void> dispose();
}
```

### Object Management Service

**Purpose**: Handles 3D object placement, transformation, and lifecycle management.

**Key Responsibilities**:
- Manage placed object collection
- Handle object transformations (position, rotation, scale)
- Provide collision detection
- Maintain object-anchor relationships

**Interface**:
```dart
abstract class ObjectManagementService {
  Future<String> placeObject(BathroomItemType type, Vector3 position);
  Future<void> updateObjectTransform(String objectId, Transform transform);
  Future<void> deleteObject(String objectId);
  Future<void> clearAllObjects();
  List<PlacedObject> get placedObjects;
  Stream<List<PlacedObject>> get objectUpdates;
}
```

### Export Service

**Purpose**: Manages data serialization and export functionality.

**Key Responsibilities**:
- Generate JSON export data
- Validate data format and completeness
- Include AR reference data and metadata
- Ensure compatibility with existing project structure

**Interface**:
```dart
abstract class ExportService {
  Future<Map<String, dynamic>> generateExportData();
  Future<bool> validateExportData(Map<String, dynamic> data);
  Future<String> exportToJson();
}
```

### Plane Detection Service

**Purpose**: Specialized service for AR plane detection and management.

**Key Responsibilities**:
- Process ARCore plane detection results
- Classify planes (horizontal/vertical)
- Provide plane visualization data
- Calculate scan coverage metrics

**Interface**:
```dart
abstract class PlaneDetectionService {
  Stream<List<DetectedPlane>> get horizontalPlanes;
  Stream<List<DetectedPlane>> get verticalPlanes;
  double get scanCoverage;
  bool get isScanComplete;
}
```

## Data Models

### Core Data Structures

```dart
// Enhanced BathroomItem with AR-specific data
class PlacedObject {
  final String id;
  final BathroomItemType type;
  final Vector3 position;
  final Vector3 rotation;
  final Vector3 scale;
  final String anchorId;
  final DateTime placedAt;
  
  PlacedObject({
    required this.id,
    required this.type,
    required this.position,
    required this.rotation,
    required this.scale,
    required this.anchorId,
    required this.placedAt,
  });
}

// AR Plane representation
class DetectedPlane {
  final String id;
  final PlaneType type; // horizontal, vertical
  final List<Vector3> vertices;
  final Vector3 center;
  final Vector3 normal;
  final double area;
  
  DetectedPlane({
    required this.id,
    required this.type,
    required this.vertices,
    required this.center,
    required this.normal,
    required this.area,
  });
}

// AR Session state
enum ARSessionState {
  uninitialized,
  initializing,
  ready,
  tracking,
  paused,
  error,
}

// Export data structure
class ARExportData {
  final List<PlacedObject> placedObjects;
  final List<DetectedPlane> detectedPlanes;
  final Map<String, dynamic> arReferenceData;
  final ExportMetadata metadata;
  
  ARExportData({
    required this.placedObjects,
    required this.detectedPlanes,
    required this.arReferenceData,
    required this.metadata,
  });
}

class ExportMetadata {
  final DateTime timestamp;
  final String deviceModel;
  final String appVersion;
  final String arEngineVersion;
  final Map<String, dynamic> scanMetrics;
  
  ExportMetadata({
    required this.timestamp,
    required this.deviceModel,
    required this.appVersion,
    required this.arEngineVersion,
    required this.scanMetrics,
  });
}
```

### Transform Utilities

```dart
class Transform {
  final Vector3 position;
  final Vector3 rotation;
  final Vector3 scale;
  
  Transform({
    required this.position,
    required this.rotation,
    required this.scale,
  });
  
  Matrix4 toMatrix4();
  Transform lerp(Transform other, double t);
  Transform copyWith({Vector3? position, Vector3? rotation, Vector3? scale});
}

class Vector3 {
  final double x, y, z;
  
  Vector3(this.x, this.y, this.z);
  
  Vector3 operator +(Vector3 other);
  Vector3 operator -(Vector3 other);
  Vector3 operator *(double scalar);
  double dot(Vector3 other);
  Vector3 cross(Vector3 other);
  double get magnitude;
  Vector3 get normalized;
}
```

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system-essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### Property 1: AR Session Initialization Consistency
*For any* AR session initialization attempt, the session should either successfully initialize with plane detection enabled or fail with a clear error message, never leaving the system in an undefined state.
**Validates: Requirements 1.1, 1.6**

### Property 2: Plane Detection Reliability
*For any* active AR scanning session, when horizontal or vertical surfaces are present in the camera view, the system should detect and track corresponding planes within a reasonable time frame.
**Validates: Requirements 1.2, 1.3**

### Property 3: Scan Coverage Feedback Consistency
*For any* scanning session, the visual feedback about scan coverage should accurately reflect the amount of plane data captured, increasing monotonically as more area is scanned.
**Validates: Requirements 1.4, 2.2**

### Property 4: Object Placement Anchor Creation
*For any* object placement operation on a detected plane, the system should create a stable anchor and maintain the object's position relative to the real world coordinate system.
**Validates: Requirements 3.3, 3.4**

### Property 5: Transform Operation Consistency
*For any* placed object, transformation operations (scale, rotation, position) should update the object's visual representation and internal data consistently, maintaining real-time feedback.
**Validates: Requirements 4.2, 4.3, 4.4, 4.5**

### Property 6: Collision Detection Accuracy
*For any* two objects in the AR scene, when their bounding volumes intersect, the system should provide visual collision feedback and prevent invalid placements.
**Validates: Requirements 3.6, 4.6**

### Property 7: Export Data Completeness
*For any* export operation, the generated JSON should contain all placed object data, AR reference information, and metadata in a format compatible with the existing project structure.
**Validates: Requirements 6.1, 6.2, 6.3, 6.4, 6.5**

### Property 8: Session State Management
*For any* AR session, lifecycle events (background/foreground, orientation changes, tracking loss) should be handled gracefully without losing placed object data or causing crashes.
**Validates: Requirements 7.1, 7.2, 7.3, 7.4**

### Property 9: Object Management Operations
*For any* object management operation (select, delete, reset), the internal object list and visual representation should remain synchronized, with immediate updates reflected in the UI.
**Validates: Requirements 5.1, 5.2, 5.3, 5.4**

### Property 10: User Guidance Responsiveness
*For any* environmental condition change (poor lighting, rapid movement), the system should provide appropriate user guidance within a reasonable response time.
**Validates: Requirements 2.3, 2.4, 2.5**

## Error Handling

### AR Session Errors

**ARCore Unavailable**: When ARCore is not supported or available on the device, display a clear error message with alternative options or requirements.

**Camera Permission Denied**: Handle camera permission denial gracefully with clear instructions for enabling permissions.

**Tracking Lost**: When AR tracking is lost, attempt automatic recovery while providing user feedback and manual recovery options.

**Session Interruption**: Handle app backgrounding, phone calls, and other interruptions by pausing the AR session and restoring state when possible.

### Object Management Errors

**Invalid Placement**: Prevent object placement outside detected plane boundaries with visual feedback and alternative placement suggestions.

**Transform Limits**: Enforce reasonable limits on object scaling and positioning to prevent invalid configurations.

**Memory Constraints**: Handle memory limitations by implementing object pooling and efficient resource management.

### Export Errors

**Data Validation Failures**: Validate export data before generation and provide specific error messages for invalid configurations.

**Serialization Errors**: Handle JSON serialization failures with fallback mechanisms and error reporting.

**Compatibility Issues**: Ensure export data compatibility with existing project structures through validation and migration support.

## Testing Strategy

### Dual Testing Approach

The ARCore integration will be validated through both unit tests and property-based tests to ensure comprehensive coverage:

**Unit Tests**: Focus on specific examples, edge cases, and integration points between AR components. These tests will verify concrete scenarios like successful AR initialization, specific object placement operations, and error handling for known failure conditions.

**Property-Based Tests**: Verify universal properties across all inputs using randomized test data. These tests will validate that the correctness properties hold for various combinations of AR session states, object configurations, and user interactions.

### Property-Based Testing Configuration

Property tests will be implemented using the `test` package with custom generators for AR-specific data types. Each property test will run a minimum of 100 iterations to ensure comprehensive coverage of the input space.

**Test Configuration**:
- Framework: Flutter's built-in `test` package with custom property testing utilities
- Iterations: Minimum 100 per property test
- Generators: Custom generators for Vector3, Transform, PlacedObject, and DetectedPlane data
- Tag Format: **Feature: arcore-integration, Property {number}: {property_text}**

### Unit Testing Focus Areas

**AR Session Management**: Test initialization, lifecycle management, and error conditions with specific device configurations and permission states.

**Object Placement Logic**: Test placement algorithms, collision detection, and transform operations with known object configurations and plane geometries.

**Data Export Functionality**: Test JSON generation, validation, and compatibility with specific project data structures and edge cases.

**UI Integration**: Test the integration between AR services and Flutter UI components, ensuring proper state synchronization and user feedback.

### Performance Considerations

While property-based tests will focus on correctness, performance testing will be conducted separately through:
- Frame rate monitoring during AR sessions
- Memory usage profiling with multiple objects
- Battery consumption analysis during extended use
- Device compatibility testing across different Android versions and hardware configurations