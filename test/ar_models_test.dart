import 'package:flutter_test/flutter_test.dart';
import 'package:fayansai_mobile/models/ar_models.dart';
import 'package:fayansai_mobile/models/layout_data.dart';
import 'dart:math' as math;

void main() {
  group('AR Models Property Tests', () {
    // **Feature: arcore-integration, Property 7: Export Data Completeness**
    // **Validates: Requirements 6.1, 6.2, 6.3, 6.4, 6.5**
    test(
      'Property 7: Export Data Completeness - For any ARExportData, all required fields should be present and valid',
      () {
        // Run property test with multiple iterations
        for (int i = 0; i < 100; i++) {
          // Generate random test data
          final exportData = _generateRandomARExportData();

          // Test JSON serialization round-trip
          final json = exportData.toJson();
          final reconstructed = ARExportData.fromJson(json);

          // Verify all required fields are present in JSON
          expect(
            json.containsKey('placed_objects'),
            isTrue,
            reason: 'Export data must contain placed_objects field',
          );
          expect(
            json.containsKey('detected_planes'),
            isTrue,
            reason: 'Export data must contain detected_planes field',
          );
          expect(
            json.containsKey('ar_reference_data'),
            isTrue,
            reason: 'Export data must contain ar_reference_data field',
          );
          expect(
            json.containsKey('metadata'),
            isTrue,
            reason: 'Export data must contain metadata field',
          );

          // Verify metadata completeness
          final metadataJson = json['metadata'] as Map<String, dynamic>;
          expect(
            metadataJson.containsKey('timestamp'),
            isTrue,
            reason: 'Metadata must contain timestamp',
          );
          expect(
            metadataJson.containsKey('device_model'),
            isTrue,
            reason: 'Metadata must contain device_model',
          );
          expect(
            metadataJson.containsKey('app_version'),
            isTrue,
            reason: 'Metadata must contain app_version',
          );
          expect(
            metadataJson.containsKey('ar_engine_version'),
            isTrue,
            reason: 'Metadata must contain ar_engine_version',
          );
          expect(
            metadataJson.containsKey('scan_metrics'),
            isTrue,
            reason: 'Metadata must contain scan_metrics',
          );

          // Verify placed objects completeness
          final placedObjectsJson = json['placed_objects'] as List;
          for (final objJson in placedObjectsJson) {
            final obj = objJson as Map<String, dynamic>;
            expect(
              obj.containsKey('id'),
              isTrue,
              reason: 'PlacedObject must contain id',
            );
            expect(
              obj.containsKey('type'),
              isTrue,
              reason: 'PlacedObject must contain type',
            );
            expect(
              obj.containsKey('transform'),
              isTrue,
              reason: 'PlacedObject must contain transform',
            );
            expect(
              obj.containsKey('anchor_id'),
              isTrue,
              reason: 'PlacedObject must contain anchor_id',
            );
            expect(
              obj.containsKey('placed_at'),
              isTrue,
              reason: 'PlacedObject must contain placed_at',
            );

            // Verify transform completeness
            final transformJson = obj['transform'] as Map<String, dynamic>;
            expect(
              transformJson.containsKey('position'),
              isTrue,
              reason: 'Transform must contain position',
            );
            expect(
              transformJson.containsKey('rotation'),
              isTrue,
              reason: 'Transform must contain rotation',
            );
            expect(
              transformJson.containsKey('scale'),
              isTrue,
              reason: 'Transform must contain scale',
            );
          }

          // Verify detected planes completeness
          final detectedPlanesJson = json['detected_planes'] as List;
          for (final planeJson in detectedPlanesJson) {
            final plane = planeJson as Map<String, dynamic>;
            expect(
              plane.containsKey('id'),
              isTrue,
              reason: 'DetectedPlane must contain id',
            );
            expect(
              plane.containsKey('type'),
              isTrue,
              reason: 'DetectedPlane must contain type',
            );
            expect(
              plane.containsKey('vertices'),
              isTrue,
              reason: 'DetectedPlane must contain vertices',
            );
            expect(
              plane.containsKey('center'),
              isTrue,
              reason: 'DetectedPlane must contain center',
            );
            expect(
              plane.containsKey('normal'),
              isTrue,
              reason: 'DetectedPlane must contain normal',
            );
            expect(
              plane.containsKey('area'),
              isTrue,
              reason: 'DetectedPlane must contain area',
            );
            expect(
              plane.containsKey('detected_at'),
              isTrue,
              reason: 'DetectedPlane must contain detected_at',
            );
          }

          // Verify round-trip consistency
          expect(
            reconstructed.placedObjects.length,
            equals(exportData.placedObjects.length),
            reason: 'Round-trip should preserve number of placed objects',
          );
          expect(
            reconstructed.detectedPlanes.length,
            equals(exportData.detectedPlanes.length),
            reason: 'Round-trip should preserve number of detected planes',
          );
          expect(
            reconstructed.metadata.timestamp,
            equals(exportData.metadata.timestamp),
            reason: 'Round-trip should preserve metadata timestamp',
          );
          expect(
            reconstructed.metadata.deviceModel,
            equals(exportData.metadata.deviceModel),
            reason: 'Round-trip should preserve device model',
          );

          // Verify compatibility with existing project structure
          final layoutData = exportData.toLayoutData('test-project-id');
          expect(
            layoutData.projectId,
            equals('test-project-id'),
            reason: 'LayoutData conversion should preserve project ID',
          );
          expect(
            layoutData.items.length,
            equals(exportData.placedObjects.length),
            reason: 'LayoutData should contain all placed objects',
          );

          // Verify each converted item maintains essential data
          for (int j = 0; j < exportData.placedObjects.length; j++) {
            final originalObj = exportData.placedObjects[j];
            final convertedItem = layoutData.items[j];

            expect(
              convertedItem.id,
              equals(originalObj.id),
              reason: 'Converted item should preserve ID',
            );
            expect(
              convertedItem.type,
              equals(originalObj.type),
              reason: 'Converted item should preserve type',
            );
            expect(
              convertedItem.x,
              equals(originalObj.position.x),
              reason: 'Converted item should preserve X position',
            );
            expect(
              convertedItem.y,
              equals(originalObj.position.y),
              reason: 'Converted item should preserve Y position',
            );
            expect(
              convertedItem.z,
              equals(originalObj.position.z),
              reason: 'Converted item should preserve Z position',
            );
          }
        }
      },
    );

    test('Vector3 mathematical operations maintain consistency', () {
      for (int i = 0; i < 100; i++) {
        final v1 = _generateRandomVector3();
        final v2 = _generateRandomVector3();
        final scalar = _generateRandomDouble(-10, 10);

        // Test commutative property of addition
        expect(
          (v1 + v2),
          equals(v2 + v1),
          reason: 'Vector addition should be commutative',
        );

        // Test associative property with scalar multiplication
        expect(
          (v1 * scalar) * 2,
          equals(v1 * (scalar * 2)),
          reason: 'Scalar multiplication should be associative',
        );

        // Test dot product symmetry
        expect(
          v1.dot(v2),
          equals(v2.dot(v1)),
          reason: 'Dot product should be symmetric',
        );

        // Test magnitude is always non-negative
        expect(
          v1.magnitude,
          greaterThanOrEqualTo(0),
          reason: 'Vector magnitude should always be non-negative',
        );

        // Test normalized vector has magnitude 1 (unless zero vector)
        if (v1.magnitude > 0) {
          expect(
            v1.normalized.magnitude,
            closeTo(1.0, 0.0001),
            reason: 'Normalized vector should have magnitude 1',
          );
        }
      }
    });

    test('Transform operations maintain consistency', () {
      for (int i = 0; i < 100; i++) {
        final transform1 = _generateRandomTransform();
        final transform2 = _generateRandomTransform();
        final t = math.Random().nextDouble();

        // Test lerp bounds - At t=0, should equal first transform
        final lerp0 = transform1.lerp(transform2, 0.0);
        expect(
          lerp0.position.x,
          closeTo(transform1.position.x, 1e-10),
          reason: 'Lerp at t=0 should equal first transform position X',
        );
        expect(
          lerp0.position.y,
          closeTo(transform1.position.y, 1e-10),
          reason: 'Lerp at t=0 should equal first transform position Y',
        );
        expect(
          lerp0.position.z,
          closeTo(transform1.position.z, 1e-10),
          reason: 'Lerp at t=0 should equal first transform position Z',
        );
        expect(
          lerp0.rotation.x,
          closeTo(transform1.rotation.x, 1e-10),
          reason: 'Lerp at t=0 should equal first transform rotation X',
        );
        expect(
          lerp0.rotation.y,
          closeTo(transform1.rotation.y, 1e-10),
          reason: 'Lerp at t=0 should equal first transform rotation Y',
        );
        expect(
          lerp0.rotation.z,
          closeTo(transform1.rotation.z, 1e-10),
          reason: 'Lerp at t=0 should equal first transform rotation Z',
        );
        expect(
          lerp0.scale.x,
          closeTo(transform1.scale.x, 1e-10),
          reason: 'Lerp at t=0 should equal first transform scale X',
        );
        expect(
          lerp0.scale.y,
          closeTo(transform1.scale.y, 1e-10),
          reason: 'Lerp at t=0 should equal first transform scale Y',
        );
        expect(
          lerp0.scale.z,
          closeTo(transform1.scale.z, 1e-10),
          reason: 'Lerp at t=0 should equal first transform scale Z',
        );

        // At t=1, should equal second transform
        final lerp1 = transform1.lerp(transform2, 1.0);
        expect(
          lerp1.position.x,
          closeTo(transform2.position.x, 1e-10),
          reason: 'Lerp at t=1 should equal second transform position X',
        );
        expect(
          lerp1.position.y,
          closeTo(transform2.position.y, 1e-10),
          reason: 'Lerp at t=1 should equal second transform position Y',
        );
        expect(
          lerp1.position.z,
          closeTo(transform2.position.z, 1e-10),
          reason: 'Lerp at t=1 should equal second transform position Z',
        );
        expect(
          lerp1.rotation.x,
          closeTo(transform2.rotation.x, 1e-10),
          reason: 'Lerp at t=1 should equal second transform rotation X',
        );
        expect(
          lerp1.rotation.y,
          closeTo(transform2.rotation.y, 1e-10),
          reason: 'Lerp at t=1 should equal second transform rotation Y',
        );
        expect(
          lerp1.rotation.z,
          closeTo(transform2.rotation.z, 1e-10),
          reason: 'Lerp at t=1 should equal second transform rotation Z',
        );
        expect(
          lerp1.scale.x,
          closeTo(transform2.scale.x, 1e-10),
          reason: 'Lerp at t=1 should equal second transform scale X',
        );
        expect(
          lerp1.scale.y,
          closeTo(transform2.scale.y, 1e-10),
          reason: 'Lerp at t=1 should equal second transform scale Y',
        );
        expect(
          lerp1.scale.z,
          closeTo(transform2.scale.z, 1e-10),
          reason: 'Lerp at t=1 should equal second transform scale Z',
        );
      }
    });
  });
}

// Helper functions for generating random test data
ARExportData _generateRandomARExportData() {
  final random = math.Random();

  // Generate random placed objects
  final objectCount = random.nextInt(10) + 1;
  final placedObjects = List.generate(objectCount, (index) {
    return PlacedObject(
      id: 'obj_$index',
      type: BathroomItemType
          .values[random.nextInt(BathroomItemType.values.length)],
      transform: _generateRandomTransform(),
      anchorId: 'anchor_$index',
      placedAt: DateTime.now().subtract(
        Duration(minutes: random.nextInt(1000)),
      ),
    );
  });

  // Generate random detected planes
  final planeCount = random.nextInt(5) + 1;
  final detectedPlanes = List.generate(planeCount, (index) {
    return DetectedPlane(
      id: 'plane_$index',
      type: PlaneType.values[random.nextInt(PlaneType.values.length)],
      vertices: _generateRandomVertices(),
      center: _generateRandomVector3(),
      normal: _generateRandomVector3().normalized,
      area: _generateRandomDouble(0.1, 50.0),
      detectedAt: DateTime.now().subtract(
        Duration(minutes: random.nextInt(1000)),
      ),
    );
  });

  // Generate metadata
  final metadata = ExportMetadata(
    timestamp: DateTime.now(),
    deviceModel: 'TestDevice_${random.nextInt(1000)}',
    appVersion: '1.0.${random.nextInt(100)}',
    arEngineVersion: 'ARCore_${random.nextInt(100)}',
    scanMetrics: {
      'scan_duration': random.nextInt(300),
      'plane_count': planeCount,
      'tracking_quality': random.nextDouble(),
    },
  );

  return ARExportData(
    placedObjects: placedObjects,
    detectedPlanes: detectedPlanes,
    arReferenceData: {
      'session_id': 'session_${random.nextInt(10000)}',
      'tracking_state': 'tracking',
      'camera_intrinsics': [
        [random.nextDouble() * 1000, 0, random.nextDouble() * 500],
        [0, random.nextDouble() * 1000, random.nextDouble() * 500],
        [0, 0, 1],
      ],
    },
    metadata: metadata,
  );
}

Vector3 _generateRandomVector3() {
  final random = math.Random();
  return Vector3(
    _generateRandomDouble(-100, 100),
    _generateRandomDouble(-100, 100),
    _generateRandomDouble(-100, 100),
  );
}

Transform _generateRandomTransform() {
  return Transform(
    position: _generateRandomVector3(),
    rotation: Vector3(
      _generateRandomDouble(0, 360),
      _generateRandomDouble(0, 360),
      _generateRandomDouble(0, 360),
    ),
    scale: Vector3(
      _generateRandomDouble(0.1, 5.0),
      _generateRandomDouble(0.1, 5.0),
      _generateRandomDouble(0.1, 5.0),
    ),
  );
}

List<Vector3> _generateRandomVertices() {
  final random = math.Random();
  final vertexCount = random.nextInt(6) + 3; // 3-8 vertices
  return List.generate(vertexCount, (index) => _generateRandomVector3());
}

double _generateRandomDouble(double min, double max) {
  final random = math.Random();
  return min + (max - min) * random.nextDouble();
}
