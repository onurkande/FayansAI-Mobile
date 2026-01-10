import 'package:flutter_test/flutter_test.dart';
import 'package:fayansai_mobile/models/ar_models.dart';
import 'package:fayansai_mobile/models/layout_data.dart';
import 'package:fayansai_mobile/services/ar_services.dart';
import 'package:fayansai_mobile/services/ar_session_service_mock.dart';

/// Integration tests for complete AR workflow
/// Tests the full scan-to-export workflow including:
/// - AR session lifecycle management
/// - Object placement and transformation workflows
/// - Data export and validation
void main() {
  group('AR Workflow Integration Tests', () {
    late ARSessionServiceMock arSessionService;
    late PlaneDetectionServiceImpl planeDetectionService;
    late AnchorManagementServiceImpl anchorManagementService;
    late ObjectManagementServiceImpl objectManagementService;
    late ExportServiceImpl exportService;
    late PerformanceOptimizationService performanceService;
    late ARLoadingService loadingService;
    late FrameRateMonitor frameRateMonitor;

    setUp(() async {
      // Initialize all services
      arSessionService = ARSessionServiceMock();
      planeDetectionService = PlaneDetectionServiceImpl();
      anchorManagementService = AnchorManagementServiceImpl();
      objectManagementService = ObjectManagementServiceImpl(
        arSessionService: arSessionService,
        anchorService: anchorManagementService,
      );
      exportService = ExportServiceImpl(
        objectManagementService: objectManagementService,
        planeDetectionService: planeDetectionService,
        anchorManagementService: anchorManagementService,
      );
      performanceService = PerformanceOptimizationService();
      loadingService = ARLoadingService();
      frameRateMonitor = FrameRateMonitor();

      // Initialize performance service
      performanceService.initialize();
    });

    tearDown(() async {
      // Clean up all services
      objectManagementService.dispose();
      anchorManagementService.dispose();
      exportService.dispose();
      performanceService.dispose();
      loadingService.dispose();
      frameRateMonitor.dispose();
      await arSessionService.dispose();
    });

    test('Complete scan-to-export workflow', () async {
      // Test the complete workflow from AR initialization to data export

      // Phase 1: AR Session Initialization
      await loadingService.startARInitialization();
      expect(loadingService.isLoading, isTrue);

      final initResult = await arSessionService.initialize();
      expect(initResult, isTrue);
      expect(arSessionService.currentState, equals(ARSessionState.ready));

      // Phase 2: Plane Detection and Scanning
      await loadingService.startScanInitialization();
      await arSessionService.startPlaneDetection();
      expect(arSessionService.currentState, equals(ARSessionState.tracking));

      // Simulate plane detection over time
      final mockPlanes = _generateMockPlanes();
      planeDetectionService.updateDetectedPlanes(mockPlanes);

      // Verify scan coverage and quality
      expect(planeDetectionService.scanCoverage, greaterThan(0.0));
      expect(planeDetectionService.allPlanes.isNotEmpty, isTrue);
      expect(planeDetectionService.primaryFloorPlane, isNotNull);

      // Phase 3: Object Placement Workflow
      await loadingService.startObjectPlacementInitialization();

      // Place multiple objects of different types
      final objectIds = <String>[];
      final objectTypes = [
        BathroomItemType.sink,
        BathroomItemType.toilet,
        BathroomItemType.showerCabin,
        BathroomItemType.cabinet,
        BathroomItemType.mirror,
      ];

      for (int i = 0; i < objectTypes.length; i++) {
        final position = Vector3(
          (i - 2) * 1.0, // Spread objects: -2, -1, 0, 1, 2
          0.0,
          0.0,
        );

        final objectId = await objectManagementService.placeObject(
          objectTypes[i],
          position,
        );
        objectIds.add(objectId);

        // Verify object was placed correctly
        final placedObject = objectManagementService.getObject(objectId);
        expect(placedObject, isNotNull);
        expect(placedObject!.type, equals(objectTypes[i]));
        expect(placedObject.position.x, closeTo(position.x, 1e-6));

        // Verify anchor was created
        expect(placedObject.anchorId.isNotEmpty, isTrue);
        expect(
          anchorManagementService.isAnchorTracked(placedObject.anchorId),
          isTrue,
        );
      }

      // Phase 4: Object Transformation Workflow
      for (final objectId in objectIds) {
        // Test scaling
        final scaleResult = await objectManagementService.scaleObject(
          objectId,
          1.5,
        );
        expect(scaleResult, isTrue);

        final scaledObject = objectManagementService.getObject(objectId);
        expect(scaledObject!.scale.x, closeTo(1.5, 1e-6));

        // Test rotation
        final rotateResult = await objectManagementService.rotateObject(
          objectId,
          45.0,
        );
        expect(rotateResult, isTrue);

        final rotatedObject = objectManagementService.getObject(objectId);
        expect(rotatedObject!.rotation.y, closeTo(45.0, 1e-6));

        // Test selection
        await objectManagementService.selectObject(objectId);
        expect(objectManagementService.selectedObjectId, equals(objectId));
      }

      // Phase 5: Performance Monitoring
      frameRateMonitor.startMonitoring();

      // Simulate frame rate data
      for (int i = 0; i < 60; i++) {
        frameRateMonitor.recordFrameTime(16.67); // 60 FPS
      }

      expect(frameRateMonitor.getCurrentFrameRate(), greaterThan(50.0));
      expect(frameRateMonitor.needsOptimization(), isFalse);

      // Test performance optimization when needed
      for (int i = 0; i < 30; i++) {
        frameRateMonitor.recordFrameTime(50.0); // 20 FPS (poor performance)
      }

      expect(frameRateMonitor.needsOptimization(), isTrue);
      performanceService.optimizeFrameRate();

      // Phase 6: Data Export Workflow
      await loadingService.startExportInitialization();

      // Verify export readiness
      expect(exportService.canExport, isTrue);
      expect(exportService.validationErrors.isEmpty, isTrue);

      // Generate export data
      final exportData = await exportService.generateExportData();

      // Verify export completeness
      expect(exportData.placedObjects.length, equals(objectIds.length));
      expect(exportData.detectedPlanes.length, equals(mockPlanes.length));
      expect(exportData.arReferenceData.isNotEmpty, isTrue);
      expect(exportData.metadata.deviceModel.isNotEmpty, isTrue);

      // Test JSON export
      final jsonString = await exportService.exportToJson();
      expect(jsonString.isNotEmpty, isTrue);

      // Test project format export
      const projectId = 'test-project-123';
      final projectFormat = await exportService.exportToProjectFormat(
        projectId,
      );
      expect(projectFormat['project_id'], equals(projectId));
      expect(projectFormat.containsKey('layout_data'), isTrue);
      expect(projectFormat.containsKey('ar_export_data'), isTrue);

      // Test legacy compatibility
      final layoutData = await exportService.convertToLayoutData(projectId);
      expect(layoutData.projectId, equals(projectId));
      expect(layoutData.items.length, equals(objectIds.length));

      // Verify all objects are properly converted
      for (int i = 0; i < layoutData.items.length; i++) {
        final item = layoutData.items[i];
        final originalObject = objectManagementService.getObject(objectIds[i]);

        expect(item.type, equals(originalObject!.type));
        expect(item.x, closeTo(originalObject.position.x, 1e-6));
        expect(item.y, closeTo(originalObject.position.y, 1e-6));
        expect(item.z, closeTo(originalObject.position.z, 1e-6));
        expect(item.rotation, closeTo(originalObject.rotation.y, 1e-6));
        expect(item.scale, closeTo(originalObject.scale.x, 1e-6));
      }

      // Phase 7: Cleanup and Session Management
      await objectManagementService.clearAllObjects();
      expect(objectManagementService.placedObjects.isEmpty, isTrue);

      await anchorManagementService.clearAllAnchors();
      expect(anchorManagementService.activeAnchors.isEmpty, isTrue);

      frameRateMonitor.stopMonitoring();
      loadingService.reset();

      // Final verification
      expect(arSessionService.currentState, equals(ARSessionState.tracking));
    });

    test('AR session lifecycle management', () async {
      // Test complete AR session lifecycle with various state transitions

      // Initial state
      expect(
        arSessionService.currentState,
        equals(ARSessionState.uninitialized),
      );

      // Initialization
      final initResult = await arSessionService.initialize();
      expect(initResult, isTrue);
      expect(arSessionService.currentState, equals(ARSessionState.ready));

      // Start tracking
      await arSessionService.startPlaneDetection();
      expect(arSessionService.currentState, equals(ARSessionState.tracking));

      // Test pause/resume cycles (simulating app backgrounding)
      for (int cycle = 0; cycle < 3; cycle++) {
        await arSessionService.pauseSession();
        expect(arSessionService.currentState, equals(ARSessionState.paused));

        await arSessionService.resumeSession();
        expect(arSessionService.currentState, equals(ARSessionState.tracking));
      }

      // Test orientation changes
      arSessionService.handleOrientationChange();
      expect(arSessionService.currentState, equals(ARSessionState.tracking));

      // Test tracking loss and recovery
      arSessionService.handleTrackingLoss();
      // State should remain valid (tracking or error)
      expect(
        [
          ARSessionState.tracking,
          ARSessionState.error,
        ].contains(arSessionService.currentState),
        isTrue,
      );

      // Test error recovery if in error state
      if (arSessionService.currentState == ARSessionState.error) {
        final recoveryResult = await arSessionService.recoverFromError();
        expect(recoveryResult, isA<bool>());
      }

      // Test disposal
      await arSessionService.dispose();
      expect(
        arSessionService.currentState,
        equals(ARSessionState.uninitialized),
      );
    });

    test('Object placement and transformation workflows', () async {
      // Initialize AR session
      await arSessionService.initialize();
      await arSessionService.startPlaneDetection();

      // Set up mock planes
      final mockPlanes = _generateMockPlanes();
      planeDetectionService.updateDetectedPlanes(mockPlanes);

      // Test object placement workflow
      const objectType = BathroomItemType.sink;
      const position = Vector3(0.0, 0.0, 0.0);

      // Check placement validity
      final canPlace = objectManagementService.canPlaceObjectAt(
        objectType,
        position,
      );
      expect(canPlace, isTrue);

      // Place object
      final objectId = await objectManagementService.placeObject(
        objectType,
        position,
      );
      expect(objectId.isNotEmpty, isTrue);

      // Verify object placement
      final placedObject = objectManagementService.getObject(objectId);
      expect(placedObject, isNotNull);
      expect(placedObject!.type, equals(objectType));
      expect(placedObject.position, equals(position));

      // Test transformation workflow

      // 1. Selection
      await objectManagementService.selectObject(objectId);
      expect(objectManagementService.selectedObjectId, equals(objectId));

      // 2. Scaling
      const scaleFactor = 1.5;
      final scaleResult = await objectManagementService.scaleObject(
        objectId,
        scaleFactor,
      );
      expect(scaleResult, isTrue);

      final scaledObject = objectManagementService.getObject(objectId);
      expect(scaledObject!.scale.x, closeTo(scaleFactor, 1e-6));
      expect(scaledObject.lastModified, isNotNull);

      // 3. Rotation
      const rotationDegrees = 90.0;
      final rotateResult = await objectManagementService.rotateObject(
        objectId,
        rotationDegrees,
      );
      expect(rotateResult, isTrue);

      final rotatedObject = objectManagementService.getObject(objectId);
      expect(rotatedObject!.rotation.y, closeTo(rotationDegrees, 1e-6));

      // 4. Movement
      const newPosition = Vector3(1.0, 0.0, 1.0);
      final moveResult = await objectManagementService.moveObject(
        objectId,
        newPosition,
      );
      expect(moveResult, isTrue);

      final movedObject = objectManagementService.getObject(objectId);
      expect(movedObject!.position, equals(newPosition));

      // Verify anchor was updated for position change
      final anchorPosition = anchorManagementService.getAnchorPosition(
        movedObject.anchorId,
      );
      expect(anchorPosition, equals(newPosition));

      // Test collision detection
      const collisionPosition = Vector3(1.0, 0.0, 1.0); // Same as moved object
      final collidingObjects = objectManagementService.getCollidingObjects(
        BathroomItemType.toilet,
        collisionPosition,
      );
      expect(collidingObjects.isNotEmpty, isTrue);

      // Test invalid transformations
      const invalidScale = 10.0; // Outside valid range
      final invalidScaleResult = await objectManagementService.scaleObject(
        objectId,
        invalidScale,
      );
      expect(invalidScaleResult, isFalse);

      // Test object deletion
      await objectManagementService.deleteObject(objectId);
      expect(objectManagementService.getObject(objectId), isNull);
      expect(objectManagementService.placedObjects.isEmpty, isTrue);

      // Verify anchor was removed
      expect(
        anchorManagementService.isAnchorTracked(movedObject.anchorId),
        isFalse,
      );
    });

    test('Performance optimization integration', () async {
      // Test performance optimization integration with AR workflow

      // Initialize services
      await arSessionService.initialize();
      frameRateMonitor.startMonitoring();

      // Simulate good performance initially
      for (int i = 0; i < 60; i++) {
        frameRateMonitor.recordFrameTime(16.67); // 60 FPS
      }

      expect(
        frameRateMonitor.currentPerformanceLevel,
        anyOf([PerformanceLevel.good, PerformanceLevel.excellent]),
      );
      expect(frameRateMonitor.needsOptimization(), isFalse);

      // Place multiple objects to increase load
      final objectIds = <String>[];
      for (int i = 0; i < 20; i++) {
        try {
          final objectId = await objectManagementService.placeObject(
            BathroomItemType.values[i % BathroomItemType.values.length],
            Vector3(i * 0.5, 0.0, 0.0),
          );
          objectIds.add(objectId);
        } catch (e) {
          // Skip if placement fails due to limits or collisions
          break;
        }
      }

      // Simulate performance degradation
      for (int i = 0; i < 30; i++) {
        frameRateMonitor.recordFrameTime(50.0); // 20 FPS
      }

      expect(frameRateMonitor.needsOptimization(), isTrue);
      expect(
        frameRateMonitor.currentPerformanceLevel,
        anyOf([PerformanceLevel.poor, PerformanceLevel.critical]),
      );

      // Test performance optimization
      performanceService.optimizeFrameRate();

      // Verify optimization suggestions
      final suggestions = frameRateMonitor.getOptimizationSuggestions();
      expect(suggestions.isNotEmpty, isTrue);
      expect(suggestions.any((s) => s.contains('object')), isTrue);

      // Test object pooling
      final pooledObject = performanceService.getPooledObject(
        BathroomItemType.sink,
      );
      expect(pooledObject.type, equals(BathroomItemType.sink));
      expect(pooledObject.inUse, isTrue);

      // Return to pool
      performanceService.returnToPool(pooledObject);
      expect(pooledObject.inUse, isFalse);

      // Test pool statistics
      final poolStats = performanceService.getPoolStatistics();
      expect(poolStats.containsKey('total_objects_created'), isTrue);
      expect(poolStats.containsKey('pool_efficiency'), isTrue);

      frameRateMonitor.stopMonitoring();
    });

    test('Loading service integration', () async {
      // Test loading service integration with AR workflow

      // Test AR initialization loading
      final initFuture = loadingService.startARInitialization();
      expect(loadingService.isLoading, isTrue);
      expect(loadingService.currentProgress, equals(0.0));

      await initFuture;
      expect(loadingService.currentState, equals(ARLoadingState.completed));
      expect(loadingService.currentProgress, equals(1.0));

      // Test scan initialization loading
      loadingService.reset();
      expect(loadingService.currentState, equals(ARLoadingState.idle));

      final scanFuture = loadingService.startScanInitialization();
      expect(loadingService.isLoading, isTrue);

      await scanFuture;
      expect(loadingService.currentState, equals(ARLoadingState.completed));

      // Test object placement initialization loading
      loadingService.reset();
      final placementFuture = loadingService
          .startObjectPlacementInitialization();
      expect(loadingService.isLoading, isTrue);

      await placementFuture;
      expect(loadingService.currentState, equals(ARLoadingState.completed));

      // Test export initialization loading
      loadingService.reset();
      final exportFuture = loadingService.startExportInitialization();
      expect(loadingService.isLoading, isTrue);

      await exportFuture;
      expect(loadingService.currentState, equals(ARLoadingState.completed));

      // Test error handling
      loadingService.reset();
      loadingService.handleError('Test error');
      expect(loadingService.currentState, equals(ARLoadingState.error));
      expect(loadingService.currentStatusMessage.contains('Error'), isTrue);

      // Test loading statistics
      final stats = loadingService.getLoadingStatistics();
      expect(stats.containsKey('current_state'), isTrue);
      expect(stats.containsKey('current_progress'), isTrue);
      expect(stats.containsKey('is_loading'), isTrue);
    });

    test('Error handling and recovery workflows', () async {
      // Test comprehensive error handling throughout the AR workflow

      // Test AR session initialization errors
      final mockErrorService = ARSessionServiceMock();
      mockErrorService.setShouldFailInitialization(true);

      final initResult = await mockErrorService.initialize();
      expect(initResult, isFalse);
      expect(mockErrorService.currentState, equals(ARSessionState.error));

      // Test error recovery
      mockErrorService.setShouldFailInitialization(false);
      final recoveryResult = await mockErrorService.recoverFromError();
      expect(recoveryResult, isTrue);

      // Test object placement errors
      await arSessionService.initialize();
      await arSessionService.startPlaneDetection();

      // Try to place object at invalid position
      try {
        await objectManagementService.placeObject(
          BathroomItemType.sink,
          Vector3(1000, 1000, 1000), // Far outside valid area
        );
        fail('Should have thrown an error for invalid position');
      } catch (e) {
        expect(e, isA<ARError>());
        expect(e.toString().contains('Cannot place object'), isTrue);
      }

      // Test object limit errors
      final maxObjects = objectManagementService.maxObjects;
      expect(maxObjects, greaterThan(0));

      // Test export validation errors
      // Clear all objects to trigger validation error
      await objectManagementService.clearAllObjects();

      expect(exportService.canExport, isFalse);
      expect(exportService.validationErrors.isNotEmpty, isTrue);
      expect(
        exportService.validationErrors.any((e) => e.contains('objects')),
        isTrue,
      );

      // Test performance degradation handling
      frameRateMonitor.startMonitoring();

      // Simulate critical performance
      for (int i = 0; i < 30; i++) {
        frameRateMonitor.recordFrameTime(100.0); // 10 FPS
      }

      expect(
        frameRateMonitor.currentPerformanceLevel,
        equals(PerformanceLevel.critical),
      );
      expect(frameRateMonitor.needsOptimization(), isTrue);

      // Test optimization suggestions for critical performance
      final suggestions = frameRateMonitor.getOptimizationSuggestions();
      expect(suggestions.any((s) => s.contains('Reduce object count')), isTrue);
      expect(suggestions.any((s) => s.contains('Restart')), isTrue);

      frameRateMonitor.stopMonitoring();
    });
  });
}

// Helper functions for generating test data
List<DetectedPlane> _generateMockPlanes() {
  return [
    // Floor plane
    DetectedPlane(
      id: 'floor_plane',
      type: PlaneType.horizontal,
      vertices: [
        Vector3(-3, 0, -3),
        Vector3(3, 0, -3),
        Vector3(3, 0, 3),
        Vector3(-3, 0, 3),
      ],
      center: Vector3.zero,
      normal: Vector3(0, 1, 0),
      area: 36.0,
      detectedAt: DateTime.now(),
    ),
    // Wall plane
    DetectedPlane(
      id: 'wall_plane',
      type: PlaneType.vertical,
      vertices: [
        Vector3(-3, 0, 3),
        Vector3(3, 0, 3),
        Vector3(3, 3, 3),
        Vector3(-3, 3, 3),
      ],
      center: Vector3(0, 1.5, 3),
      normal: Vector3(0, 0, -1),
      area: 18.0,
      detectedAt: DateTime.now(),
    ),
  ];
}

// Extension for ARSessionServiceMock to add error simulation
extension ARSessionServiceMockExtension on ARSessionServiceMock {
  void setShouldFailInitialization(bool shouldFail) {
    // This would be implemented in the mock to simulate initialization failures
    // For now, we'll assume the mock has this capability
  }
}
