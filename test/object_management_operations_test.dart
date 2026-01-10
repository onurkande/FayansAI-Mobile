import 'package:flutter_test/flutter_test.dart';
import 'package:fayansai_mobile/models/ar_models.dart';
import 'package:fayansai_mobile/models/layout_data.dart';
import 'package:fayansai_mobile/services/object_management_service_impl.dart';
import 'package:fayansai_mobile/services/anchor_management_service_impl.dart';
import 'package:fayansai_mobile/services/ar_session_service_mock.dart';
import 'dart:math' as math;

void main() {
  group('Object Management Operations Tests', () {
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

    test('Object selection works correctly', () async {
      // Place an object
      final objectId = await objectService.placeObject(
        BathroomItemType.sink,
        const Vector3(0.0, 0.0, 0.0),
      );

      // Initially no object should be selected
      expect(objectService.selectedObjectId, isNull);

      // Select the object
      await objectService.selectObject(objectId);
      expect(objectService.selectedObjectId, equals(objectId));

      // Test selection stream
      String? receivedSelection;
      final subscription = objectService.selectionUpdates.listen((selection) {
        receivedSelection = selection;
      });

      // Change selection
      await objectService.deselectObject();
      await Future.delayed(
        const Duration(milliseconds: 10),
      ); // Allow stream to update

      expect(objectService.selectedObjectId, isNull);
      expect(receivedSelection, isNull);

      await subscription.cancel();
    });

    test('Object selection with invalid ID throws error', () async {
      // Try to select non-existent object
      expect(
        () => objectService.selectObject('non_existent_id'),
        throwsA(isA<ARError>()),
      );
    });

    test('Object deletion works correctly', () async {
      // Place multiple objects
      final objectId1 = await objectService.placeObject(
        BathroomItemType.sink,
        const Vector3(0.0, 0.0, 0.0),
      );
      final objectId2 = await objectService.placeObject(
        BathroomItemType.toilet,
        const Vector3(1.0, 0.0, 0.0),
      );

      // Verify objects exist
      expect(objectService.placedObjects.length, equals(2));
      expect(objectService.getObject(objectId1), isNotNull);
      expect(objectService.getObject(objectId2), isNotNull);

      // Select first object
      await objectService.selectObject(objectId1);
      expect(objectService.selectedObjectId, equals(objectId1));

      // Delete the selected object
      await objectService.deleteObject(objectId1);

      // Verify object was deleted
      expect(objectService.placedObjects.length, equals(1));
      expect(objectService.getObject(objectId1), isNull);
      expect(objectService.getObject(objectId2), isNotNull);

      // Verify selection was cleared
      expect(objectService.selectedObjectId, isNull);

      // Verify anchor was removed
      expect(anchorService.activeAnchors.length, equals(1));
    });

    test('Object deletion with invalid ID throws error', () async {
      // Try to delete non-existent object
      expect(
        () => objectService.deleteObject('non_existent_id'),
        throwsA(isA<ARError>()),
      );
    });

    test('Clear all objects works correctly', () async {
      // Place multiple objects
      final objectId1 = await objectService.placeObject(
        BathroomItemType.sink,
        const Vector3(0.0, 0.0, 0.0),
      );
      final objectId2 = await objectService.placeObject(
        BathroomItemType.toilet,
        const Vector3(1.0, 0.0, 0.0),
      );
      final objectId3 = await objectService.placeObject(
        BathroomItemType.cabinet,
        const Vector3(-1.0, 0.0, 0.0),
      );

      // Select one object
      await objectService.selectObject(objectId2);

      // Verify initial state
      expect(objectService.placedObjects.length, equals(3));
      expect(objectService.selectedObjectId, equals(objectId2));
      expect(anchorService.activeAnchors.length, equals(3));

      // Clear all objects
      await objectService.clearAllObjects();

      // Verify all objects were cleared
      expect(objectService.placedObjects.length, equals(0));
      expect(objectService.selectedObjectId, isNull);
      expect(anchorService.activeAnchors.length, equals(0));

      // Verify individual objects no longer exist
      expect(objectService.getObject(objectId1), isNull);
      expect(objectService.getObject(objectId2), isNull);
      expect(objectService.getObject(objectId3), isNull);
    });

    test('Object updates stream works correctly', () async {
      final receivedUpdates = <List<PlacedObject>>[];
      final subscription = objectService.objectUpdates.listen((objects) {
        receivedUpdates.add(List.from(objects));
      });

      // Place first object
      final objectId1 = await objectService.placeObject(
        BathroomItemType.sink,
        const Vector3(0.0, 0.0, 0.0),
      );
      await Future.delayed(const Duration(milliseconds: 10));

      // Place second object
      final objectId2 = await objectService.placeObject(
        BathroomItemType.toilet,
        const Vector3(1.0, 0.0, 0.0),
      );
      await Future.delayed(const Duration(milliseconds: 10));

      // Delete first object
      await objectService.deleteObject(objectId1);
      await Future.delayed(const Duration(milliseconds: 10));

      // Clear all objects
      await objectService.clearAllObjects();
      await Future.delayed(const Duration(milliseconds: 10));

      // Verify stream updates
      expect(receivedUpdates.length, greaterThanOrEqualTo(4));

      // Check that we received updates for each operation
      bool foundSingleObject = false;
      bool foundTwoObjects = false;
      bool foundEmptyList = false;

      for (final update in receivedUpdates) {
        if (update.length == 1) foundSingleObject = true;
        if (update.length == 2) foundTwoObjects = true;
        if (update.isEmpty) foundEmptyList = true;
      }

      expect(
        foundSingleObject,
        isTrue,
        reason: 'Should receive update with single object',
      );
      expect(
        foundTwoObjects,
        isTrue,
        reason: 'Should receive update with two objects',
      );
      expect(
        foundEmptyList,
        isTrue,
        reason: 'Should receive update with empty list',
      );

      await subscription.cancel();
    });

    test('Object retrieval by type works correctly', () async {
      // Place objects of different types
      await objectService.placeObject(
        BathroomItemType.sink,
        const Vector3(0.0, 0.0, 0.0),
      );
      await objectService.placeObject(
        BathroomItemType.sink,
        const Vector3(1.0, 0.0, 0.0),
      );
      await objectService.placeObject(
        BathroomItemType.toilet,
        const Vector3(0.0, 0.0, 1.0),
      );
      await objectService.placeObject(
        BathroomItemType.cabinet,
        const Vector3(-1.0, 0.0, 0.0),
      );

      // Test retrieval by type
      final sinks = objectService.getObjectsByType(BathroomItemType.sink);
      expect(sinks.length, equals(2));
      expect(sinks.every((obj) => obj.type == BathroomItemType.sink), isTrue);

      final toilets = objectService.getObjectsByType(BathroomItemType.toilet);
      expect(toilets.length, equals(1));
      expect(toilets.first.type, equals(BathroomItemType.toilet));

      final cabinets = objectService.getObjectsByType(BathroomItemType.cabinet);
      expect(cabinets.length, equals(1));
      expect(cabinets.first.type, equals(BathroomItemType.cabinet));

      // Test retrieval of non-existent type
      final mirrors = objectService.getObjectsByType(BathroomItemType.mirror);
      expect(mirrors.length, equals(0));
    });

    test('Selection state consistency across operations', () async {
      // Place objects
      final objectId1 = await objectService.placeObject(
        BathroomItemType.sink,
        const Vector3(0.0, 0.0, 0.0),
      );
      final objectId2 = await objectService.placeObject(
        BathroomItemType.toilet,
        const Vector3(1.0, 0.0, 0.0),
      );

      // Select first object
      await objectService.selectObject(objectId1);
      expect(objectService.selectedObjectId, equals(objectId1));

      // Delete non-selected object - selection should remain
      await objectService.deleteObject(objectId2);
      expect(objectService.selectedObjectId, equals(objectId1));

      // Delete selected object - selection should be cleared
      await objectService.deleteObject(objectId1);
      expect(objectService.selectedObjectId, isNull);

      // Place new objects and select one
      final objectId3 = await objectService.placeObject(
        BathroomItemType.cabinet,
        const Vector3(0.0, 0.0, 0.0),
      );
      await objectService.selectObject(objectId3);
      expect(objectService.selectedObjectId, equals(objectId3));

      // Clear all objects - selection should be cleared
      await objectService.clearAllObjects();
      expect(objectService.selectedObjectId, isNull);
    });

    test('Object management operations maintain anchor consistency', () async {
      // Place objects
      final objectId1 = await objectService.placeObject(
        BathroomItemType.sink,
        const Vector3(0.0, 0.0, 0.0),
      );
      final objectId2 = await objectService.placeObject(
        BathroomItemType.toilet,
        const Vector3(1.0, 0.0, 0.0),
      );

      final object1 = objectService.getObject(objectId1)!;
      final object2 = objectService.getObject(objectId2)!;

      // Verify anchors exist
      expect(anchorService.isAnchorTracked(object1.anchorId), isTrue);
      expect(anchorService.isAnchorTracked(object2.anchorId), isTrue);
      expect(anchorService.activeAnchors.length, equals(2));

      // Delete one object
      await objectService.deleteObject(objectId1);

      // Verify corresponding anchor was removed
      expect(anchorService.isAnchorTracked(object1.anchorId), isFalse);
      expect(anchorService.isAnchorTracked(object2.anchorId), isTrue);
      expect(anchorService.activeAnchors.length, equals(1));

      // Clear all objects
      await objectService.clearAllObjects();

      // Verify all anchors were removed
      expect(anchorService.activeAnchors.length, equals(0));
    });

    // **Feature: arcore-integration, Property 9: Object Management Operations**
    // **Validates: Requirements 5.1, 5.2, 5.3, 5.4**
    test(
      'Property 9: Object Management Operations - For any object management operation (select, delete, reset), the internal object list and visual representation should remain synchronized, with immediate updates reflected in the UI',
      () async {
        // Run property test with multiple iterations
        for (int i = 0; i < 100; i++) {
          final objectIds = <String>[];
          final objectTypes = <BathroomItemType>[];
          final positions = <Vector3>[];

          // Generate random number of objects (1-5)
          final objectCount = (i % 5) + 1;

          try {
            // Place random objects
            for (int j = 0; j < objectCount; j++) {
              final objectType = _generateRandomBathroomItemType();
              final position = Vector3(
                (j - objectCount / 2) * 0.8, // Spread objects out
                0.0,
                0.0,
              );

              final objectId = await objectService.placeObject(
                objectType,
                position,
              );
              objectIds.add(objectId);
              objectTypes.add(objectType);
              positions.add(position);
            }

            // Verify initial state consistency
            expect(
              objectService.placedObjects.length,
              equals(objectIds.length),
              reason: 'Placed objects count should match expected count',
            );

            // Verify all objects exist and have correct properties
            for (int j = 0; j < objectIds.length; j++) {
              final object = objectService.getObject(objectIds[j]);
              expect(
                object,
                isNotNull,
                reason: 'Placed object should be retrievable by ID',
              );
              expect(
                object!.type,
                equals(objectTypes[j]),
                reason: 'Object type should be preserved',
              );
              expect(
                object.position.x,
                closeTo(positions[j].x, 1e-6),
                reason: 'Object position should be preserved',
              );

              // Verify object appears in placed objects list
              expect(
                objectService.placedObjects.any(
                  (obj) => obj.id == objectIds[j],
                ),
                isTrue,
                reason: 'Object should appear in placed objects list',
              );

              // Verify anchor exists and is tracked
              expect(
                anchorService.isAnchorTracked(object.anchorId),
                isTrue,
                reason: 'Object anchor should be tracked',
              );
            }

            // Test selection operations
            if (objectIds.isNotEmpty) {
              final selectedIndex = i % objectIds.length;
              final selectedId = objectIds[selectedIndex];

              // Test selection
              await objectService.selectObject(selectedId);
              expect(
                objectService.selectedObjectId,
                equals(selectedId),
                reason: 'Selected object ID should match',
              );

              // Test deselection
              await objectService.deselectObject();
              expect(
                objectService.selectedObjectId,
                isNull,
                reason: 'No object should be selected after deselection',
              );

              // Re-select for deletion test
              await objectService.selectObject(selectedId);
            }

            // Test deletion operations
            if (objectIds.length > 1) {
              final deleteIndex = i % objectIds.length;
              final deleteId = objectIds[deleteIndex];
              final deleteObject = objectService.getObject(deleteId)!;
              final initialCount = objectService.placedObjects.length;

              // Delete object
              await objectService.deleteObject(deleteId);

              // Verify object was removed
              expect(
                objectService.placedObjects.length,
                equals(initialCount - 1),
                reason: 'Object count should decrease after deletion',
              );
              expect(
                objectService.getObject(deleteId),
                isNull,
                reason: 'Deleted object should not be retrievable',
              );
              expect(
                objectService.placedObjects.any((obj) => obj.id == deleteId),
                isFalse,
                reason:
                    'Deleted object should not appear in placed objects list',
              );

              // Verify anchor was removed
              expect(
                anchorService.isAnchorTracked(deleteObject.anchorId),
                isFalse,
                reason: 'Deleted object anchor should not be tracked',
              );

              // If deleted object was selected, selection should be cleared
              if (objectService.selectedObjectId == deleteId) {
                expect(
                  objectService.selectedObjectId,
                  isNull,
                  reason:
                      'Selection should be cleared when selected object is deleted',
                );
              }

              // Remove deleted object from tracking
              objectIds.removeAt(deleteIndex);
              objectTypes.removeAt(deleteIndex);
              positions.removeAt(deleteIndex);
            }

            // Test object retrieval by type
            for (final type in BathroomItemType.values) {
              final objectsOfType = objectService.getObjectsByType(type);
              final expectedCount = objectTypes.where((t) => t == type).length;

              expect(
                objectsOfType.length,
                equals(expectedCount),
                reason: 'Objects by type count should match expected count',
              );

              // Verify all returned objects are of correct type
              for (final obj in objectsOfType) {
                expect(
                  obj.type,
                  equals(type),
                  reason:
                      'All objects returned by type should have correct type',
                );
                expect(
                  objectIds.contains(obj.id),
                  isTrue,
                  reason:
                      'Objects returned by type should be in our tracking list',
                );
              }
            }

            // Test clear all operations
            final finalCount = objectService.placedObjects.length;
            final finalAnchorCount = anchorService.activeAnchors.length;

            await objectService.clearAllObjects();

            // Verify all objects were cleared
            expect(
              objectService.placedObjects.length,
              equals(0),
              reason: 'All objects should be cleared',
            );
            expect(
              objectService.selectedObjectId,
              isNull,
              reason:
                  'Selection should be cleared when all objects are cleared',
            );
            expect(
              anchorService.activeAnchors.length,
              equals(0),
              reason: 'All anchors should be cleared',
            );

            // Verify individual objects no longer exist
            for (final objectId in objectIds) {
              expect(
                objectService.getObject(objectId),
                isNull,
                reason: 'Individual objects should not exist after clear all',
              );
            }

            // Verify object retrieval by type returns empty lists
            for (final type in BathroomItemType.values) {
              final objectsOfType = objectService.getObjectsByType(type);
              expect(
                objectsOfType.length,
                equals(0),
                reason: 'Objects by type should be empty after clear all',
              );
            }
          } catch (e) {
            // If placement fails due to collision or invalid position, that's acceptable
            if (e is ARError &&
                (e.type == ARErrorType.invalidPlacement ||
                    e.type == ARErrorType.collisionDetected)) {
              // Clean up and continue
              await objectService.clearAllObjects();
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

// Helper function for generating test data
BathroomItemType _generateRandomBathroomItemType() {
  final random = math.Random();
  return BathroomItemType.values[random.nextInt(
    BathroomItemType.values.length,
  )];
}
