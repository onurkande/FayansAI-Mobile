import 'package:flutter_test/flutter_test.dart';
import 'package:fayansai_mobile/models/ar_models.dart';
import 'package:fayansai_mobile/models/layout_data.dart';
import 'package:fayansai_mobile/services/ar_services.dart';
import 'package:fayansai_mobile/services/ar_session_service_mock.dart';

/// Tests for object placement and transformation workflows
/// Validates complete object lifecycle from placement to deletion
void main() {
  group('Object Placement and Transformation Workflow Tests', () {
    late ARSessionServiceMock arSessionService;
    late PlaneDetectionServiceImpl planeDetectionService;
    late AnchorManagementServiceImpl anchorManagementService;
    late ObjectManagementServiceImpl objectManagementService;

    setUp(() async {
      arSessionService = ARSessionServiceMock();
      planeDetectionService = PlaneDetectionServiceImpl();
      anchorManagementService = AnchorManagementServiceImpl();
      objectManagementService = ObjectManagementServiceImpl(
        arSessionService: arSessionService,
        anchorService: anchorManagementService,
      );

      // Initialize AR session
      await arSessionService.initialize();
      await arSessionService.startPlaneDetection();

      // Set up mock planes for testing
      final mockPlanes = _generateMockPlanes();
      planeDetectionService.updateDetectedPlanes(mockPlanes);

      // Wait for plane detection to stabilize
      await Future.delayed(Duration(milliseconds: 200));
    });

    tearDown(() async {
      objectManagementService.dispose();
      anchorManagementService.dispose();
      await arSessionService.dispose();
    });

    test('Complete object placement workflow', () async {
      // Test the complete object placement workflow from selection to confirmation

      // Phase 1: Pre-placement validation
      const objectType = BathroomItemType.sink;
      const placementPosition = Vector3(0.0, 0.0, 0.0);

      // Verify placement position is valid
      final canPlace = objectManagementService.canPlaceObjectAt(
        objectType,
        placementPosition,
      );
      expect(
        canPlace,
        isTrue,
        reason: 'Should be able to place object on detected plane',
      );

      // Check for potential collisions
      final collidingObjects = objectManagementService.getCollidingObjects(
        objectType,
        placementPosition,
      );
      expect(
        collidingObjects.isEmpty,
        isTrue,
        reason: 'No collisions expected at empty position',
      );

      // Phase 2: Object placement
      final objectId = await objectManagementService.placeObject(
        objectType,
        placementPosition,
      );

      // Verify object was created successfully
      expect(
        objectId.isNotEmpty,
        isTrue,
        reason: 'Object ID should not be empty',
      );

      final placedObject = objectManagementService.getObject(objectId);
      expect(
        placedObject,
        isNotNull,
        reason: 'Placed object should be retrievable',
      );
      expect(
        placedObject!.type,
        equals(objectType),
        reason: 'Object type should match',
      );
      expect(
        placedObject.position,
        equals(placementPosition),
        reason: 'Object position should match',
      );

      // Phase 3: Anchor verification
      expect(
        placedObject.anchorId.isNotEmpty,
        isTrue,
        reason: 'Object should have an anchor',
      );
      expect(
        anchorManagementService.isAnchorTracked(placedObject.anchorId),
        isTrue,
        reason: 'Anchor should be actively tracked',
      );

      final anchorPosition = anchorManagementService.getAnchorPosition(
        placedObject.anchorId,
      );
      expect(
        anchorPosition,
        isNotNull,
        reason: 'Anchor should have a position',
      );
      expect(
        anchorPosition,
        equals(placementPosition),
        reason: 'Anchor position should match object position',
      );

      // Phase 4: Object state verification
      expect(
        placedObject.rotation,
        equals(Vector3.zero),
        reason: 'New object should have zero rotation',
      );
      expect(
        placedObject.scale,
        equals(Vector3(1.0, 1.0, 1.0)),
        reason: 'New object should have unit scale',
      );
      expect(
        placedObject.placedAt,
        isNotNull,
        reason: 'Object should have placement timestamp',
      );
      expect(
        placedObject.lastModified,
        isNull,
        reason: 'New object should not have modification timestamp',
      );

      // Phase 5: Object list verification
      final allObjects = objectManagementService.placedObjects;
      expect(
        allObjects.length,
        equals(1),
        reason: 'Should have exactly one object',
      );
      expect(
        allObjects.first.id,
        equals(objectId),
        reason: 'Object should be in the list',
      );

      // Phase 6: Object count and limits
      expect(
        objectManagementService.objectCount,
        equals(1),
        reason: 'Object count should be 1',
      );
      expect(
        objectManagementService.wouldExceedLimit,
        isFalse,
        reason: 'Should not exceed limit with one object',
      );

      // Phase 7: Object type filtering
      final sinkObjects = objectManagementService.getObjectsByType(
        BathroomItemType.sink,
      );
      expect(
        sinkObjects.length,
        equals(1),
        reason: 'Should find one sink object',
      );
      expect(
        sinkObjects.first.id,
        equals(objectId),
        reason: 'Found object should match placed object',
      );

      final toiletObjects = objectManagementService.getObjectsByType(
        BathroomItemType.toilet,
      );
      expect(
        toiletObjects.isEmpty,
        isTrue,
        reason: 'Should find no toilet objects',
      );
    });

    test('Object transformation workflow', () async {
      // Test complete object transformation workflow

      // Place an object first
      const objectType = BathroomItemType.cabinet;
      const initialPosition = Vector3(1.0, 0.0, 1.0);

      final objectId = await objectManagementService.placeObject(
        objectType,
        initialPosition,
      );

      final originalObject = objectManagementService.getObject(objectId)!;

      // Phase 1: Object selection
      await objectManagementService.selectObject(objectId);
      expect(objectManagementService.selectedObjectId, equals(objectId));

      // Phase 2: Scaling transformation
      const scaleFactor = 1.5;
      final scaleResult = await objectManagementService.scaleObject(
        objectId,
        scaleFactor,
      );
      expect(scaleResult, isTrue, reason: 'Valid scaling should succeed');

      final scaledObject = objectManagementService.getObject(objectId)!;
      expect(
        scaledObject.scale.x,
        closeTo(scaleFactor, 1e-6),
        reason: 'Scale X should match',
      );
      expect(
        scaledObject.scale.y,
        closeTo(scaleFactor, 1e-6),
        reason: 'Scale Y should match',
      );
      expect(
        scaledObject.scale.z,
        closeTo(scaleFactor, 1e-6),
        reason: 'Scale Z should match',
      );
      expect(
        scaledObject.lastModified,
        isNotNull,
        reason: 'Scaling should update lastModified',
      );
      expect(
        scaledObject.lastModified!.isAfter(originalObject.placedAt),
        isTrue,
      );

      // Phase 3: Rotation transformation
      const rotationDegrees = 90.0;
      final rotateResult = await objectManagementService.rotateObject(
        objectId,
        rotationDegrees,
      );
      expect(rotateResult, isTrue, reason: 'Valid rotation should succeed');

      final rotatedObject = objectManagementService.getObject(objectId)!;
      expect(
        rotatedObject.rotation.y,
        closeTo(rotationDegrees, 1e-6),
        reason: 'Y rotation should match',
      );
      expect(
        rotatedObject.rotation.x,
        equals(0.0),
        reason: 'X rotation should remain 0',
      );
      expect(
        rotatedObject.rotation.z,
        equals(0.0),
        reason: 'Z rotation should remain 0',
      );
      expect(
        rotatedObject.lastModified!.isAfter(scaledObject.lastModified!),
        isTrue,
      );

      // Phase 4: Position transformation
      const newPosition = Vector3(1.0, 0.0, 1.0);
      final moveResult = await objectManagementService.moveObject(
        objectId,
        newPosition,
      );
      expect(moveResult, isTrue, reason: 'Valid movement should succeed');

      final movedObject = objectManagementService.getObject(objectId)!;
      expect(
        movedObject.position.x,
        closeTo(newPosition.x, 1e-6),
        reason: 'X position should match new position',
      );
      expect(
        movedObject.position.y,
        closeTo(newPosition.y, 1e-6),
        reason: 'Y position should match new position',
      );
      expect(
        movedObject.position.z,
        closeTo(newPosition.z, 1e-6),
        reason: 'Z position should match new position',
      );
      expect(
        movedObject.lastModified!.isAfter(rotatedObject.lastModified!),
        isTrue,
      );

      // Verify anchor was updated for position change
      final updatedAnchorPosition = anchorManagementService.getAnchorPosition(
        movedObject.anchorId,
      );
      expect(
        updatedAnchorPosition,
        equals(newPosition),
        reason: 'Anchor position should be updated',
      );

      // Phase 5: Transform validation
      final isValidTransform = objectManagementService.isValidTransform(
        objectId,
        movedObject.transform,
      );
      expect(
        isValidTransform,
        isTrue,
        reason: 'Current transform should be valid',
      );

      // Phase 6: Object identity preservation
      expect(
        movedObject.id,
        equals(originalObject.id),
        reason: 'Object ID should be preserved',
      );
      expect(
        movedObject.type,
        equals(originalObject.type),
        reason: 'Object type should be preserved',
      );
      expect(
        movedObject.anchorId,
        equals(originalObject.anchorId),
        reason: 'Anchor ID should be preserved',
      );
      expect(
        movedObject.placedAt,
        equals(originalObject.placedAt),
        reason: 'Placement time should be preserved',
      );

      // Phase 7: Deselection
      await objectManagementService.deselectObject();
      expect(
        objectManagementService.selectedObjectId,
        isNull,
        reason: 'No object should be selected',
      );
    });

    test('Multiple object placement and management', () async {
      // Test placing and managing multiple objects

      final objectTypes = [
        BathroomItemType.sink,
        BathroomItemType.toilet,
        BathroomItemType.showerCabin,
        BathroomItemType.cabinet,
        BathroomItemType.mirror,
      ];

      final objectIds = <String>[];
      final positions = <Vector3>[];

      // Phase 1: Place multiple objects
      for (int i = 0; i < objectTypes.length; i++) {
        final position = Vector3(
          (i - 2) * 0.8, // Spread objects: -1.6, -0.8, 0, 0.8, 1.6
          0.0,
          0.0,
        );
        positions.add(position);

        final objectId = await objectManagementService.placeObject(
          objectTypes[i],
          position,
        );
        objectIds.add(objectId);
      }

      // Verify all objects were placed
      expect(objectManagementService.objectCount, equals(objectTypes.length));
      expect(
        objectManagementService.placedObjects.length,
        equals(objectTypes.length),
      );

      // Phase 2: Verify object uniqueness
      final allObjects = objectManagementService.placedObjects;
      final objectIdSet = allObjects.map((obj) => obj.id).toSet();
      expect(
        objectIdSet.length,
        equals(objectTypes.length),
        reason: 'All object IDs should be unique',
      );

      final anchorIdSet = allObjects.map((obj) => obj.anchorId).toSet();
      expect(
        anchorIdSet.length,
        equals(objectTypes.length),
        reason: 'All anchor IDs should be unique',
      );

      // Phase 3: Test object retrieval by type
      for (int i = 0; i < objectTypes.length; i++) {
        final objectsOfType = objectManagementService.getObjectsByType(
          objectTypes[i],
        );
        expect(
          objectsOfType.length,
          equals(1),
          reason: 'Should find exactly one object of each type',
        );
        expect(objectsOfType.first.type, equals(objectTypes[i]));
      }

      // Phase 4: Test object selection cycling
      for (final objectId in objectIds) {
        await objectManagementService.selectObject(objectId);
        expect(objectManagementService.selectedObjectId, equals(objectId));
      }

      // Phase 5: Test batch transformations
      for (final objectId in objectIds) {
        await objectManagementService.scaleObject(objectId, 1.2);
        await objectManagementService.rotateObject(objectId, 30.0);
      }

      // Verify all transformations were applied
      for (final objectId in objectIds) {
        final obj = objectManagementService.getObject(objectId)!;
        expect(obj.scale.x, closeTo(1.2, 1e-6));
        expect(obj.rotation.y, closeTo(30.0, 1e-6));
        expect(obj.lastModified, isNotNull);
      }

      // Phase 6: Test partial deletion
      final objectsToDelete = objectIds.take(2).toList();
      for (final objectId in objectsToDelete) {
        await objectManagementService.deleteObject(objectId);
      }

      expect(
        objectManagementService.objectCount,
        equals(objectTypes.length - 2),
      );

      // Verify deleted objects are gone
      for (final objectId in objectsToDelete) {
        expect(objectManagementService.getObject(objectId), isNull);
      }

      // Verify remaining objects are intact
      final remainingIds = objectIds.skip(2).toList();
      for (final objectId in remainingIds) {
        expect(objectManagementService.getObject(objectId), isNotNull);
      }

      // Phase 7: Test complete cleanup
      await objectManagementService.clearAllObjects();
      expect(objectManagementService.objectCount, equals(0));
      expect(objectManagementService.placedObjects.isEmpty, isTrue);
      expect(anchorManagementService.activeAnchors.isEmpty, isTrue);
    });

    test('Collision detection and boundary validation', () async {
      // Test collision detection and boundary validation during placement

      // Phase 1: Place initial object
      const objectType1 = BathroomItemType.sink;
      const position1 = Vector3(0.0, 0.0, 0.0);

      final objectId1 = await objectManagementService.placeObject(
        objectType1,
        position1,
      );

      // Phase 2: Test collision detection
      const objectType2 = BathroomItemType.toilet;
      const position2 = Vector3(0.1, 0.0, 0.1); // Very close to first object

      final canPlaceNearby = objectManagementService.canPlaceObjectAt(
        objectType2,
        position2,
      );

      // Should detect potential collision
      expect(
        canPlaceNearby,
        isFalse,
        reason: 'Should detect collision with nearby object',
      );

      final collidingObjects = objectManagementService.getCollidingObjects(
        objectType2,
        position2,
      );
      expect(
        collidingObjects.isNotEmpty,
        isTrue,
        reason: 'Should find colliding objects',
      );
      expect(
        collidingObjects.first.id,
        equals(objectId1),
        reason: 'Should identify the colliding object',
      );

      // Phase 3: Test valid placement away from collision
      const position3 = Vector3(2.0, 0.0, 2.0); // Far from first object

      final canPlaceFar = objectManagementService.canPlaceObjectAt(
        objectType2,
        position3,
      );
      expect(
        canPlaceFar,
        isTrue,
        reason: 'Should allow placement away from collisions',
      );

      final objectId2 = await objectManagementService.placeObject(
        objectType2,
        position3,
      );

      // Phase 4: Test boundary validation
      const invalidPosition = Vector3(
        1000.0,
        1000.0,
        1000.0,
      ); // Outside plane boundaries

      final canPlaceOutside = objectManagementService.canPlaceObjectAt(
        BathroomItemType.cabinet,
        invalidPosition,
      );
      expect(
        canPlaceOutside,
        isFalse,
        reason: 'Should reject placement outside boundaries',
      );

      // Phase 5: Test collision during transformation
      const newPosition = Vector3(0.05, 0.0, 0.05); // Near first object

      final canMove = await objectManagementService.moveObject(
        objectId2,
        newPosition,
      );
      expect(
        canMove,
        isFalse,
        reason: 'Should prevent movement that causes collision',
      );

      // Verify object position unchanged
      final unmoved = objectManagementService.getObject(objectId2)!;
      expect(
        unmoved.position,
        equals(position3),
        reason: 'Object position should be unchanged',
      );

      // Phase 6: Test valid transformation
      const validNewPosition = Vector3(1.5, 0.0, 1.5);

      final canMoveValid = await objectManagementService.moveObject(
        objectId2,
        validNewPosition,
      );
      expect(canMoveValid, isTrue, reason: 'Should allow valid movement');

      final moved = objectManagementService.getObject(objectId2)!;
      expect(
        moved.position.x,
        closeTo(validNewPosition.x, 1e-6),
        reason: 'X position should match new position',
      );
      expect(
        moved.position.y,
        closeTo(validNewPosition.y, 1e-6),
        reason: 'Y position should match new position',
      );
      expect(
        moved.position.z,
        closeTo(validNewPosition.z, 1e-6),
        reason: 'Z position should match new position',
      );

      // Phase 7: Test scale collision
      await objectManagementService.selectObject(objectId1);

      // Try to scale so large it would collide
      final canScaleLarge = await objectManagementService.scaleObject(
        objectId1,
        10.0,
      );
      expect(
        canScaleLarge,
        isFalse,
        reason: 'Should prevent scaling that causes collision',
      );

      // Verify scale unchanged
      final unscaled = objectManagementService.getObject(objectId1)!;
      expect(
        unscaled.scale.x,
        equals(1.0),
        reason: 'Scale should be unchanged',
      );
    });

    test('Object transformation limits and validation', () async {
      // Test transformation limits and validation

      const objectType = BathroomItemType.mirror;
      const position = Vector3(0.0, 0.0, 0.0);

      final objectId = await objectManagementService.placeObject(
        objectType,
        position,
      );

      // Phase 1: Test scale limits
      const minScale = 0.1;
      const maxScale = 5.0;

      // Test minimum scale
      final canScaleMin = await objectManagementService.scaleObject(
        objectId,
        minScale,
      );
      expect(canScaleMin, isTrue, reason: 'Should allow minimum scale');

      final minScaled = objectManagementService.getObject(objectId)!;
      expect(minScaled.scale.x, closeTo(minScale, 1e-6));

      // Test maximum scale
      final canScaleMax = await objectManagementService.scaleObject(
        objectId,
        maxScale,
      );
      expect(canScaleMax, isTrue, reason: 'Should allow maximum scale');

      final maxScaled = objectManagementService.getObject(objectId)!;
      expect(maxScaled.scale.x, closeTo(maxScale, 1e-6));

      // Test below minimum scale
      final canScaleTooSmall = await objectManagementService.scaleObject(
        objectId,
        0.05,
      );
      expect(
        canScaleTooSmall,
        isFalse,
        reason: 'Should reject scale below minimum',
      );

      // Test above maximum scale
      final canScaleTooBig = await objectManagementService.scaleObject(
        objectId,
        10.0,
      );
      expect(
        canScaleTooBig,
        isFalse,
        reason: 'Should reject scale above maximum',
      );

      // Verify scale unchanged after invalid attempts
      final unchanged = objectManagementService.getObject(objectId)!;
      expect(
        unchanged.scale.x,
        closeTo(maxScale, 1e-6),
        reason: 'Scale should remain at last valid value',
      );

      // Phase 2: Test rotation normalization
      final rotationTests = [
        0.0,
        90.0,
        180.0,
        270.0,
        360.0,
        450.0,
        -90.0,
        -180.0,
      ];
      final expectedRotations = [
        0.0,
        90.0,
        180.0,
        270.0,
        0.0,
        90.0,
        270.0,
        180.0,
      ];

      for (int i = 0; i < rotationTests.length; i++) {
        final canRotate = await objectManagementService.rotateObject(
          objectId,
          rotationTests[i],
        );
        expect(
          canRotate,
          isTrue,
          reason: 'Should allow rotation ${rotationTests[i]}',
        );

        final rotated = objectManagementService.getObject(objectId)!;
        expect(
          rotated.rotation.y,
          closeTo(expectedRotations[i], 1e-6),
          reason: 'Rotation should be normalized to ${expectedRotations[i]}',
        );
      }

      // Phase 3: Test transform validation
      final validTransform = Transform(
        position: Vector3(1.0, 0.0, 1.0),
        rotation: Vector3(0.0, 45.0, 0.0),
        scale: Vector3(1.5, 1.5, 1.5),
      );

      final isValid = objectManagementService.isValidTransform(
        objectId,
        validTransform,
      );
      expect(isValid, isTrue, reason: 'Valid transform should pass validation');

      final invalidTransform = Transform(
        position: Vector3(1000.0, 1000.0, 1000.0), // Outside boundaries
        rotation: Vector3(0.0, 0.0, 0.0),
        scale: Vector3(1.0, 1.0, 1.0),
      );

      final isInvalid = objectManagementService.isValidTransform(
        objectId,
        invalidTransform,
      );
      expect(
        isInvalid,
        isFalse,
        reason: 'Invalid transform should fail validation',
      );
    });

    test('Object placement suggestions and optimization', () async {
      // Test object placement suggestions and optimization features

      // Phase 1: Test placement suggestions for empty space
      final suggestions = objectManagementService.getSuggestedPlacements(
        BathroomItemType.sink,
      );
      expect(
        suggestions.isNotEmpty,
        isTrue,
        reason: 'Should provide placement suggestions',
      );

      // All suggestions should be valid placement positions
      for (final suggestion in suggestions) {
        final canPlace = objectManagementService.canPlaceObjectAt(
          BathroomItemType.sink,
          suggestion,
        );
        expect(
          canPlace,
          isTrue,
          reason: 'All suggestions should be valid placement positions',
        );
      }

      // Phase 2: Place objects to fill some space
      final placedIds = <String>[];
      for (int i = 0; i < 3; i++) {
        final objectId = await objectManagementService.placeObject(
          BathroomItemType.cabinet,
          Vector3(i * 1.0, 0.0, 0.0),
        );
        placedIds.add(objectId);
      }

      // Phase 3: Test suggestions with existing objects
      final newSuggestions = objectManagementService.getSuggestedPlacements(
        BathroomItemType.toilet,
      );
      expect(
        newSuggestions.isNotEmpty,
        isTrue,
        reason: 'Should still provide suggestions with existing objects',
      );

      // Suggestions should avoid collisions
      for (final suggestion in newSuggestions) {
        final collidingObjects = objectManagementService.getCollidingObjects(
          BathroomItemType.toilet,
          suggestion,
        );
        expect(
          collidingObjects.isEmpty,
          isTrue,
          reason: 'Suggestions should avoid collisions',
        );
      }

      // Phase 4: Test object validation and fixing
      final validationErrors = await objectManagementService
          .validateAndFixObjects();
      expect(
        validationErrors,
        isA<List<ARError>>(),
        reason: 'Should return validation results',
      );

      // All placed objects should be valid initially
      expect(
        validationErrors.isEmpty,
        isTrue,
        reason: 'All objects should be valid initially',
      );

      // Phase 5: Test memory usage tracking
      final memoryUsage = objectManagementService.memoryUsage;
      expect(memoryUsage.containsKey('object_count'), isTrue);
      expect(memoryUsage.containsKey('memory_usage_percent'), isTrue);
      expect(memoryUsage['object_count'], equals(placedIds.length));
      expect(memoryUsage['memory_usage_percent'], greaterThan(0));

      // Phase 6: Test object limit checking
      expect(
        objectManagementService.wouldExceedLimit,
        isFalse,
        reason: 'Should not exceed limit with few objects',
      );

      final maxObjects = objectManagementService.maxObjects;
      expect(
        maxObjects,
        greaterThan(placedIds.length),
        reason: 'Max objects should be greater than current count',
      );
    });
  });
}

// Helper function to generate mock planes for testing
List<DetectedPlane> _generateMockPlanes() {
  return [
    // Large floor plane
    DetectedPlane(
      id: 'floor_plane',
      type: PlaneType.horizontal,
      vertices: [
        Vector3(-5, 0, -5),
        Vector3(5, 0, -5),
        Vector3(5, 0, 5),
        Vector3(-5, 0, 5),
      ],
      center: Vector3.zero,
      normal: Vector3(0, 1, 0),
      area: 100.0,
      detectedAt: DateTime.now(),
    ),
    // Wall plane
    DetectedPlane(
      id: 'wall_plane',
      type: PlaneType.vertical,
      vertices: [
        Vector3(-5, 0, 5),
        Vector3(5, 0, 5),
        Vector3(5, 3, 5),
        Vector3(-5, 3, 5),
      ],
      center: Vector3(0, 1.5, 5),
      normal: Vector3(0, 0, -1),
      area: 30.0,
      detectedAt: DateTime.now(),
    ),
  ];
}
