import 'package:flutter_test/flutter_test.dart';
import 'package:fayansai_mobile/models/ar_models.dart';
import 'package:fayansai_mobile/models/layout_data.dart';
import 'package:fayansai_mobile/services/object_management_service_impl.dart';
import 'package:fayansai_mobile/services/anchor_management_service_impl.dart';
import 'package:fayansai_mobile/services/ar_session_service_mock.dart';
import 'dart:math' as math;

void main() {
  group('Object Management Service Property Tests', () {
    late ObjectManagementServiceImpl objectService;
    late AnchorManagementServiceImpl anchorService;
    late ARSessionServiceMock arSessionService;

    setUp(() async {
      anchorService = AnchorManagementServiceImpl();
      arSessionService = ARSessionServiceMock();
      objectService = ObjectManagementServiceImpl(
        arSessionService: arSessionService,
        anchorService: anchorService,
      );

      // Initialize AR session for testing
      await arSessionService.initialize();
      await arSessionService.startPlaneDetection();
      await Future.delayed(const Duration(milliseconds: 150));
    });

    tearDown(() async {
      objectService.dispose();
      anchorService.dispose();
      await arSessionService.dispose();
    });

    // **Feature: arcore-integration, Property 4: Object Placement Anchor Creation**
    // **Validates: Requirements 3.3, 3.4**
    test(
      'Property 4: Object Placement Anchor Creation - For any object placement operation on a detected plane, the system should create a stable anchor and maintain the object\'s position relative to the real world coordinate system',
      () async {
        // Run property test with multiple iterations
        for (int i = 0; i < 100; i++) {
          // Generate random test data
          final objectType = _generateRandomBathroomItemType();
          final position = _generateRandomValidPosition();

          try {
            // Test object placement
            final objectId = await objectService.placeObject(
              objectType,
              position,
            );

            // Verify object was created
            expect(
              objectId,
              isNotEmpty,
              reason: 'Object placement should return a valid object ID',
            );

            // Verify object exists in the service
            final placedObject = objectService.getObject(objectId);
            expect(
              placedObject,
              isNotNull,
              reason: 'Placed object should be retrievable by ID',
            );

            // Verify anchor was created
            expect(
              placedObject!.anchorId,
              isNotEmpty,
              reason: 'Placed object should have a valid anchor ID',
            );

            // Verify anchor exists and is tracked
            expect(
              anchorService.isAnchorTracked(placedObject.anchorId),
              isTrue,
              reason: 'Anchor should be actively tracked after creation',
            );

            // Verify anchor position matches object position
            final anchorPosition = anchorService.getAnchorPosition(
              placedObject.anchorId,
            );
            expect(
              anchorPosition,
              isNotNull,
              reason: 'Anchor should have a valid position',
            );
            expect(
              anchorPosition!.x,
              closeTo(position.x, 1e-6),
              reason: 'Anchor X position should match placement position',
            );
            expect(
              anchorPosition.y,
              closeTo(position.y, 1e-6),
              reason: 'Anchor Y position should match placement position',
            );
            expect(
              anchorPosition.z,
              closeTo(position.z, 1e-6),
              reason: 'Anchor Z position should match placement position',
            );

            // Verify object position matches placement position
            expect(
              placedObject.position.x,
              closeTo(position.x, 1e-6),
              reason: 'Object X position should match placement position',
            );
            expect(
              placedObject.position.y,
              closeTo(position.y, 1e-6),
              reason: 'Object Y position should match placement position',
            );
            expect(
              placedObject.position.z,
              closeTo(position.z, 1e-6),
              reason: 'Object Z position should match placement position',
            );

            // Verify object type is preserved
            expect(
              placedObject.type,
              equals(objectType),
              reason: 'Object type should be preserved during placement',
            );

            // Verify object has default transform values for rotation and scale
            expect(
              placedObject.rotation,
              equals(Vector3.zero),
              reason: 'Newly placed object should have zero rotation',
            );
            expect(
              placedObject.scale,
              equals(const Vector3(1.0, 1.0, 1.0)),
              reason: 'Newly placed object should have unit scale',
            );

            // Verify object appears in placed objects list
            final allObjects = objectService.placedObjects;
            expect(
              allObjects.any((obj) => obj.id == objectId),
              isTrue,
              reason: 'Placed object should appear in the objects list',
            );

            // Verify object has valid timestamps
            expect(
              placedObject.placedAt,
              isNotNull,
              reason: 'Placed object should have a placement timestamp',
            );
            expect(
              placedObject.placedAt.isBefore(
                DateTime.now().add(const Duration(seconds: 1)),
              ),
              isTrue,
              reason: 'Placement timestamp should be recent',
            );

            // Test anchor stability - simulate position update
            final newPosition = Vector3(
              position.x + 0.1,
              position.y,
              position.z + 0.1,
            );

            // Update object transform
            final newTransform = placedObject.transform.copyWith(
              position: newPosition,
            );
            await objectService.updateObjectTransform(objectId, newTransform);

            // Verify new anchor was created for new position
            final updatedObject = objectService.getObject(objectId);
            expect(
              updatedObject,
              isNotNull,
              reason: 'Object should still exist after transform update',
            );

            // Verify anchor position was updated
            final updatedAnchorPosition = anchorService.getAnchorPosition(
              updatedObject!.anchorId,
            );
            expect(
              updatedAnchorPosition,
              isNotNull,
              reason: 'Updated anchor should have a valid position',
            );
            expect(
              updatedAnchorPosition!.x,
              closeTo(newPosition.x, 1e-6),
              reason: 'Updated anchor X position should match new position',
            );
            expect(
              updatedAnchorPosition.y,
              closeTo(newPosition.y, 1e-6),
              reason: 'Updated anchor Y position should match new position',
            );
            expect(
              updatedAnchorPosition.z,
              closeTo(newPosition.z, 1e-6),
              reason: 'Updated anchor Z position should match new position',
            );

            // Clean up for next iteration
            await objectService.clearAllObjects();
            await anchorService.clearAllAnchors();
          } catch (e) {
            // If placement fails due to invalid position, that's acceptable
            // The property is about successful placements creating anchors
            if (e is ArgumentError &&
                e.message.contains('Cannot place object')) {
              // This is expected for some random positions
              continue;
            } else {
              // Unexpected error - rethrow
              rethrow;
            }
          }
        }
      },
    );

    test('Object placement validates position on detected planes', () async {
      for (int i = 0; i < 10; i++) {
        final objectType = _generateRandomBathroomItemType();

        // Test valid position (on the mock floor plane)
        final validPosition = const Vector3(
          0.0,
          0.0,
          0.0,
        ); // Center of mock floor plane

        final canPlace = objectService.canPlaceObjectAt(
          objectType,
          validPosition,
        );
        expect(
          canPlace,
          isTrue,
          reason: 'Should be able to place object on detected plane center',
        );

        // Test invalid position (not on any plane)
        final invalidPosition = Vector3(1000, 1000, 1000);
        final cannotPlace = objectService.canPlaceObjectAt(
          objectType,
          invalidPosition,
        );
        expect(
          cannotPlace,
          isFalse,
          reason: 'Should not be able to place object at invalid position',
        );

        // Clean up
        await objectService.clearAllObjects();
      }
    });

    test('Multiple object placements maintain anchor consistency', () async {
      final objectIds = <String>[];

      // Place multiple objects
      for (int i = 0; i < 5; i++) {
        final objectType = _generateRandomBathroomItemType();
        final position = Vector3(
          (i - 2) * 0.5, // Spread objects out: -1, -0.5, 0, 0.5, 1
          0.0,
          0.0,
        );

        try {
          final objectId = await objectService.placeObject(
            objectType,
            position,
          );
          objectIds.add(objectId);
        } catch (e) {
          // Skip if placement fails due to collision
          continue;
        }
      }

      // Verify all objects have unique anchors
      final anchorIds = <String>{};
      for (final objectId in objectIds) {
        final object = objectService.getObject(objectId);
        expect(object, isNotNull);
        expect(
          anchorIds.contains(object!.anchorId),
          isFalse,
          reason: 'Each object should have a unique anchor',
        );
        anchorIds.add(object.anchorId);
      }

      // Verify all anchors are tracked
      for (final anchorId in anchorIds) {
        expect(
          anchorService.isAnchorTracked(anchorId),
          isTrue,
          reason: 'All anchors should be actively tracked',
        );
      }
    });

    // **Feature: arcore-integration, Property 5: Transform Operation Consistency**
    // **Validates: Requirements 4.2, 4.3, 4.4, 4.5**
    test(
      'Property 5: Transform Operation Consistency - For any placed object, transformation operations (scale, rotation, position) should update the object\'s visual representation and internal data consistently, maintaining real-time feedback',
      () async {
        // Run property test with multiple iterations
        for (int i = 0; i < 100; i++) {
          // Generate random test data
          final objectType = _generateRandomBathroomItemType();
          final initialPosition = _generateRandomValidPosition();

          try {
            // Place an object
            final objectId = await objectService.placeObject(
              objectType,
              initialPosition,
            );
            final originalObject = objectService.getObject(objectId)!;

            // Generate random transformation parameters
            final scaleFactor = _generateRandomScale();
            final rotationDegrees = _generateRandomRotation();
            final newPosition = _generateRandomValidPosition();

            // Test scaling operation
            final scaleResult = await objectService.scaleObject(
              objectId,
              scaleFactor,
            );
            if (scaleFactor >= 0.1 && scaleFactor <= 5.0) {
              expect(
                scaleResult,
                isTrue,
                reason: 'Valid scale operation should succeed',
              );

              final scaledObject = objectService.getObject(objectId)!;
              expect(
                scaledObject.scale.x,
                closeTo(scaleFactor, 1e-6),
                reason: 'Scale X should match the applied scale factor',
              );
              expect(
                scaledObject.scale.y,
                closeTo(scaleFactor, 1e-6),
                reason: 'Scale Y should match the applied scale factor',
              );
              expect(
                scaledObject.scale.z,
                closeTo(scaleFactor, 1e-6),
                reason: 'Scale Z should match the applied scale factor',
              );
              expect(
                scaledObject.lastModified,
                isNotNull,
                reason: 'Scale operation should update lastModified timestamp',
              );
            } else {
              expect(
                scaleResult,
                isFalse,
                reason: 'Invalid scale operation should fail',
              );
            }

            // Test rotation operation
            final rotateResult = await objectService.rotateObject(
              objectId,
              rotationDegrees,
            );
            expect(
              rotateResult,
              isTrue,
              reason: 'Rotation operation should succeed',
            );

            final rotatedObject = objectService.getObject(objectId)!;
            final expectedRotation = rotationDegrees % 360.0;
            expect(
              rotatedObject.rotation.y,
              closeTo(expectedRotation, 1e-6),
              reason: 'Rotation Y should match the normalized rotation degrees',
            );
            expect(
              rotatedObject.rotation.x,
              equals(0.0),
              reason: 'Rotation X should remain 0 (Y-axis rotation only)',
            );
            expect(
              rotatedObject.rotation.z,
              equals(0.0),
              reason: 'Rotation Z should remain 0 (Y-axis rotation only)',
            );
            expect(
              rotatedObject.lastModified,
              isNotNull,
              reason: 'Rotation operation should update lastModified timestamp',
            );

            // Test movement operation
            final moveResult = await objectService.moveObject(
              objectId,
              newPosition,
            );
            // Movement might fail if the new position is invalid, which is acceptable
            if (moveResult) {
              final movedObject = objectService.getObject(objectId)!;
              expect(
                movedObject.position.x,
                closeTo(newPosition.x, 1e-6),
                reason: 'Position X should match the new position',
              );
              expect(
                movedObject.position.y,
                closeTo(newPosition.y, 1e-6),
                reason: 'Position Y should match the new position',
              );
              expect(
                movedObject.position.z,
                closeTo(newPosition.z, 1e-6),
                reason: 'Position Z should match the new position',
              );
              expect(
                movedObject.lastModified,
                isNotNull,
                reason:
                    'Movement operation should update lastModified timestamp',
              );

              // Verify anchor was updated for position change
              final anchorPosition = anchorService.getAnchorPosition(
                movedObject.anchorId,
              );
              expect(
                anchorPosition,
                isNotNull,
                reason: 'Anchor should have a valid position after movement',
              );
              expect(
                anchorPosition!.x,
                closeTo(newPosition.x, 1e-6),
                reason: 'Anchor X position should match object position',
              );
              expect(
                anchorPosition.y,
                closeTo(newPosition.y, 1e-6),
                reason: 'Anchor Y position should match object position',
              );
              expect(
                anchorPosition.z,
                closeTo(newPosition.z, 1e-6),
                reason: 'Anchor Z position should match object position',
              );
            }

            // Test consistency across all transformations
            final finalObject = objectService.getObject(objectId)!;

            // Verify object identity is preserved
            expect(
              finalObject.id,
              equals(originalObject.id),
              reason: 'Object ID should remain unchanged after transformations',
            );
            expect(
              finalObject.type,
              equals(originalObject.type),
              reason:
                  'Object type should remain unchanged after transformations',
            );

            // Verify object is still in the placed objects list
            final allObjects = objectService.placedObjects;
            expect(
              allObjects.any((obj) => obj.id == objectId),
              isTrue,
              reason: 'Transformed object should still be in the objects list',
            );

            // Verify anchor is still tracked
            expect(
              anchorService.isAnchorTracked(finalObject.anchorId),
              isTrue,
              reason:
                  'Object anchor should still be tracked after transformations',
            );

            // Clean up for next iteration
            await objectService.clearAllObjects();
            await anchorService.clearAllAnchors();
          } catch (e) {
            // If placement fails due to invalid position, that's acceptable
            if (e is ArgumentError &&
                e.message.contains('Cannot place object')) {
              continue;
            } else {
              // Unexpected error - rethrow
              rethrow;
            }
          }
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

Vector3 _generateRandomValidPosition() {
  final random = math.Random();
  return Vector3(
    random.nextDouble() * 2.0 - 1.0, // -1 to 1 meters (within mock floor plane)
    0.0, // On floor level
    random.nextDouble() * 2.0 - 1.0, // -1 to 1 meters (within mock floor plane)
  );
}

double _generateRandomScale() {
  final random = math.Random();
  // Generate mostly valid scales (80% of the time) and some invalid ones (20% of the time)
  if (random.nextDouble() < 0.8) {
    // Generate valid scale values (0.1 to 5.0)
    return 0.1 + random.nextDouble() * 4.9; // 0.1 to 5.0
  } else {
    // Generate invalid scale values for testing validation
    if (random.nextBool()) {
      return random.nextDouble() * 0.1; // 0.0 to 0.1 (too small)
    } else {
      return 5.0 + random.nextDouble() * 5.0; // 5.0 to 10.0 (too large)
    }
  }
}

double _generateRandomRotation() {
  final random = math.Random();
  return random.nextDouble() * 720.0 - 360.0; // -360 to 360 degrees
}
