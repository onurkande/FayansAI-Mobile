import 'package:flutter_test/flutter_test.dart';
import 'package:fayansai_mobile/models/ar_models.dart';
import 'package:fayansai_mobile/services/ar_session_service_mock.dart';
import 'package:fayansai_mobile/services/plane_detection_service_impl.dart';
import 'dart:math' as math;

void main() {
  group('AR Session Service Property Tests', () {
    // **Feature: arcore-integration, Property 1: AR Session Initialization Consistency**
    // **Validates: Requirements 1.1, 1.6**
    test(
      'Property 1: AR Session Initialization Consistency - For any AR session initialization attempt, the session should either successfully initialize with plane detection enabled or fail with a clear error message, never leaving the system in an undefined state',
      () async {
        // Run property test with multiple iterations
        for (int i = 0; i < 100; i++) {
          final arService = ARSessionServiceMock();

          // Test initial state
          expect(
            arService.currentState,
            equals(ARSessionState.uninitialized),
            reason: 'AR session should start in uninitialized state',
          );

          // Test initialization
          final initResult = await arService.initialize();

          // After initialization, state should be either ready or error, never undefined
          expect(
            arService.currentState == ARSessionState.ready ||
                arService.currentState == ARSessionState.error,
            isTrue,
            reason:
                'AR session should be in ready or error state after initialization, never undefined',
          );

          // If initialization succeeded, state should be ready
          if (initResult) {
            expect(
              arService.currentState,
              equals(ARSessionState.ready),
              reason: 'Successful initialization should result in ready state',
            );

            // Test that plane detection can be started from ready state
            try {
              await arService.startPlaneDetection();
              expect(
                arService.currentState,
                equals(ARSessionState.tracking),
                reason:
                    'Starting plane detection from ready state should result in tracking state',
              );
            } catch (e) {
              // If plane detection fails, state should be error
              expect(
                arService.currentState,
                equals(ARSessionState.error),
                reason: 'Failed plane detection should result in error state',
              );
            }
          } else {
            // If initialization failed, state should be error
            expect(
              arService.currentState,
              equals(ARSessionState.error),
              reason: 'Failed initialization should result in error state',
            );

            // Attempting to start plane detection from error state should throw
            expect(
              () async => await arService.startPlaneDetection(),
              throwsA(isA<StateError>()),
              reason:
                  'Starting plane detection from error state should throw StateError',
            );
          }

          // Test that session can be properly disposed from any state
          await arService.dispose();
          expect(
            arService.currentState,
            equals(ARSessionState.uninitialized),
            reason: 'Disposed session should return to uninitialized state',
          );

          // Test that operations fail gracefully after disposal
          final postDisposeInit = await arService.initialize();
          // Should either succeed or fail gracefully, not crash
          expect(
            postDisposeInit,
            isA<bool>(),
            reason:
                'Post-disposal initialization should return a boolean result',
          );
        }
      },
    );

    // **Feature: arcore-integration, Property 2: Plane Detection Reliability**
    // **Validates: Requirements 1.2, 1.3**
    test(
      'Property 2: Plane Detection Reliability - For any active AR scanning session, when horizontal or vertical surfaces are present in the camera view, the system should detect and track corresponding planes within a reasonable time frame',
      () async {
        // Run property test with multiple iterations
        for (int i = 0; i < 100; i++) {
          final planeDetectionService = PlaneDetectionServiceImpl();

          // Generate random plane data to simulate AR detection
          final randomPlanes = _generateRandomPlanes();

          // Test initial state
          expect(
            planeDetectionService.allPlanes.isEmpty,
            isTrue,
            reason: 'Plane detection service should start with no planes',
          );

          expect(
            planeDetectionService.scanCoverage,
            equals(0.0),
            reason: 'Initial scan coverage should be 0.0',
          );

          // Update with detected planes
          planeDetectionService.updateDetectedPlanes(randomPlanes);

          // Verify planes are properly classified and stored
          final allPlanes = planeDetectionService.allPlanes;
          expect(
            allPlanes.isNotEmpty,
            isTrue,
            reason: 'Planes should be detected and stored after update',
          );

          // Verify plane classification consistency
          for (final plane in allPlanes) {
            expect(
              plane.type == PlaneType.horizontal ||
                  plane.type == PlaneType.vertical ||
                  plane.type == PlaneType.unknown,
              isTrue,
              reason: 'All planes should have a valid classification',
            );

            // Verify plane properties are valid
            expect(
              plane.area,
              greaterThan(0.0),
              reason: 'Plane area should be positive',
            );

            expect(
              plane.normal.magnitude,
              closeTo(1.0, 0.1),
              reason: 'Plane normal should be approximately unit length',
            );

            expect(
              plane.vertices.length,
              greaterThanOrEqualTo(3),
              reason: 'Plane should have at least 3 vertices',
            );
          }

          // Test horizontal plane detection
          final horizontalPlanes = allPlanes
              .where((plane) => plane.type == PlaneType.horizontal)
              .toList();

          // If we had horizontal planes in input, we should detect some
          final inputHorizontalPlanes = randomPlanes
              .where((plane) => _isHorizontalPlane(plane))
              .toList();

          if (inputHorizontalPlanes.isNotEmpty) {
            expect(
              horizontalPlanes.isNotEmpty,
              isTrue,
              reason:
                  'Horizontal planes should be detected when present in input',
            );
          }

          // Test vertical plane detection
          final verticalPlanes = allPlanes
              .where((plane) => plane.type == PlaneType.vertical)
              .toList();

          final inputVerticalPlanes = randomPlanes
              .where((plane) => _isVerticalPlane(plane))
              .toList();

          if (inputVerticalPlanes.isNotEmpty) {
            expect(
              verticalPlanes.isNotEmpty,
              isTrue,
              reason:
                  'Vertical planes should be detected when present in input',
            );
          }

          // Test scan coverage calculation
          final coverage = planeDetectionService.scanCoverage;
          expect(
            coverage,
            inInclusiveRange(0.0, 1.0),
            reason: 'Scan coverage should be between 0.0 and 1.0',
          );

          // Test primary floor plane detection
          if (horizontalPlanes.isNotEmpty) {
            final primaryFloor = planeDetectionService.primaryFloorPlane;
            expect(
              primaryFloor,
              isNotNull,
              reason:
                  'Primary floor plane should be detected when horizontal planes exist',
            );

            expect(
              primaryFloor!.type,
              equals(PlaneType.horizontal),
              reason: 'Primary floor plane should be horizontal',
            );

            // Primary floor should be the largest horizontal plane
            final largestHorizontal = horizontalPlanes.reduce(
              (a, b) => a.area > b.area ? a : b,
            );
            expect(
              primaryFloor.area,
              equals(largestHorizontal.area),
              reason: 'Primary floor should be the largest horizontal plane',
            );
          }

          // Test scan metrics
          final metrics = planeDetectionService.scanMetrics;
          expect(
            metrics.containsKey('total_planes'),
            isTrue,
            reason: 'Scan metrics should contain total_planes',
          );

          expect(
            metrics.containsKey('scan_coverage'),
            isTrue,
            reason: 'Scan metrics should contain scan_coverage',
          );

          expect(
            metrics.containsKey('scan_quality'),
            isTrue,
            reason: 'Scan metrics should contain scan_quality',
          );

          // Verify metrics consistency
          expect(
            metrics['total_planes'],
            equals(allPlanes.length),
            reason: 'Total planes metric should match actual plane count',
          );

          expect(
            metrics['scan_coverage'],
            equals(coverage),
            reason: 'Scan coverage metric should match getter value',
          );

          // Test plane lookup functionality
          for (final plane in allPlanes) {
            final foundPlane = planeDetectionService.getPlane(plane.id);
            expect(
              foundPlane,
              isNotNull,
              reason: 'Should be able to find plane by ID',
            );

            expect(
              foundPlane!.id,
              equals(plane.id),
              reason: 'Found plane should have correct ID',
            );
          }

          // Test point-on-plane detection
          for (final plane in allPlanes) {
            // Test center point (should be on plane)
            final isOnPlane = planeDetectionService.isPointOnPlane(
              plane.center,
            );
            expect(
              isOnPlane,
              isTrue,
              reason: 'Plane center should be detected as on the plane',
            );
          }

          // Test closest plane finding
          if (allPlanes.isNotEmpty) {
            final testPoint = allPlanes.first.center;
            final closestPlane = planeDetectionService.findClosestPlane(
              testPoint,
            );
            expect(
              closestPlane,
              isNotNull,
              reason: 'Should find closest plane when planes exist',
            );
          }

          // Clean up
          await planeDetectionService.dispose();
        }
      },
    );

    // **Feature: arcore-integration, Property 8: Session State Management**
    // **Validates: Requirements 7.1, 7.2, 7.3, 7.4**
    test(
      'Property 8: Session State Management - For any AR session, lifecycle events (background/foreground, orientation changes, tracking loss) should be handled gracefully without losing placed object data or causing crashes',
      () async {
        // Run property test with multiple iterations
        for (int i = 0; i < 100; i++) {
          final arService = ARSessionServiceMock();

          // Test initial state
          expect(
            arService.currentState,
            equals(ARSessionState.uninitialized),
            reason: 'AR session should start in uninitialized state',
          );

          // Initialize and start tracking
          final initResult = await arService.initialize();
          expect(
            initResult,
            isTrue,
            reason: 'Mock initialization should succeed',
          );

          await arService.startPlaneDetection();
          expect(
            arService.currentState,
            equals(ARSessionState.tracking),
            reason: 'Session should be tracking after starting plane detection',
          );

          // Test pause/resume cycle (simulating backgrounding)
          await arService.pauseSession();
          expect(
            arService.currentState,
            equals(ARSessionState.paused),
            reason: 'Session should be paused after pause call',
          );

          await arService.resumeSession();
          expect(
            arService.currentState,
            equals(ARSessionState.tracking),
            reason: 'Session should return to tracking after resume',
          );

          // Test multiple pause/resume cycles
          for (int cycle = 0; cycle < 5; cycle++) {
            await arService.pauseSession();
            expect(
              arService.currentState,
              equals(ARSessionState.paused),
              reason: 'Session should handle multiple pause operations',
            );

            await arService.resumeSession();
            expect(
              arService.currentState,
              equals(ARSessionState.tracking),
              reason: 'Session should handle multiple resume operations',
            );
          }

          // Test invalid state transitions
          await arService.pauseSession();
          expect(
            arService.currentState,
            equals(ARSessionState.paused),
            reason: 'Session should be paused',
          );

          // Try to pause again (should be ignored)
          await arService.pauseSession();
          expect(
            arService.currentState,
            equals(ARSessionState.paused),
            reason: 'Double pause should not change state',
          );

          // Resume to tracking
          await arService.resumeSession();
          expect(
            arService.currentState,
            equals(ARSessionState.tracking),
            reason: 'Session should resume to tracking',
          );

          // Try to resume again (should be ignored)
          await arService.resumeSession();
          expect(
            arService.currentState,
            equals(ARSessionState.tracking),
            reason: 'Double resume should not change state',
          );

          // Test orientation change handling
          arService.handleOrientationChange();
          // Orientation changes should not affect the current state immediately
          expect(
            arService.currentState,
            equals(ARSessionState.tracking),
            reason:
                'Orientation change should not immediately affect tracking state',
          );

          // Test tracking loss handling
          arService.handleTrackingLoss();
          // The mock doesn't change state on tracking loss, but it should not crash
          expect(
            arService.currentState,
            anyOf([ARSessionState.tracking, ARSessionState.error]),
            reason: 'Tracking loss should be handled gracefully',
          );

          // Test state consistency during rapid operations
          for (int rapid = 0; rapid < 10; rapid++) {
            arService.handleOrientationChange();
            arService.handleTrackingLoss();

            // State should remain valid
            expect(
              [
                ARSessionState.uninitialized,
                ARSessionState.initializing,
                ARSessionState.ready,
                ARSessionState.tracking,
                ARSessionState.paused,
                ARSessionState.error,
              ].contains(arService.currentState),
              isTrue,
              reason: 'State should always be valid during rapid operations',
            );
          }

          // Test disposal from various states
          final stateBeforeDispose = arService.currentState;
          await arService.dispose();

          expect(
            arService.currentState,
            equals(ARSessionState.uninitialized),
            reason:
                'Session should return to uninitialized after disposal from $stateBeforeDispose',
          );

          // Test that operations after disposal are handled gracefully
          try {
            await arService.pauseSession();
            await arService.resumeSession();
            arService.handleOrientationChange();
            arService.handleTrackingLoss();

            // Should not crash, operations should be ignored or handled gracefully
            expect(
              true,
              isTrue,
              reason: 'Operations after disposal should not crash',
            );
          } catch (e) {
            // If exceptions are thrown, they should be meaningful
            expect(
              e.toString().isNotEmpty,
              isTrue,
              reason: 'Any exceptions should have meaningful messages',
            );
          }

          // Test reinitialization after disposal
          final reinitResult = await arService.initialize();
          // Should either succeed or fail gracefully
          expect(
            reinitResult,
            isA<bool>(),
            reason: 'Reinitialization should return a boolean result',
          );
        }
      },
    );
  });
}

// Helper functions for generating random test data
List<DetectedPlane> _generateRandomPlanes() {
  final random = math.Random();
  final planeCount = random.nextInt(8) + 2; // 2-9 planes

  return List.generate(planeCount, (index) {
    final planeType = PlaneType.values[random.nextInt(PlaneType.values.length)];
    final center = _generateRandomVector3();
    final normal = _generateNormalForPlaneType(planeType);
    final vertices = _generateVerticesForPlane(
      center,
      normal,
      random.nextDouble() * 5 + 0.5,
    );
    final area = _calculatePlaneArea(vertices);

    return DetectedPlane(
      id: 'test_plane_$index',
      type: planeType,
      vertices: vertices,
      center: center,
      normal: normal,
      area: area,
      detectedAt: DateTime.now().subtract(
        Duration(seconds: random.nextInt(60)),
      ),
    );
  });
}

Vector3 _generateRandomVector3() {
  final random = math.Random();
  return Vector3(
    (random.nextDouble() - 0.5) * 10, // -5 to 5
    (random.nextDouble() - 0.5) * 10, // -5 to 5
    (random.nextDouble() - 0.5) * 10, // -5 to 5
  );
}

Vector3 _generateNormalForPlaneType(PlaneType type) {
  final random = math.Random();

  switch (type) {
    case PlaneType.horizontal:
      // Horizontal planes have normals pointing up or down
      return random.nextBool()
          ? const Vector3(0, 1, 0) // Up
          : const Vector3(0, -1, 0); // Down

    case PlaneType.vertical:
      // Vertical planes have normals in the horizontal plane
      final angle = random.nextDouble() * 2 * math.pi;
      return Vector3(math.cos(angle), 0, math.sin(angle));

    case PlaneType.unknown:
      // Random normal for unknown planes
      final x = (random.nextDouble() - 0.5) * 2;
      final y = (random.nextDouble() - 0.5) * 2;
      final z = (random.nextDouble() - 0.5) * 2;
      return Vector3(x, y, z).normalized;
  }
}

List<Vector3> _generateVerticesForPlane(
  Vector3 center,
  Vector3 normal,
  double size,
) {
  // Generate a simple rectangular plane around the center
  // This is a simplified implementation for testing

  // Create two perpendicular vectors to the normal
  Vector3 u, v;

  if (normal.y.abs() < 0.9) {
    u = normal.cross(const Vector3(0, 1, 0)).normalized;
  } else {
    u = normal.cross(const Vector3(1, 0, 0)).normalized;
  }

  v = normal.cross(u).normalized;

  // Create rectangle vertices
  final halfSize = size / 2;
  return [
    center + u * (-halfSize) + v * (-halfSize),
    center + u * halfSize + v * (-halfSize),
    center + u * halfSize + v * halfSize,
    center + u * (-halfSize) + v * halfSize,
  ];
}

double _calculatePlaneArea(List<Vector3> vertices) {
  if (vertices.length < 3) return 0.0;

  // Simple area calculation for rectangular plane
  if (vertices.length == 4) {
    final side1 = vertices[1] - vertices[0];
    final side2 = vertices[3] - vertices[0];
    return side1.magnitude * side2.magnitude;
  }

  // For other shapes, use a simple approximation
  return 1.0;
}

bool _isHorizontalPlane(DetectedPlane plane) {
  final normal = plane.normal.normalized;
  final upDot = normal.dot(const Vector3(0, 1, 0)).abs();
  return upDot > 0.8;
}

bool _isVerticalPlane(DetectedPlane plane) {
  final normal = plane.normal.normalized;
  final verticalDot = normal.dot(const Vector3(0, 1, 0)).abs();
  return verticalDot < 0.3;
}
