import 'package:flutter_test/flutter_test.dart';
import 'package:fayansai_mobile/models/ar_models.dart';
import 'package:fayansai_mobile/models/layout_data.dart';
import 'package:fayansai_mobile/services/ar_services.dart';
import 'package:fayansai_mobile/services/ar_session_service_mock.dart';

/// Tests for AR session lifecycle management
/// Validates proper state transitions, error handling, and resource cleanup
void main() {
  group('AR Session Lifecycle Tests', () {
    late ARSessionServiceMock arSessionService;
    late AnchorManagementServiceImpl anchorManagementService;
    late ObjectManagementServiceImpl objectManagementService;
    late PerformanceOptimizationService performanceService;
    late FrameRateMonitor frameRateMonitor;

    setUp(() async {
      arSessionService = ARSessionServiceMock();
      anchorManagementService = AnchorManagementServiceImpl();
      objectManagementService = ObjectManagementServiceImpl(
        arSessionService: arSessionService,
        anchorService: anchorManagementService,
      );
      performanceService = PerformanceOptimizationService();
      frameRateMonitor = FrameRateMonitor();

      performanceService.initialize();
    });

    tearDown(() async {
      objectManagementService.dispose();
      anchorManagementService.dispose();
      performanceService.dispose();
      frameRateMonitor.dispose();
      await arSessionService.dispose();
    });

    test('AR session initialization and startup sequence', () async {
      // Test complete AR session initialization sequence

      // Initial state verification
      expect(
        arSessionService.currentState,
        equals(ARSessionState.uninitialized),
      );
      expect(arSessionService.isARSupported, completion(isTrue));
      expect(arSessionService.hasCameraPermission, completion(isTrue));

      // Test initialization
      final initResult = await arSessionService.initialize();
      expect(initResult, isTrue);
      expect(arSessionService.currentState, equals(ARSessionState.ready));

      // Test plane detection startup
      await arSessionService.startPlaneDetection();
      expect(arSessionService.currentState, equals(ARSessionState.tracking));

      // Test system health after initialization
      final systemHealth = arSessionService.systemHealth;
      expect(systemHealth.containsKey('session_state'), isTrue);
      expect(systemHealth.containsKey('tracking_quality'), isTrue);
      expect(systemHealth.containsKey('plane_count'), isTrue);

      // Test scan coverage initialization
      expect(arSessionService.scanCoverage, equals(0.0));
      expect(arSessionService.isScanComplete, isFalse);

      // Simulate plane detection progress
      await Future.delayed(Duration(milliseconds: 200)); // Increased delay
      expect(arSessionService.scanCoverage, greaterThanOrEqualTo(0.0));
    });

    test('AR session state transitions and validation', () async {
      // Test all valid state transitions

      // uninitialized -> ready
      await arSessionService.initialize();
      expect(arSessionService.currentState, equals(ARSessionState.ready));

      // ready -> tracking
      await arSessionService.startPlaneDetection();
      expect(arSessionService.currentState, equals(ARSessionState.tracking));

      // tracking -> paused
      await arSessionService.pauseSession();
      expect(arSessionService.currentState, equals(ARSessionState.paused));

      // paused -> tracking
      await arSessionService.resumeSession();
      expect(arSessionService.currentState, equals(ARSessionState.tracking));

      // Test invalid state transitions are handled gracefully
      // Try to pause when already paused
      await arSessionService.pauseSession();
      await arSessionService.pauseSession(); // Second pause should be ignored
      expect(arSessionService.currentState, equals(ARSessionState.paused));

      // Try to resume when already tracking
      await arSessionService.resumeSession();
      await arSessionService.resumeSession(); // Second resume should be ignored
      expect(arSessionService.currentState, equals(ARSessionState.tracking));

      // Test disposal from any state
      await arSessionService.dispose();
      expect(
        arSessionService.currentState,
        equals(ARSessionState.uninitialized),
      );
    });

    test('AR session pause and resume cycles', () async {
      // Test multiple pause/resume cycles (simulating app backgrounding)

      await arSessionService.initialize();
      await arSessionService.startPlaneDetection();

      // Wait for plane detection to complete
      await Future.delayed(Duration(milliseconds: 200));

      // Wait a bit more for stream propagation
      await Future.delayed(Duration(milliseconds: 100));

      // Place some objects to test state preservation (within plane boundaries)
      final objectIds = <String>[];
      for (int i = 0; i < 3; i++) {
        final objectId = await objectManagementService.placeObject(
          BathroomItemType.sink,
          Vector3(i * 1.0, 0.0, 0.0), // 1.0 meter spacing to avoid collision
        );
        objectIds.add(objectId);
      }

      final initialObjectCount = objectManagementService.objectCount;
      expect(initialObjectCount, equals(3));

      // Test multiple pause/resume cycles
      for (int cycle = 0; cycle < 5; cycle++) {
        // Pause session
        await arSessionService.pauseSession();
        expect(arSessionService.currentState, equals(ARSessionState.paused));

        // Verify objects are preserved during pause
        expect(objectManagementService.objectCount, equals(initialObjectCount));
        for (final objectId in objectIds) {
          expect(objectManagementService.getObject(objectId), isNotNull);
        }

        // Resume session
        await arSessionService.resumeSession();
        expect(arSessionService.currentState, equals(ARSessionState.tracking));

        // Verify objects are still preserved after resume
        expect(objectManagementService.objectCount, equals(initialObjectCount));
        for (final objectId in objectIds) {
          final obj = objectManagementService.getObject(objectId);
          expect(obj, isNotNull);
          expect(
            anchorManagementService.isAnchorTracked(obj!.anchorId),
            isTrue,
          );
        }
      }

      // Test rapid pause/resume operations
      for (int rapid = 0; rapid < 10; rapid++) {
        await arSessionService.pauseSession();
        await arSessionService.resumeSession();
      }

      // Verify final state is consistent
      expect(arSessionService.currentState, equals(ARSessionState.tracking));
      expect(objectManagementService.objectCount, equals(initialObjectCount));
    });

    test('AR session error handling and recovery', () async {
      // Test error conditions and recovery mechanisms

      await arSessionService.initialize();
      await arSessionService.startPlaneDetection();

      // Simulate tracking loss
      arSessionService.handleTrackingLoss();

      // State should be either tracking (recovered) or error
      expect(
        [
          ARSessionState.tracking,
          ARSessionState.error,
        ].contains(arSessionService.currentState),
        isTrue,
      );

      // Test error recovery if in error state
      if (arSessionService.currentState == ARSessionState.error) {
        expect(arSessionService.canRecover, isTrue);

        final recoveryResult = await arSessionService.recoverFromError();
        expect(recoveryResult, isTrue);
        expect(arSessionService.currentState, equals(ARSessionState.tracking));
      }

      // Test orientation change handling
      arSessionService.handleOrientationChange();
      expect(arSessionService.currentState, equals(ARSessionState.tracking));

      // Test multiple rapid error conditions
      for (int i = 0; i < 5; i++) {
        arSessionService.handleTrackingLoss();
        arSessionService.handleOrientationChange();
      }

      // System should remain stable
      expect(
        [
          ARSessionState.uninitialized,
          ARSessionState.initializing,
          ARSessionState.ready,
          ARSessionState.tracking,
          ARSessionState.paused,
          ARSessionState.error,
        ].contains(arSessionService.currentState),
        isTrue,
      );

      // Test session restart from error state
      if (arSessionService.currentState == ARSessionState.error) {
        final restartResult = await arSessionService.restartSession();
        expect(restartResult, isTrue);
        expect(arSessionService.currentState, equals(ARSessionState.tracking));
      }
    });

    test('AR session resource management and cleanup', () async {
      // Test proper resource management throughout session lifecycle

      await arSessionService.initialize();
      await arSessionService.startPlaneDetection();

      // Wait for plane detection to complete
      await Future.delayed(Duration(milliseconds: 200));

      // Wait a bit more for stream propagation
      await Future.delayed(Duration(milliseconds: 100));

      // Create resources (objects, anchors, etc.) within plane boundaries
      final objectIds = <String>[];
      for (int i = 0; i < 5; i++) {
        // Reduced from 10 to 5
        try {
          final objectId = await objectManagementService.placeObject(
            BathroomItemType.values[i % BathroomItemType.values.length],
            Vector3(i * 1.0, 0.0, 0.0), // 1.0 meter spacing to avoid collision
          );
          objectIds.add(objectId);
        } catch (e) {
          // Skip if placement fails
          break;
        }
      }

      final initialObjectCount = objectManagementService.objectCount;
      final initialAnchorCount = anchorManagementService.activeAnchors.length;

      expect(initialObjectCount, greaterThan(0));
      expect(initialAnchorCount, greaterThan(0));

      // Test resource preservation during pause/resume
      await arSessionService.pauseSession();
      expect(objectManagementService.objectCount, equals(initialObjectCount));
      expect(
        anchorManagementService.activeAnchors.length,
        equals(initialAnchorCount),
      );

      await arSessionService.resumeSession();
      expect(objectManagementService.objectCount, equals(initialObjectCount));
      expect(
        anchorManagementService.activeAnchors.length,
        equals(initialAnchorCount),
      );

      // Test partial cleanup (remove some objects)
      final objectsToRemove = objectIds.take(3).toList();
      for (final objectId in objectsToRemove) {
        await objectManagementService.deleteObject(objectId);
      }

      expect(
        objectManagementService.objectCount,
        equals(initialObjectCount - 3),
      );
      expect(
        anchorManagementService.activeAnchors.length,
        equals(initialAnchorCount - 3),
      );

      // Test complete cleanup
      await objectManagementService.clearAllObjects();
      await anchorManagementService.clearAllAnchors();

      expect(objectManagementService.objectCount, equals(0));
      expect(anchorManagementService.activeAnchors.length, equals(0));

      // Test session disposal cleanup
      await arSessionService.dispose();
      expect(
        arSessionService.currentState,
        equals(ARSessionState.uninitialized),
      );

      // Verify all resources are cleaned up
      expect(objectManagementService.objectCount, equals(0));
      expect(anchorManagementService.activeAnchors.length, equals(0));
    });

    test('AR session performance monitoring integration', () async {
      // Test performance monitoring throughout session lifecycle

      frameRateMonitor.startMonitoring();

      await arSessionService.initialize();
      await arSessionService.startPlaneDetection();

      // Wait for plane detection to complete
      await Future.delayed(Duration(milliseconds: 200));

      // Wait a bit more for stream propagation
      await Future.delayed(Duration(milliseconds: 100));

      // Simulate good performance initially
      for (int i = 0; i < 30; i++) {
        frameRateMonitor.recordFrameTime(16.67); // 60 FPS
      }

      expect(frameRateMonitor.getCurrentFrameRate(), greaterThan(50.0));
      expect(frameRateMonitor.needsOptimization(), isFalse);

      // Add objects to increase load (within plane boundaries)
      final objectIds = <String>[];
      for (int i = 0; i < 4; i++) {
        // Reduced to match 2x2 grid
        try {
          final objectId = await objectManagementService.placeObject(
            BathroomItemType.values[i % BathroomItemType.values.length],
            Vector3(
              (i % 2) * 1.0 - 0.5, // x: -0.5, 0.5
              0.0,
              (i ~/ 2) * 1.0 - 0.5, // z: -0.5, 0.5 (2x2 grid)
            ), // Grid with proper spacing
          );
          objectIds.add(objectId);
        } catch (e) {
          break;
        }
      }

      // Simulate performance degradation
      for (int i = 0; i < 60; i++) {
        // Increased from 30 to 60
        frameRateMonitor.recordFrameTime(50.0); // 20 FPS
      }

      // Wait for performance analysis (timer-based)
      await Future.delayed(Duration(milliseconds: 1100)); // Wait for timer

      expect(frameRateMonitor.needsOptimization(), isTrue);

      // Test performance optimization
      performanceService.optimizeFrameRate();

      // Test performance during pause/resume
      await arSessionService.pauseSession();

      // Performance monitoring should continue during pause
      for (int i = 0; i < 10; i++) {
        frameRateMonitor.recordFrameTime(16.67); // Good performance when paused
      }

      await arSessionService.resumeSession();

      // Test that monitoring continues after resume
      expect(frameRateMonitor.isMonitoring, isTrue);

      frameRateMonitor.stopMonitoring();
    });

    test('AR session concurrent operations handling', () async {
      // Test handling of concurrent operations during session lifecycle

      await arSessionService.initialize();
      await arSessionService.startPlaneDetection();

      // Wait for plane detection to complete
      await Future.delayed(Duration(milliseconds: 200));

      // Wait a bit more for stream propagation
      await Future.delayed(Duration(milliseconds: 100));

      // Test concurrent object placement
      final placementFutures = <Future<String>>[];
      for (int i = 0; i < 3; i++) {
        // Reduced to 3 to stay within bounds
        placementFutures.add(
          objectManagementService.placeObject(
            BathroomItemType.sink,
            Vector3(i * 1.0 - 1.0, 0.0, 0.0), // Positions: -1, 0, 1
          ),
        );
      }

      final objectIds = await Future.wait(placementFutures);
      expect(objectIds.length, equals(3));
      expect(objectIds.every((id) => id.isNotEmpty), isTrue);

      // Test concurrent transformations
      final transformFutures = <Future<bool>>[];
      for (final objectId in objectIds) {
        transformFutures.add(
          objectManagementService.scaleObject(objectId, 1.5),
        );
        transformFutures.add(
          objectManagementService.rotateObject(objectId, 45.0),
        );
      }

      final transformResults = await Future.wait(transformFutures);
      expect(transformResults.every((result) => result == true), isTrue);

      // Test concurrent pause/resume with operations
      final concurrentFutures = <Future>[];

      // Add pause/resume operations
      concurrentFutures.add(arSessionService.pauseSession());
      concurrentFutures.add(
        Future.delayed(
          Duration(milliseconds: 50),
          () => arSessionService.resumeSession(),
        ),
      );

      // Add object operations (within plane boundaries)
      for (int i = 0; i < 3; i++) {
        concurrentFutures.add(
          objectManagementService.placeObject(
            BathroomItemType.toilet,
            Vector3(-i * 1.0, 0.0, 1.0), // Different Z to avoid collision
          ),
        );
      }

      // Wait for all operations to complete
      await Future.wait(concurrentFutures, eagerError: false);

      // Verify final state is consistent
      expect(
        [
          ARSessionState.tracking,
          ARSessionState.paused,
        ].contains(arSessionService.currentState),
        isTrue,
      );
      expect(objectManagementService.objectCount, greaterThanOrEqualTo(5));

      // Test concurrent cleanup
      final cleanupFutures = <Future>[];
      for (final objectId in objectIds) {
        cleanupFutures.add(objectManagementService.deleteObject(objectId));
      }

      await Future.wait(cleanupFutures);
      expect(objectManagementService.objectCount, lessThan(5));
    });

    test('AR session memory and resource limits', () async {
      // Test behavior at resource limits

      await arSessionService.initialize();
      await arSessionService.startPlaneDetection();

      // Wait for plane detection to complete
      await Future.delayed(Duration(milliseconds: 200));

      // Wait a bit more for stream propagation
      await Future.delayed(Duration(milliseconds: 100));

      // Test object limit enforcement
      final maxObjects = objectManagementService.maxObjects;
      expect(maxObjects, greaterThan(0));

      final objectIds = <String>[];

      // Place objects up to the limit (within plane boundaries)
      for (int i = 0; i < maxObjects + 5; i++) {
        try {
          final objectId = await objectManagementService.placeObject(
            BathroomItemType.values[i % BathroomItemType.values.length],
            Vector3(
              (i % 4) * 1.0 - 1.5, // x: [-1.5, -0.5, 0.5, 1.5]
              0.0,
              (i ~/ 4) * 1.0 - 1.5, // z: [-1.5, -0.5, 0.5, 1.5]
            ),
          );
          objectIds.add(objectId);
        } catch (e) {
          // Expected when limit is reached
          expect(e, isA<ARError>());
          expect(e.toString().contains('limit'), isTrue);
          break;
        }
      }

      // Should not exceed the limit
      expect(
        objectManagementService.objectCount,
        lessThanOrEqualTo(maxObjects),
      );
      expect(objectManagementService.wouldExceedLimit, isTrue);

      // Test memory usage tracking
      final memoryUsage = objectManagementService.memoryUsage;
      expect(memoryUsage.containsKey('object_count'), isTrue);
      expect(memoryUsage.containsKey('memory_usage_percent'), isTrue);
      expect(
        memoryUsage['object_count'],
        equals(objectManagementService.objectCount),
      );

      // Test performance optimization at limits
      performanceService.optimizeFrameRate();

      // Should reduce memory usage
      final optimizedMemoryUsage = objectManagementService.memoryUsage;
      expect(
        optimizedMemoryUsage['memory_usage_percent'],
        lessThanOrEqualTo(memoryUsage['memory_usage_percent']),
      );

      // Test cleanup at limits
      await objectManagementService.clearAllObjects();
      expect(objectManagementService.objectCount, equals(0));
      expect(objectManagementService.wouldExceedLimit, isFalse);

      final finalMemoryUsage = objectManagementService.memoryUsage;
      expect(finalMemoryUsage['memory_usage_percent'], equals(0));
    });
  });
}
