import 'package:flutter_test/flutter_test.dart';
import 'package:fayansai_mobile/models/ar_models.dart';
import 'package:fayansai_mobile/models/layout_data.dart';
import 'package:fayansai_mobile/services/collision_detection_service_impl.dart';
import 'dart:math' as math;

void main() {
  group('Collision Detection Tests', () {
    late CollisionDetectionServiceImpl collisionService;
    final List<PlacedObject> testObjects = [];

    setUp(() {
      testObjects.clear();
      collisionService = CollisionDetectionServiceImpl(
        getPlacedObjects: () => testObjects,
      );
    });

    test('Bounding box collision detection works correctly', () {
      // Create two objects that should collide
      final object1 = PlacedObject(
        id: 'obj1',
        type: BathroomItemType.sink,
        transform: const Transform(
          position: Vector3(0.0, 0.0, 0.0),
          rotation: Vector3.zero,
          scale: Vector3(1.0, 1.0, 1.0),
        ),
        anchorId: 'anchor1',
        placedAt: DateTime.now(),
      );

      final object2 = PlacedObject(
        id: 'obj2',
        type: BathroomItemType.toilet,
        transform: const Transform(
          position: Vector3(0.1, 0.0, 0.1), // Very close to object1
          rotation: Vector3.zero,
          scale: Vector3(1.0, 1.0, 1.0),
        ),
        anchorId: 'anchor2',
        placedAt: DateTime.now(),
      );

      // Test collision detection
      final collision = collisionService.checkObjectCollision(object1, object2);
      expect(
        collision,
        isTrue,
        reason: 'Objects should collide when overlapping',
      );

      // Create two objects that should NOT collide
      final object3 = PlacedObject(
        id: 'obj3',
        type: BathroomItemType.cabinet,
        transform: const Transform(
          position: Vector3(5.0, 0.0, 5.0), // Far from object1
          rotation: Vector3.zero,
          scale: Vector3(1.0, 1.0, 1.0),
        ),
        anchorId: 'anchor3',
        placedAt: DateTime.now(),
      );

      final noCollision = collisionService.checkObjectCollision(
        object1,
        object3,
      );
      expect(
        noCollision,
        isFalse,
        reason: 'Objects should not collide when far apart',
      );
    });

    test('Plane boundary validation works correctly', () {
      // Create a test plane
      final plane = DetectedPlane(
        id: 'test_plane',
        type: PlaneType.horizontal,
        vertices: const [
          Vector3(-2.0, 0.0, -2.0),
          Vector3(2.0, 0.0, -2.0),
          Vector3(2.0, 0.0, 2.0),
          Vector3(-2.0, 0.0, 2.0),
        ],
        center: const Vector3(0.0, 0.0, 0.0),
        normal: Vector3.unitY,
        area: 16.0,
        detectedAt: DateTime.now(),
      );

      // Create object within plane boundaries
      final objectInside = PlacedObject(
        id: 'inside',
        type: BathroomItemType.sink,
        transform: const Transform(
          position: Vector3(0.0, 0.0, 0.0), // Center of plane
          rotation: Vector3.zero,
          scale: Vector3(1.0, 1.0, 1.0),
        ),
        anchorId: 'anchor_inside',
        placedAt: DateTime.now(),
      );

      final isInside = collisionService.isWithinPlaneBoundaries(objectInside, [
        plane,
      ]);
      expect(
        isInside,
        isTrue,
        reason: 'Object should be within plane boundaries',
      );

      // Create object outside plane boundaries
      final objectOutside = PlacedObject(
        id: 'outside',
        type: BathroomItemType.toilet,
        transform: const Transform(
          position: Vector3(5.0, 0.0, 5.0), // Outside plane
          rotation: Vector3.zero,
          scale: Vector3(1.0, 1.0, 1.0),
        ),
        anchorId: 'anchor_outside',
        placedAt: DateTime.now(),
      );

      final isOutside = collisionService.isWithinPlaneBoundaries(
        objectOutside,
        [plane],
      );
      expect(
        isOutside,
        isFalse,
        reason: 'Object should be outside plane boundaries',
      );
    });

    test('Valid placement validation works correctly', () {
      // Create a test plane
      final plane = DetectedPlane(
        id: 'test_plane',
        type: PlaneType.horizontal,
        vertices: const [
          Vector3(-2.0, 0.0, -2.0),
          Vector3(2.0, 0.0, -2.0),
          Vector3(2.0, 0.0, 2.0),
          Vector3(-2.0, 0.0, 2.0),
        ],
        center: const Vector3(0.0, 0.0, 0.0),
        normal: Vector3.unitY,
        area: 16.0,
        detectedAt: DateTime.now(),
      );

      // Test valid placement on horizontal plane
      final validPlacement = collisionService.isValidPlacement(
        BathroomItemType.sink,
        const Vector3(0.0, 0.0, 0.0),
        [plane],
      );
      expect(
        validPlacement,
        isTrue,
        reason: 'Should be valid to place on horizontal plane',
      );

      // Test invalid placement (no planes)
      final invalidPlacement = collisionService.isValidPlacement(
        BathroomItemType.sink,
        const Vector3(0.0, 0.0, 0.0),
        [],
      );
      expect(
        invalidPlacement,
        isFalse,
        reason: 'Should be invalid to place with no planes',
      );

      // Test invalid placement (outside plane)
      final outsidePlacement = collisionService.isValidPlacement(
        BathroomItemType.sink,
        const Vector3(5.0, 0.0, 5.0),
        [plane],
      );
      expect(
        outsidePlacement,
        isFalse,
        reason: 'Should be invalid to place outside plane',
      );
    });

    test('Collision detection with existing objects works correctly', () {
      // Add an existing object to the test collection
      final existingObject = PlacedObject(
        id: 'existing',
        type: BathroomItemType.toilet,
        transform: const Transform(
          position: Vector3(0.0, 0.0, 0.0),
          rotation: Vector3.zero,
          scale: Vector3(1.0, 1.0, 1.0),
        ),
        anchorId: 'anchor_existing',
        placedAt: DateTime.now(),
      );
      testObjects.add(existingObject);

      // Test collision with existing object
      final collidingTransform = const Transform(
        position: Vector3(0.1, 0.0, 0.1), // Close to existing object
        rotation: Vector3.zero,
        scale: Vector3(1.0, 1.0, 1.0),
      );

      final hasCollision = collisionService.checkCollisionAtTransform(
        BathroomItemType.sink,
        collidingTransform,
      );
      expect(
        hasCollision,
        isTrue,
        reason: 'Should detect collision with existing object',
      );

      // Test no collision with existing object
      final nonCollidingTransform = const Transform(
        position: Vector3(5.0, 0.0, 5.0), // Far from existing object
        rotation: Vector3.zero,
        scale: Vector3(1.0, 1.0, 1.0),
      );

      final noCollision = collisionService.checkCollisionAtTransform(
        BathroomItemType.sink,
        nonCollidingTransform,
      );
      expect(
        noCollision,
        isFalse,
        reason: 'Should not detect collision when far apart',
      );

      // Test exclusion of specific object
      final noCollisionExcluded = collisionService.checkCollisionAtTransform(
        BathroomItemType.toilet,
        collidingTransform,
        excludeObjectId: 'existing',
      );
      expect(
        noCollisionExcluded,
        isFalse,
        reason: 'Should not detect collision when object is excluded',
      );
    });

    test('Bounding box retrieval works correctly', () {
      // Test bounding box for known types
      final sinkBbox = collisionService.getBoundingBox(BathroomItemType.sink);
      expect(sinkBbox.containsKey('min'), isTrue);
      expect(sinkBbox.containsKey('max'), isTrue);
      expect(sinkBbox['min']!.x, lessThan(sinkBbox['max']!.x));
      expect(sinkBbox['min']!.y, lessThan(sinkBbox['max']!.y));
      expect(sinkBbox['min']!.z, lessThan(sinkBbox['max']!.z));

      final toiletBbox = collisionService.getBoundingBox(
        BathroomItemType.toilet,
      );
      expect(toiletBbox.containsKey('min'), isTrue);
      expect(toiletBbox.containsKey('max'), isTrue);

      // Verify different types have different bounding boxes
      expect(sinkBbox['min']!.x, isNot(equals(toiletBbox['min']!.x)));
    });

    test('Minimum distance calculation works correctly', () {
      // Test minimum distance between different types
      final toiletSinkDistance = collisionService.getMinimumDistance(
        BathroomItemType.toilet,
        BathroomItemType.sink,
      );
      expect(toiletSinkDistance, greaterThan(0.0));

      // Test symmetry (distance should be the same regardless of order)
      final sinkToiletDistance = collisionService.getMinimumDistance(
        BathroomItemType.sink,
        BathroomItemType.toilet,
      );
      expect(sinkToiletDistance, equals(toiletSinkDistance));

      // Test default distance for unknown combinations
      final defaultDistance = collisionService.getMinimumDistance(
        BathroomItemType.mirror,
        BathroomItemType.mirror,
      );
      expect(defaultDistance, equals(0.3)); // Default value
    });

    test('Suggested placements generation works correctly', () {
      // Create a test plane
      final plane = DetectedPlane(
        id: 'test_plane',
        type: PlaneType.horizontal,
        vertices: const [
          Vector3(-2.0, 0.0, -2.0),
          Vector3(2.0, 0.0, -2.0),
          Vector3(2.0, 0.0, 2.0),
          Vector3(-2.0, 0.0, 2.0),
        ],
        center: const Vector3(0.0, 0.0, 0.0),
        normal: Vector3.unitY,
        area: 16.0,
        detectedAt: DateTime.now(),
      );

      final suggestions = collisionService.getSuggestedPlacements(
        BathroomItemType.sink,
        [plane],
      );

      expect(
        suggestions,
        isNotEmpty,
        reason: 'Should generate placement suggestions',
      );

      // Verify all suggestions are within the plane
      for (final suggestion in suggestions) {
        expect(suggestion.x, greaterThanOrEqualTo(-2.0));
        expect(suggestion.x, lessThanOrEqualTo(2.0));
        expect(suggestion.z, greaterThanOrEqualTo(-2.0));
        expect(suggestion.z, lessThanOrEqualTo(2.0));
        expect(suggestion.y, equals(0.0)); // Should be on the plane
      }

      // Test with no planes
      final noSuggestions = collisionService.getSuggestedPlacements(
        BathroomItemType.sink,
        [],
      );
      expect(
        noSuggestions,
        isEmpty,
        reason: 'Should not generate suggestions with no planes',
      );
    });

    // **Feature: arcore-integration, Property 6: Collision Detection Accuracy**
    // **Validates: Requirements 3.6, 4.6**
    test(
      'Property 6: Collision Detection Accuracy - For any two objects in the AR scene, when their bounding volumes intersect, the system should provide visual collision feedback and prevent invalid placements',
      () {
        // Run property test with multiple iterations
        for (int i = 0; i < 100; i++) {
          // Generate random test data
          final type1 = _generateRandomBathroomItemType();
          final type2 = _generateRandomBathroomItemType();
          final position1 = _generateRandomPosition();
          final position2 = _generateRandomPosition();
          final scale1 = _generateRandomValidScale();
          final scale2 = _generateRandomValidScale();

          // Create two objects with random properties
          final object1 = PlacedObject(
            id: 'test_obj_1',
            type: type1,
            transform: Transform(
              position: position1,
              rotation: Vector3.zero,
              scale: Vector3(scale1, scale1, scale1),
            ),
            anchorId: 'anchor_1',
            placedAt: DateTime.now(),
          );

          final object2 = PlacedObject(
            id: 'test_obj_2',
            type: type2,
            transform: Transform(
              position: position2,
              rotation: Vector3.zero,
              scale: Vector3(scale2, scale2, scale2),
            ),
            anchorId: 'anchor_2',
            placedAt: DateTime.now(),
          );

          // Test collision detection consistency
          final collision1to2 = collisionService.checkObjectCollision(
            object1,
            object2,
          );
          final collision2to1 = collisionService.checkObjectCollision(
            object2,
            object1,
          );

          // Collision detection should be symmetric
          expect(
            collision1to2,
            equals(collision2to1),
            reason:
                'Collision detection should be symmetric (A collides with B iff B collides with A)',
          );

          // Test bounding box calculation consistency
          final bbox1 = collisionService.getBoundingBox(type1);
          final bbox2 = collisionService.getBoundingBox(type2);

          expect(
            bbox1.containsKey('min'),
            isTrue,
            reason: 'Bounding box should contain min key',
          );
          expect(
            bbox1.containsKey('max'),
            isTrue,
            reason: 'Bounding box should contain max key',
          );
          expect(
            bbox2.containsKey('min'),
            isTrue,
            reason: 'Bounding box should contain min key',
          );
          expect(
            bbox2.containsKey('max'),
            isTrue,
            reason: 'Bounding box should contain max key',
          );

          // Bounding box should be valid (min < max)
          expect(
            bbox1['min']!.x,
            lessThanOrEqualTo(bbox1['max']!.x),
            reason: 'Bounding box min X should be <= max X',
          );
          expect(
            bbox1['min']!.y,
            lessThanOrEqualTo(bbox1['max']!.y),
            reason: 'Bounding box min Y should be <= max Y',
          );
          expect(
            bbox1['min']!.z,
            lessThanOrEqualTo(bbox1['max']!.z),
            reason: 'Bounding box min Z should be <= max Z',
          );

          // Test minimum distance consistency
          final distance1to2 = collisionService.getMinimumDistance(
            type1,
            type2,
          );
          final distance2to1 = collisionService.getMinimumDistance(
            type2,
            type1,
          );

          expect(
            distance1to2,
            equals(distance2to1),
            reason: 'Minimum distance should be symmetric',
          );
          expect(
            distance1to2,
            greaterThanOrEqualTo(0.0),
            reason: 'Minimum distance should be non-negative',
          );

          // Test collision detection with identical objects at same position
          final identicalObject = PlacedObject(
            id: 'identical',
            type: type1,
            transform: object1.transform,
            anchorId: 'anchor_identical',
            placedAt: DateTime.now(),
          );

          final selfCollision = collisionService.checkObjectCollision(
            object1,
            identicalObject,
          );
          expect(
            selfCollision,
            isTrue,
            reason: 'Objects at identical positions should collide',
          );

          // Test collision detection with objects far apart
          final farPosition = Vector3(
            position1.x + 1000.0,
            position1.y + 1000.0,
            position1.z + 1000.0,
          );
          final farObject = PlacedObject(
            id: 'far_object',
            type: type2,
            transform: Transform(
              position: farPosition,
              rotation: Vector3.zero,
              scale: Vector3(scale2, scale2, scale2),
            ),
            anchorId: 'anchor_far',
            placedAt: DateTime.now(),
          );

          final farCollision = collisionService.checkObjectCollision(
            object1,
            farObject,
          );
          expect(
            farCollision,
            isFalse,
            reason: 'Objects far apart should not collide',
          );

          // Test plane boundary validation consistency
          final testPlane = DetectedPlane(
            id: 'test_plane_$i',
            type: PlaneType.horizontal,
            vertices: const [
              Vector3(-10.0, 0.0, -10.0),
              Vector3(10.0, 0.0, -10.0),
              Vector3(10.0, 0.0, 10.0),
              Vector3(-10.0, 0.0, 10.0),
            ],
            center: Vector3.zero,
            normal: Vector3.unitY,
            area: 400.0,
            detectedAt: DateTime.now(),
          );

          // Object within plane should be valid for placement
          final centerObject = PlacedObject(
            id: 'center_object',
            type: type1,
            transform: const Transform(
              position: Vector3.zero,
              rotation: Vector3.zero,
              scale: Vector3(1.0, 1.0, 1.0),
            ),
            anchorId: 'anchor_center',
            placedAt: DateTime.now(),
          );

          final withinBounds = collisionService.isWithinPlaneBoundaries(
            centerObject,
            [testPlane],
          );
          expect(
            withinBounds,
            isTrue,
            reason: 'Object at plane center should be within boundaries',
          );

          // Test valid placement consistency
          final validPlacement = collisionService.isValidPlacement(
            type1,
            Vector3.zero,
            [testPlane],
          );
          expect(
            validPlacement,
            isTrue,
            reason: 'Placement at plane center should be valid',
          );

          // Test invalid placement (no planes)
          final invalidPlacement = collisionService.isValidPlacement(
            type1,
            Vector3.zero,
            [],
          );
          expect(
            invalidPlacement,
            isFalse,
            reason: 'Placement with no planes should be invalid',
          );
        }
      },
    );
  });
}

// Helper functions for generating test data
BathroomItemType _generateRandomBathroomItemType() {
  final random = math.Random();
  return BathroomItemType.values[random.nextInt(
    BathroomItemType.values.length,
  )];
}

Vector3 _generateRandomPosition() {
  final random = math.Random();
  return Vector3(
    random.nextDouble() * 10.0 - 5.0, // -5 to 5 meters
    0.0, // On floor level
    random.nextDouble() * 10.0 - 5.0, // -5 to 5 meters
  );
}

double _generateRandomValidScale() {
  final random = math.Random();
  return random.nextDouble() * 4.0 + 0.5; // 0.5 to 4.5 (valid range)
}
