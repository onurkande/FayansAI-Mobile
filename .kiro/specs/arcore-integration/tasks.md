# Implementation Plan: ARCore Integration

## Overview

This implementation plan transforms the existing mock-based scanning and layout editor pages into fully functional AR-powered experiences. The approach follows a service-oriented architecture with clear separation between AR session management, object placement, and data export functionality.

## Tasks

- [x] 1. Setup AR dependencies and project configuration
  - Add ar_flutter_plugin_engine and permission_handler to pubspec.yaml
  - Configure Android manifest for ARCore support and camera permissions
  - Set minimum SDK version to 24+ for ARCore compatibility
  - Add iOS Info.plist camera permission configuration
  - _Requirements: 1.1, 7.5_

- [x] 2. Create core AR service interfaces and data models
  - [x] 2.1 Implement core data models (PlacedObject, DetectedPlane, Transform, Vector3)
    - Create enhanced data models with AR-specific properties
    - Implement transform utilities and mathematical operations
    - Add serialization support for export functionality
    - _Requirements: 6.2, 6.3_

  - [x] 2.2 Write property test for data model operations
    - **Property 7: Export Data Completeness**
    - **Validates: Requirements 6.1, 6.2, 6.3, 6.4, 6.5**

  - [x] 2.3 Create AR service interfaces (ARSessionService, ObjectManagementService, ExportService)
    - Define abstract interfaces for all AR services
    - Implement service contracts and method signatures
    - Add stream-based state management interfaces
    - _Requirements: 1.1, 3.1, 6.1_

- [x] 3. Implement AR Session Service
  - [x] 3.1 Create ARSessionService implementation with ar_flutter_plugin_engine
    - Initialize AR session with plane detection enabled
    - Implement session lifecycle management (start, pause, resume, dispose)
    - Handle camera permissions and AR capability checks
    - _Requirements: 1.1, 1.6, 7.5_

  - [x] 3.2 Write property test for AR session initialization
    - **Property 1: AR Session Initialization Consistency**
    - **Validates: Requirements 1.1, 1.6**

  - [x] 3.3 Implement plane detection and tracking functionality
    - Add horizontal and vertical plane detection
    - Implement plane classification and filtering
    - Create scan coverage calculation logic
    - _Requirements: 1.2, 1.3, 1.4_

  - [x] 3.4 Write property test for plane detection
    - **Property 2: Plane Detection Reliability**
    - **Validates: Requirements 1.2, 1.3**

  - [x] 3.5 Add session state management and error handling
    - Implement background/foreground handling
    - Add tracking loss recovery mechanisms
    - Handle device orientation changes
    - _Requirements: 7.1, 7.2, 7.3, 7.4_

  - [x] 3.6 Write property test for session state management
    - **Property 8: Session State Management**
    - **Validates: Requirements 7.1, 7.2, 7.3, 7.4**

- [x] 4. Checkpoint - Ensure AR session functionality works
  - Ensure all tests pass, ask the user if questions arise.

- [x] 5. Implement Object Management Service
  - [x] 5.1 Create ObjectManagementService with object placement logic
    - Implement hit-test based object placement
    - Add anchor creation and management
    - Create object collection management
    - _Requirements: 3.3, 3.4, 3.5_

  - [x] 5.2 Write property test for object placement
    - **Property 4: Object Placement Anchor Creation**
    - **Validates: Requirements 3.3, 3.4**

  - [x] 5.3 Add object transformation controls (scale, rotate, move)
    - Implement uniform scaling operations
    - Add Y-axis rotation controls
    - Create drag-based repositioning
    - _Requirements: 4.2, 4.3, 4.4, 4.5_

  - [x] 5.4 Write property test for transform operations
    - **Property 5: Transform Operation Consistency**
    - **Validates: Requirements 4.2, 4.3, 4.4, 4.5**

  - [x] 5.5 Implement collision detection and boundary validation
    - Add bounding box collision detection
    - Implement plane boundary validation
    - Create visual collision feedback
    - _Requirements: 3.6, 4.6_

  - [x] 5.6 Write property test for collision detection
    - **Property 6: Collision Detection Accuracy**
    - **Validates: Requirements 3.6, 4.6**

  - [x] 5.7 Add object management operations (select, delete, reset)
    - Implement object selection with visual feedback
    - Add individual object deletion
    - Create reset functionality for clearing all objects
    - _Requirements: 5.1, 5.2, 5.3, 5.4_

  - [x] 5.8 Write property test for object management operations
    - **Property 9: Object Management Operations**
    - **Validates: Requirements 5.1, 5.2, 5.3, 5.4**

- [x] 6. Implement Export Service
  - [x] 6.1 Create ExportService with JSON generation
    - Implement export data structure generation
    - Add metadata collection (device info, timestamps)
    - Create JSON serialization with validation
    - _Requirements: 6.1, 6.2, 6.3, 6.4, 6.5, 6.6_

  - [x] 6.2 Write property test for export data validation
    - **Property 7: Export Data Completeness**
    - **Validates: Requirements 6.1, 6.2, 6.3, 6.4, 6.5**

- [x] 7. Update ScanPage with AR functionality
  - [x] 7.1 Integrate ARSessionService into existing ScanPage
    - Replace mock camera preview with AR view
    - Add real-time plane detection visualization
    - Implement scan coverage feedback using detected planes
    - _Requirements: 1.2, 1.3, 1.4, 2.2_

  - [x] 7.2 Write property test for scan coverage feedback
    - **Property 3: Scan Coverage Feedback Consistency**
    - **Validates: Requirements 1.4, 2.2**

  - [x] 7.3 Add user guidance and environmental feedback
    - Implement lighting condition detection and warnings
    - Add motion speed detection and guidance
    - Create scan completion indicators
    - _Requirements: 2.1, 2.3, 2.4, 2.5_

  - [x] 7.4 Write property test for user guidance responsiveness
    - **Property 10: User Guidance Responsiveness**
    - **Validates: Requirements 2.3, 2.4, 2.5**

- [x] 8. Update LayoutEditorPage with AR object placement
  - [x] 8.1 Integrate ObjectManagementService into existing LayoutEditorPage
    - Replace mock 3D viewer with AR scene display
    - Add real object placement using hit-test on detected planes
    - Implement visual object representation with anchors
    - _Requirements: 3.1, 3.2, 3.3, 3.4_

  - [x] 8.2 Add transformation controls to placed objects
    - Implement object selection with visual highlighting
    - Add gesture-based scaling, rotation, and positioning
    - Create real-time transformation feedback
    - _Requirements: 4.1, 4.2, 4.3, 4.4, 4.5_

  - [x] 8.3 Integrate collision detection and boundary validation
    - Add visual collision feedback for overlapping objects
    - Implement placement boundary validation
    - Create user feedback for invalid placements
    - _Requirements: 3.6, 4.6_

- [x] 9. Add data export functionality
  - [x] 9.1 Integrate ExportService into LayoutEditorPage
    - Add export button and functionality
    - Implement export data generation with validation
    - Create compatibility with existing project structure
    - _Requirements: 6.1, 6.2, 6.3, 6.4, 6.5, 6.6_

  - [x] 9.2 Add export validation and error handling
    - Implement pre-export data validation
    - Add error handling for export failures
    - Create user feedback for export status
    - _Requirements: 6.6_

- [x] 10. Implement comprehensive error handling
  - [x] 10.1 Add AR session error handling
    - Handle ARCore unavailability with clear error messages
    - Implement camera permission error handling
    - Add tracking loss recovery mechanisms
    - _Requirements: 1.6, 7.4, 7.6_

  - [x] 10.2 Add object management error handling
    - Implement invalid placement prevention
    - Add transform limits and validation
    - Handle memory constraints gracefully
    - _Requirements: 4.6, 8.6_

- [x] 11. Performance optimization and testing
  - [x] 11.1 Implement performance optimizations
    - Add object pooling for efficient memory usage
    - Implement frame rate optimization techniques
    - Create loading indicators for AR initialization
    - _Requirements: 8.5, 8.6_

  - [x] 11.2 Write integration tests for complete AR workflow
    - Test complete scan-to-export workflow
    - Validate AR session lifecycle management
    - Test object placement and transformation workflows

- [x] 12. Final checkpoint - Complete system integration
  - Ensure all tests pass, ask the user if questions arise.

## Notes

- Each task references specific requirements for traceability
- Checkpoints ensure incremental validation
- Property tests validate universal correctness properties
- Unit tests validate specific examples and edge cases
- The implementation follows the service-oriented architecture defined in the design document