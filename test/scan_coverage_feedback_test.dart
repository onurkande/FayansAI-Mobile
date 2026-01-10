import 'package:flutter_test/flutter_test.dart';
import 'package:fayansai_mobile/models/ar_models.dart';
import 'package:fayansai_mobile/services/ar_services.dart';

/// Property-Based Test for Scan Coverage Feedback Consistency
/// **Feature: arcore-integration, Property 3: Scan Coverage Feedback Consistency**
/// **Validates: Requirements 1.4, 2.2**
void main() {
  group('Scan Coverage Feedback Consistency Property Tests', () {
    late PlaneDetectionService planeDetectionService;

    setUp(() {
      planeDetectionService = PlaneDetectionServiceImpl();
    });

    tearDown(() async {
      if (planeDetectionService is PlaneDetectionServiceImpl) {
        await (planeDetectionService as PlaneDetectionServiceImpl).dispose();
      }
    });

    test('Property 3: Scan coverage feedback increases monotonically', () {
      // **Feature: arcore-integration, Property 3: Scan Coverage Feedback Consistency**
      // **Validates: Requirements 1.4, 2.2**

      // Property: For any scanning session, the visual feedback about scan coverage
      // should accurately reflect the amount of plane data captured, increasing
      // monotonically as more area is scanned.

      // Test with multiple iterations to verify property holds
      for (int iteration = 0; iteration < 10; iteration++) {
        // Generate random plane data with increasing areas
        final planes = _generateIncreasingPlanes(iteration);

        double previousCoverage = 0.0;

        // Test that coverage increases monotonically as we add more planes
        for (int i = 0; i < planes.length; i++) {
          final currentPlanes = planes.sublist(0, i + 1);

          // Update the plane detection service with current planes
          if (planeDetectionService is PlaneDetectionServiceImpl) {
            (planeDetectionService as PlaneDetectionServiceImpl)
                .updateDetectedPlanes(currentPlanes);
          }

          final currentCoverage = planeDetectionService.scanCoverage;

          // Property assertion: Coverage should never decrease
          expect(
            currentCoverage,
            greaterThanOrEqualTo(previousCoverage),
            reason:
                'Scan coverage should increase monotonically. '
                'Previous: $previousCoverage, Current: $currentCoverage, '
                'Iteration: $iteration, Plane count: ${i + 1}',
          );

          // Coverage should be within valid range
          expect(
            currentCoverage,
            inInclusiveRange(0.0, 1.0),
            reason: 'Scan coverage should be between 0.0 and 1.0',
          );

          previousCoverage = currentCoverage;
        }
      }
    });

    test('Property 3: Scan coverage accurately reflects horizontal area scanned', () {
      // **Feature: arcore-integration, Property 3: Scan Coverage Feedback Consistency**
      // **Validates: Requirements 1.4, 2.2**

      // Property: The scan coverage percentage should accurately reflect the
      // proportion of horizontal area scanned relative to the target area.

      for (int iteration = 0; iteration < 10; iteration++) {
        // Generate planes with known horizontal area (only horizontal planes count for coverage)
        final targetArea =
            10.0; // Target scan area from PlaneDetectionServiceImpl
        final testHorizontalArea =
            iteration * 1.0; // 0 to 9 square meters of horizontal area

        final planes = _generatePlanesWithHorizontalArea(testHorizontalArea);

        // Update plane detection service
        if (planeDetectionService is PlaneDetectionServiceImpl) {
          (planeDetectionService as PlaneDetectionServiceImpl)
              .updateDetectedPlanes(planes);
        }

        final coverage = planeDetectionService.scanCoverage;
        final expectedCoverage = (testHorizontalArea / targetArea).clamp(
          0.0,
          1.0,
        );

        // Property assertion: Coverage should match expected value within tolerance
        expect(
          coverage,
          closeTo(expectedCoverage, 0.05),
          reason:
              'Scan coverage should accurately reflect horizontal area scanned. '
              'Expected: $expectedCoverage, Actual: $coverage, '
              'Horizontal area: $testHorizontalArea, Target area: $targetArea',
        );
      }
    });
  });
}

/// Generate planes with increasing areas for monotonic testing
List<DetectedPlane> _generateIncreasingPlanes(int seed) {
  final planeCount = 3 + (seed % 5); // 3 to 7 planes
  final planes = <DetectedPlane>[];

  for (int i = 0; i < planeCount; i++) {
    final area = 0.5 + (i * 0.3); // Increasing areas: 0.5, 0.8, 1.1, etc.

    planes.add(
      _createTestPlane(
        id: 'plane_${seed}_$i',
        area: area,
        type: i % 2 == 0 ? PlaneType.horizontal : PlaneType.vertical,
        seed: seed + i,
      ),
    );
  }

  return planes;
}

/// Generate planes with a specific total area
List<DetectedPlane> _generatePlanesWithTotalArea(double targetArea) {
  if (targetArea <= 0) return [];

  final planes = <DetectedPlane>[];
  final planeCount = 2 + (targetArea ~/ 2).clamp(1, 5); // 2 to 5 planes
  final areaPerPlane = targetArea / planeCount;

  for (int i = 0; i < planeCount; i++) {
    planes.add(
      _createTestPlane(
        id: 'area_plane_$i',
        area: areaPerPlane,
        type: i % 2 == 0 ? PlaneType.horizontal : PlaneType.vertical,
        seed: i,
      ),
    );
  }

  return planes;
}

/// Generate planes with a specific horizontal area (for coverage testing)
List<DetectedPlane> _generatePlanesWithHorizontalArea(
  double targetHorizontalArea,
) {
  if (targetHorizontalArea <= 0) return [];

  final planes = <DetectedPlane>[];

  // Create horizontal planes with the target area
  final horizontalPlaneCount = (targetHorizontalArea / 2.0).ceil().clamp(1, 5);
  final areaPerHorizontalPlane = targetHorizontalArea / horizontalPlaneCount;

  for (int i = 0; i < horizontalPlaneCount; i++) {
    planes.add(
      _createTestPlane(
        id: 'horizontal_plane_$i',
        area: areaPerHorizontalPlane,
        type: PlaneType.horizontal,
        seed: i,
      ),
    );
  }

  // Add some vertical planes (these don't count for coverage)
  for (int i = 0; i < 2; i++) {
    planes.add(
      _createTestPlane(
        id: 'vertical_plane_$i',
        area: 1.0,
        type: PlaneType.vertical,
        seed: i + 10,
      ),
    );
  }

  return planes;
}

/// Create a test plane with specified properties
DetectedPlane _createTestPlane({
  required String id,
  required double area,
  required PlaneType type,
  required int seed,
}) {
  // Generate vertices for a rectangular plane
  final width = (area * 0.5).clamp(0.5, 4.0);
  final height = area / width;

  final center = Vector3(
    (seed % 4) - 2.0, // -2 to 1
    type == PlaneType.horizontal ? 0.0 : 1.5,
    (seed % 4) - 2.0, // -2 to 1
  );

  final vertices = [
    Vector3(center.x - width / 2, center.y, center.z - height / 2),
    Vector3(center.x + width / 2, center.y, center.z - height / 2),
    Vector3(center.x + width / 2, center.y, center.z + height / 2),
    Vector3(center.x - width / 2, center.y, center.z + height / 2),
  ];

  final normal = type == PlaneType.horizontal
      ? const Vector3(0, 1, 0)
      : const Vector3(1, 0, 0);

  return DetectedPlane(
    id: id,
    type: type,
    vertices: vertices,
    center: center,
    normal: normal,
    area: area,
    detectedAt: DateTime.now(),
  );
}
