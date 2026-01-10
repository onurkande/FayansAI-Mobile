import 'package:flutter/foundation.dart';
import '../models/ar_models.dart';
import '../models/layout_data.dart';
import 'ar_services.dart';

/// Implementation of CollisionDetectionService for spatial collision detection
class CollisionDetectionServiceImpl implements CollisionDetectionService {
  final List<PlacedObject> Function() _getPlacedObjects;

  CollisionDetectionServiceImpl({
    required List<PlacedObject> Function() getPlacedObjects,
  }) : _getPlacedObjects = getPlacedObjects;

  // Standard bounding box dimensions for bathroom items (in meters)
  static final Map<BathroomItemType, Map<String, Vector3>> _boundingBoxes = {
    BathroomItemType.toilet: {
      'min': const Vector3(-0.35, 0.0, -0.6),
      'max': const Vector3(0.35, 0.8, 0.6),
    },
    BathroomItemType.sink: {
      'min': const Vector3(-0.4, 0.0, -0.3),
      'max': const Vector3(0.4, 0.85, 0.3),
    },
    BathroomItemType.showerCabin: {
      'min': const Vector3(-0.5, 0.0, -0.5),
      'max': const Vector3(0.5, 2.2, 0.5),
    },
    BathroomItemType.cabinet: {
      'min': const Vector3(-0.3, 0.0, -0.2),
      'max': const Vector3(0.3, 1.8, 0.2),
    },
    BathroomItemType.mirror: {
      'min': const Vector3(-0.4, 1.0, -0.05),
      'max': const Vector3(0.4, 1.8, 0.05),
    },
  };

  // Minimum distances between different object types (in meters)
  static final Map<String, double> _minimumDistances = {
    'toilet_sink': 0.6,
    'toilet_showerCabin': 0.4,
    'toilet_cabinet': 0.3,
    'toilet_mirror': 0.3,
    'sink_showerCabin': 0.3,
    'sink_cabinet': 0.2,
    'sink_mirror': 0.2,
    'showerCabin_cabinet': 0.3,
    'showerCabin_mirror': 0.3,
    'cabinet_mirror': 0.2,
  };

  @override
  bool checkObjectCollision(PlacedObject obj1, PlacedObject obj2) {
    // Get bounding boxes for both objects
    final bbox1 = _getTransformedBoundingBox(obj1);
    final bbox2 = _getTransformedBoundingBox(obj2);

    // Check for AABB (Axis-Aligned Bounding Box) collision
    return _checkAABBCollision(bbox1, bbox2);
  }

  @override
  bool checkCollisionAtTransform(
    BathroomItemType type,
    Transform transform, {
    String? excludeObjectId,
  }) {
    // Create a temporary object for collision testing
    final testObject = PlacedObject(
      id: 'test',
      type: type,
      transform: transform,
      anchorId: 'test',
      placedAt: DateTime.now(),
    );

    // Check against all placed objects
    final placedObjects = _getPlacedObjects();
    for (final object in placedObjects) {
      if (excludeObjectId != null && object.id == excludeObjectId) {
        continue;
      }

      if (checkObjectCollision(testObject, object)) {
        return true;
      }
    }

    return false;
  }

  @override
  List<PlacedObject> getCollidingObjects(PlacedObject object) {
    final collidingObjects = <PlacedObject>[];
    final placedObjects = _getPlacedObjects();

    for (final otherObject in placedObjects) {
      if (otherObject.id != object.id &&
          checkObjectCollision(object, otherObject)) {
        collidingObjects.add(otherObject);
      }
    }

    return collidingObjects;
  }

  @override
  bool isWithinPlaneBoundaries(
    PlacedObject object,
    List<DetectedPlane> planes,
  ) {
    final position = object.transform.position;

    // Find the closest horizontal plane (floor)
    DetectedPlane? floorPlane;
    double minDistance = double.infinity;

    for (final plane in planes) {
      if (plane.type == PlaneType.horizontal) {
        final distance = (position - plane.center).magnitude;
        if (distance < minDistance) {
          minDistance = distance;
          floorPlane = plane;
        }
      }
    }

    if (floorPlane == null) return false;

    // Check if object position is within the plane boundaries
    return floorPlane.containsPoint(position);
  }

  @override
  Map<String, Vector3> getBoundingBox(BathroomItemType type) {
    return _boundingBoxes[type] ??
        {
          'min': const Vector3(-0.2, 0.0, -0.2),
          'max': const Vector3(0.2, 0.5, 0.2),
        };
  }

  @override
  bool isValidPlacement(
    BathroomItemType type,
    Vector3 position,
    List<DetectedPlane> planes,
  ) {
    // Check if position is on a horizontal plane
    for (final plane in planes) {
      if (plane.type == PlaneType.horizontal && plane.containsPoint(position)) {
        return true;
      }
    }
    return false;
  }

  @override
  List<Vector3> getSuggestedPlacements(
    BathroomItemType type,
    List<DetectedPlane> planes,
  ) {
    final suggestions = <Vector3>[];

    // Find the largest horizontal plane
    DetectedPlane? largestPlane;
    double maxArea = 0.0;

    for (final plane in planes) {
      if (plane.type == PlaneType.horizontal && plane.area > maxArea) {
        maxArea = plane.area;
        largestPlane = plane;
      }
    }

    if (largestPlane == null) return suggestions;

    // Generate grid of potential positions on the plane
    final bbox = largestPlane.boundingBox;
    final min = bbox['min']!;
    final max = bbox['max']!;

    const gridSpacing = 0.5; // 50cm spacing

    for (double x = min.x; x <= max.x; x += gridSpacing) {
      for (double z = min.z; z <= max.z; z += gridSpacing) {
        final position = Vector3(x, largestPlane.center.y, z);
        if (largestPlane.containsPoint(position)) {
          suggestions.add(position);
        }
      }
    }

    return suggestions;
  }

  @override
  double getMinimumDistance(BathroomItemType type1, BathroomItemType type2) {
    final key1 =
        '${type1.toString().split('.').last}_${type2.toString().split('.').last}';
    final key2 =
        '${type2.toString().split('.').last}_${type1.toString().split('.').last}';

    return _minimumDistances[key1] ?? _minimumDistances[key2] ?? 0.3;
  }

  /// Get the transformed bounding box for an object
  Map<String, Vector3> _getTransformedBoundingBox(PlacedObject object) {
    final bbox = getBoundingBox(object.type);
    final transform = object.transform;

    // Apply scale and position transformation
    final scaledMin = Vector3(
      bbox['min']!.x * transform.scale.x,
      bbox['min']!.y * transform.scale.y,
      bbox['min']!.z * transform.scale.z,
    );

    final scaledMax = Vector3(
      bbox['max']!.x * transform.scale.x,
      bbox['max']!.y * transform.scale.y,
      bbox['max']!.z * transform.scale.z,
    );

    // Apply position offset
    final worldMin = scaledMin + transform.position;
    final worldMax = scaledMax + transform.position;

    return {'min': worldMin, 'max': worldMax};
  }

  /// Check collision between two axis-aligned bounding boxes
  bool _checkAABBCollision(
    Map<String, Vector3> bbox1,
    Map<String, Vector3> bbox2,
  ) {
    final min1 = bbox1['min']!;
    final max1 = bbox1['max']!;
    final min2 = bbox2['min']!;
    final max2 = bbox2['max']!;

    // Check for separation on each axis
    if (max1.x < min2.x || min1.x > max2.x) return false;
    if (max1.y < min2.y || min1.y > max2.y) return false;
    if (max1.z < min2.z || min1.z > max2.z) return false;

    // If no separation on any axis, there's a collision
    return true;
  }
}
