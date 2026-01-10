import 'package:flutter_test/flutter_test.dart';
import 'package:fayansai_mobile/models/ar_models.dart';
import 'package:fayansai_mobile/models/layout_data.dart';
import 'package:fayansai_mobile/services/object_management_service_impl.dart';
import 'package:fayansai_mobile/services/anchor_management_service_impl.dart';
import 'package:fayansai_mobile/services/ar_session_service_mock.dart';

void main() {
  group('Object Transformation Tests', () {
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

    test('Object scaling works correctly', () async {
      // Place an object
      final objectId = await objectService.placeObject(
        BathroomItemType.sink,
        const Vector3(0.0, 0.0, 0.0),
      );

      // Test scaling
      final scaleResult = await objectService.scaleObject(objectId, 2.0);
      expect(scaleResult, isTrue, reason: 'Scaling should succeed');

      final scaledObject = objectService.getObject(objectId);
      expect(scaledObject, isNotNull);
      expect(scaledObject!.scale.x, equals(2.0));
      expect(scaledObject.scale.y, equals(2.0));
      expect(scaledObject.scale.z, equals(2.0));

      // Test invalid scale (too small)
      final invalidScaleResult = await objectService.scaleObject(
        objectId,
        0.05,
      );
      expect(invalidScaleResult, isFalse, reason: 'Invalid scale should fail');

      // Test invalid scale (too large)
      final invalidScaleResult2 = await objectService.scaleObject(
        objectId,
        10.0,
      );
      expect(invalidScaleResult2, isFalse, reason: 'Invalid scale should fail');
    });

    test('Object rotation works correctly', () async {
      // Place an object
      final objectId = await objectService.placeObject(
        BathroomItemType.toilet,
        const Vector3(0.0, 0.0, 0.0),
      );

      // Test rotation
      final rotateResult = await objectService.rotateObject(objectId, 90.0);
      expect(rotateResult, isTrue, reason: 'Rotation should succeed');

      final rotatedObject = objectService.getObject(objectId);
      expect(rotatedObject, isNotNull);
      expect(rotatedObject!.rotation.y, equals(90.0));

      // Test rotation normalization (over 360 degrees)
      final rotateResult2 = await objectService.rotateObject(objectId, 450.0);
      expect(
        rotateResult2,
        isTrue,
        reason: 'Rotation normalization should work',
      );

      final rotatedObject2 = objectService.getObject(objectId);
      expect(rotatedObject2!.rotation.y, equals(90.0)); // 450 % 360 = 90
    });

    test('Object movement works correctly', () async {
      // Place an object
      final objectId = await objectService.placeObject(
        BathroomItemType.cabinet,
        const Vector3(0.0, 0.0, 0.0),
      );

      // Test movement
      final newPosition = const Vector3(0.5, 0.0, 0.5);
      final moveResult = await objectService.moveObject(objectId, newPosition);
      expect(moveResult, isTrue, reason: 'Movement should succeed');

      final movedObject = objectService.getObject(objectId);
      expect(movedObject, isNotNull);
      expect(movedObject!.position.x, closeTo(0.5, 1e-6));
      expect(movedObject.position.y, closeTo(0.0, 1e-6));
      expect(movedObject.position.z, closeTo(0.5, 1e-6));

      // Test invalid movement (outside plane boundaries)
      final invalidPosition = const Vector3(1000.0, 0.0, 1000.0);
      final invalidMoveResult = await objectService.moveObject(
        objectId,
        invalidPosition,
      );
      expect(
        invalidMoveResult,
        isFalse,
        reason: 'Invalid movement should fail',
      );
    });

    test('Transform operations maintain object consistency', () async {
      // Place an object
      final objectId = await objectService.placeObject(
        BathroomItemType.mirror,
        const Vector3(0.0, 0.0, 0.0),
      );

      final originalObject = objectService.getObject(objectId)!;

      // Add a small delay to ensure timestamp difference
      await Future.delayed(const Duration(milliseconds: 10));

      // Perform multiple transformations
      await objectService.scaleObject(objectId, 1.5);
      await objectService.rotateObject(objectId, 45.0);
      await objectService.moveObject(objectId, const Vector3(0.2, 0.0, 0.2));

      final transformedObject = objectService.getObject(objectId)!;

      // Verify object ID and type remain unchanged
      expect(transformedObject.id, equals(originalObject.id));
      expect(transformedObject.type, equals(originalObject.type));
      expect(transformedObject.anchorId, isNotEmpty);

      // Verify transformations were applied
      expect(transformedObject.scale.x, equals(1.5));
      expect(transformedObject.rotation.y, equals(45.0));
      expect(transformedObject.position.x, closeTo(0.2, 1e-6));
      expect(transformedObject.position.z, closeTo(0.2, 1e-6));

      // Verify lastModified timestamp was updated
      expect(transformedObject.lastModified, isNotNull);
      if (transformedObject.lastModified != null) {
        expect(
          transformedObject.lastModified!.isAfter(originalObject.placedAt) ||
              transformedObject.lastModified!.isAtSameMomentAs(
                originalObject.placedAt,
              ),
          isTrue,
          reason: 'lastModified should be after or equal to placedAt',
        );
      }
    });
  });
}
