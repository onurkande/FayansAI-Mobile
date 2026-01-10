import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../models/ar_models.dart';
import '../models/layout_data.dart';
import 'ar_services.dart';

/// Implementation of ObjectManagementService for AR object placement and management
class ObjectManagementServiceImpl implements ObjectManagementService {
  final ARSessionService _arSessionService;
  late final CollisionDetectionService _collisionService;
  final AnchorManagementService _anchorService;

  final List<PlacedObject> _placedObjects = [];
  final StreamController<List<PlacedObject>> _objectUpdatesController =
      StreamController<List<PlacedObject>>.broadcast();
  final StreamController<String?> _selectionUpdatesController =
      StreamController<String?>.broadcast();
  final StreamController<ARError> _errorController =
      StreamController<ARError>.broadcast();

  String? _selectedObjectId;
  List<DetectedPlane> _currentPlanes = [];
  StreamSubscription<List<DetectedPlane>>? _planesSubscription;

  // Error handling and limits
  static const int _maxObjects = 50; // Maximum objects to prevent memory issues
  static const double _minScale = 0.1;
  static const double _maxScale = 5.0;

  ObjectManagementServiceImpl({
    required ARSessionService arSessionService,
    required AnchorManagementService anchorService,
  }) : _arSessionService = arSessionService,
       _anchorService = anchorService {
    // Initialize collision service
    _collisionService = CollisionDetectionServiceImpl(
      getPlacedObjects: () => _placedObjects,
    );

    // Subscribe to plane updates
    _planesSubscription = _arSessionService.detectedPlanes.listen((planes) {
      _currentPlanes = planes;
    });
  }

  @override
  List<PlacedObject> get placedObjects => List.unmodifiable(_placedObjects);

  @override
  Stream<List<PlacedObject>> get objectUpdates =>
      _objectUpdatesController.stream;

  @override
  String? get selectedObjectId => _selectedObjectId;

  @override
  Stream<String?> get selectionUpdates => _selectionUpdatesController.stream;

  @override
  Stream<ARError> get errors => _errorController.stream;

  @override
  int get objectCount => _placedObjects.length;

  @override
  int get maxObjects => _maxObjects;

  @override
  bool get wouldExceedLimit => _placedObjects.length >= _maxObjects;

  @override
  Future<String> placeObject(BathroomItemType type, Vector3 position) async {
    try {
      // Check object limit
      if (wouldExceedLimit) {
        final error = ARError.objectLimitExceeded(
          details: 'Cannot place more than $_maxObjects objects',
          metadata: {'current_count': objectCount, 'max_objects': _maxObjects},
        );
        _handleError(error);
        throw error;
      }

      // Validate placement position
      if (!canPlaceObjectAt(type, position)) {
        final error = ARError.invalidPlacement(
          details:
              'Position is outside valid plane boundaries or would cause collision',
          metadata: {'position': position.toJson(), 'type': type.toString()},
        );
        _handleError(error);
        throw error;
      }

      // Create anchor for stable positioning
      final anchorId = await _anchorService.createAnchor(position);
      if (anchorId == null) {
        final error = ARError.anchorCreationFailed(
          details: 'Failed to create anchor at position $position',
          metadata: {'position': position.toJson()},
        );
        _handleError(error);
        throw error;
      }

      // Generate unique object ID
      final objectId = _generateObjectId();

      // Create placed object with default transform
      final placedObject = PlacedObject(
        id: objectId,
        type: type,
        transform: Transform(
          position: position,
          rotation: Vector3.zero,
          scale: const Vector3(1.0, 1.0, 1.0),
        ),
        anchorId: anchorId,
        placedAt: DateTime.now(),
      );

      // Add to collection
      _placedObjects.add(placedObject);

      // Notify listeners
      _objectUpdatesController.add(List.unmodifiable(_placedObjects));

      return objectId;
    } catch (e) {
      if (e is ARError) {
        rethrow;
      } else {
        final error = ARError.fromException(
          e is Exception ? e : Exception(e.toString()),
          context: 'Failed to place object',
        );
        _handleError(error);
        throw error;
      }
    }
  }

  @override
  Future<void> updateObjectTransform(
    String objectId,
    Transform transform,
  ) async {
    try {
      final objectIndex = _placedObjects.indexWhere(
        (obj) => obj.id == objectId,
      );
      if (objectIndex == -1) {
        final error = ARError.objectNotFound(
          details: 'Object with ID $objectId not found',
          metadata: {'object_id': objectId},
        );
        _handleError(error);
        throw error;
      }

      final currentObject = _placedObjects[objectIndex];

      // Validate the new transform
      if (!_isValidTransformValues(transform)) {
        final error = ARError.transformOutOfBounds(
          details: 'Transform values are outside acceptable limits',
          metadata: {
            'object_id': objectId,
            'transform': transform.toJson(),
            'limits': {'min_scale': _minScale, 'max_scale': _maxScale},
          },
        );
        _handleError(error);
        throw error;
      }

      if (!isValidTransform(objectId, transform)) {
        final error = ARError.invalidPlacement(
          details:
              'Transform would cause collision or place object outside boundaries',
          metadata: {'object_id': objectId, 'transform': transform.toJson()},
        );
        _handleError(error);
        throw error;
      }

      // Update the object
      final updatedObject = currentObject.updateTransform(transform);
      _placedObjects[objectIndex] = updatedObject;

      // Update anchor position if position changed
      if (currentObject.transform.position != transform.position) {
        await _anchorService.removeAnchor(currentObject.anchorId);
        final newAnchorId = await _anchorService.createAnchor(
          transform.position,
        );
        if (newAnchorId != null) {
          _placedObjects[objectIndex] = updatedObject.copyWith(
            anchorId: newAnchorId,
          );
        } else {
          final error = ARError.anchorCreationFailed(
            details: 'Failed to create new anchor for updated position',
            metadata: {
              'object_id': objectId,
              'new_position': transform.position.toJson(),
            },
          );
          _handleError(error);
          throw error;
        }
      }

      // Notify listeners
      _objectUpdatesController.add(List.unmodifiable(_placedObjects));
    } catch (e) {
      if (e is ARError) {
        rethrow;
      } else {
        final error = ARError.fromException(
          e is Exception ? e : Exception(e.toString()),
          context: 'Failed to update object transform',
        );
        _handleError(error);
        throw error;
      }
    }
  }

  @override
  Future<void> selectObject(String objectId) async {
    try {
      if (!_placedObjects.any((obj) => obj.id == objectId)) {
        final error = ARError.objectNotFound(
          details: 'Object with ID $objectId not found',
          metadata: {'object_id': objectId},
        );
        _handleError(error);
        throw error;
      }

      _selectedObjectId = objectId;
      _selectionUpdatesController.add(_selectedObjectId);
    } catch (e) {
      if (e is ARError) {
        rethrow;
      } else {
        final error = ARError.fromException(
          e is Exception ? e : Exception(e.toString()),
          context: 'Failed to select object',
        );
        _handleError(error);
        throw error;
      }
    }
  }

  @override
  Future<void> deselectObject() async {
    _selectedObjectId = null;
    _selectionUpdatesController.add(_selectedObjectId);
  }

  @override
  Future<void> deleteObject(String objectId) async {
    try {
      final objectIndex = _placedObjects.indexWhere(
        (obj) => obj.id == objectId,
      );
      if (objectIndex == -1) {
        final error = ARError.objectNotFound(
          details: 'Object with ID $objectId not found',
          metadata: {'object_id': objectId},
        );
        _handleError(error);
        throw error;
      }

      final objectToDelete = _placedObjects[objectIndex];

      // Remove anchor
      await _anchorService.removeAnchor(objectToDelete.anchorId);

      // Remove from collection
      _placedObjects.removeAt(objectIndex);

      // Deselect if this was the selected object
      if (_selectedObjectId == objectId) {
        _selectedObjectId = null;
        _selectionUpdatesController.add(_selectedObjectId);
      }

      // Notify listeners
      _objectUpdatesController.add(List.unmodifiable(_placedObjects));
    } catch (e) {
      if (e is ARError) {
        rethrow;
      } else {
        final error = ARError.fromException(
          e is Exception ? e : Exception(e.toString()),
          context: 'Failed to delete object',
        );
        _handleError(error);
        throw error;
      }
    }
  }

  @override
  Future<void> clearAllObjects() async {
    // Remove all anchors
    for (final object in _placedObjects) {
      await _anchorService.removeAnchor(object.anchorId);
    }

    // Clear collections
    _placedObjects.clear();
    _selectedObjectId = null;

    // Notify listeners
    _objectUpdatesController.add(List.unmodifiable(_placedObjects));
    _selectionUpdatesController.add(_selectedObjectId);
  }

  @override
  bool canPlaceObjectAt(BathroomItemType type, Vector3 position) {
    // Check if position is on a detected plane
    if (!_collisionService.isValidPlacement(type, position, _currentPlanes)) {
      return false;
    }

    // Check for collisions with existing objects
    final testTransform = Transform(
      position: position,
      rotation: Vector3.zero,
      scale: const Vector3(1.0, 1.0, 1.0),
    );

    return !_collisionService.checkCollisionAtTransform(type, testTransform);
  }

  @override
  List<PlacedObject> getCollidingObjects(
    BathroomItemType type,
    Vector3 position,
  ) {
    final testTransform = Transform(
      position: position,
      rotation: Vector3.zero,
      scale: const Vector3(1.0, 1.0, 1.0),
    );

    final collidingObjects = <PlacedObject>[];
    for (final object in _placedObjects) {
      if (_collisionService.checkObjectCollision(
        PlacedObject(
          id: 'test',
          type: type,
          transform: testTransform,
          anchorId: 'test',
          placedAt: DateTime.now(),
        ),
        object,
      )) {
        collidingObjects.add(object);
      }
    }

    return collidingObjects;
  }

  @override
  bool isValidTransform(String objectId, Transform transform) {
    // Get the object
    final object = getObject(objectId);
    if (object == null) return false;

    // Check plane boundaries
    if (!_collisionService.isValidPlacement(
      object.type,
      transform.position,
      _currentPlanes,
    )) {
      return false;
    }

    // Check collisions with other objects (excluding this one)
    return !_collisionService.checkCollisionAtTransform(
      object.type,
      transform,
      excludeObjectId: objectId,
    );
  }

  @override
  PlacedObject? getObject(String objectId) {
    try {
      return _placedObjects.firstWhere((obj) => obj.id == objectId);
    } catch (e) {
      return null;
    }
  }

  @override
  List<PlacedObject> getObjectsByType(BathroomItemType type) {
    return _placedObjects.where((obj) => obj.type == type).toList();
  }

  @override
  Future<bool> moveObject(String objectId, Vector3 newPosition) async {
    final object = getObject(objectId);
    if (object == null) return false;

    final newTransform = object.transform.copyWith(position: newPosition);

    if (!isValidTransform(objectId, newTransform)) {
      return false;
    }

    try {
      await updateObjectTransform(objectId, newTransform);
      return true;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<bool> scaleObject(String objectId, double scaleFactor) async {
    try {
      final object = getObject(objectId);
      if (object == null) {
        final error = ARError.objectNotFound(
          details: 'Object with ID $objectId not found',
          metadata: {'object_id': objectId},
        );
        _handleError(error);
        return false;
      }

      // Enforce reasonable scale limits
      if (scaleFactor < _minScale || scaleFactor > _maxScale) {
        final error = ARError.transformOutOfBounds(
          details:
              'Scale factor $scaleFactor is outside valid range ($_minScale - $_maxScale)',
          metadata: {
            'object_id': objectId,
            'scale_factor': scaleFactor,
            'min_scale': _minScale,
            'max_scale': _maxScale,
          },
        );
        _handleError(error);
        return false;
      }

      final newScale = Vector3(scaleFactor, scaleFactor, scaleFactor);
      final newTransform = object.transform.copyWith(scale: newScale);

      if (!isValidTransform(objectId, newTransform)) {
        final error = ARError.collisionDetected(
          details: 'Scaling would cause collision with other objects',
          metadata: {'object_id': objectId, 'scale_factor': scaleFactor},
        );
        _handleError(error);
        return false;
      }

      await updateObjectTransform(objectId, newTransform);
      return true;
    } catch (e) {
      if (e is ARError) {
        // Error already handled
        return false;
      } else {
        final error = ARError.fromException(
          e is Exception ? e : Exception(e.toString()),
          context: 'Failed to scale object',
        );
        _handleError(error);
        return false;
      }
    }
  }

  @override
  Future<bool> rotateObject(String objectId, double rotationDegrees) async {
    try {
      final object = getObject(objectId);
      if (object == null) {
        final error = ARError.objectNotFound(
          details: 'Object with ID $objectId not found',
          metadata: {'object_id': objectId},
        );
        _handleError(error);
        return false;
      }

      // Normalize rotation to 0-360 degrees
      final normalizedRotation = rotationDegrees % 360.0;
      final newRotation = Vector3(0, normalizedRotation, 0);
      final newTransform = object.transform.copyWith(rotation: newRotation);

      if (!isValidTransform(objectId, newTransform)) {
        final error = ARError.collisionDetected(
          details: 'Rotation would cause collision with other objects',
          metadata: {
            'object_id': objectId,
            'rotation_degrees': rotationDegrees,
          },
        );
        _handleError(error);
        return false;
      }

      await updateObjectTransform(objectId, newTransform);
      return true;
    } catch (e) {
      if (e is ARError) {
        // Error already handled
        return false;
      } else {
        final error = ARError.fromException(
          e is Exception ? e : Exception(e.toString()),
          context: 'Failed to rotate object',
        );
        _handleError(error);
        return false;
      }
    }
  }

  @override
  Map<String, dynamic> get memoryUsage {
    return {
      'object_count': objectCount,
      'max_objects': maxObjects,
      'memory_usage_percent': (objectCount / maxObjects * 100).round(),
      'estimated_memory_mb': objectCount * 0.5, // Rough estimate
    };
  }

  @override
  Future<List<ARError>> validateAndFixObjects() async {
    final errors = <ARError>[];
    final objectsToRemove = <String>[];

    for (final object in _placedObjects) {
      // Check if object is still on a valid plane
      if (!_collisionService.isValidPlacement(
        object.type,
        object.transform.position,
        _currentPlanes,
      )) {
        errors.add(
          ARError.invalidPlacement(
            details: 'Object ${object.id} is no longer on a valid surface',
            metadata: {'object_id': object.id},
          ),
        );
        objectsToRemove.add(object.id);
      }

      // Check transform bounds
      if (!_isValidTransformValues(object.transform)) {
        errors.add(
          ARError.transformOutOfBounds(
            details: 'Object ${object.id} has invalid transform values',
            metadata: {'object_id': object.id},
          ),
        );
        // Try to fix by clamping values
        final fixedTransform = _clampTransform(object.transform);
        try {
          await updateObjectTransform(object.id, fixedTransform);
        } catch (e) {
          objectsToRemove.add(object.id);
        }
      }
    }

    // Remove invalid objects
    for (final objectId in objectsToRemove) {
      try {
        await deleteObject(objectId);
      } catch (e) {
        // Ignore errors during cleanup
      }
    }

    return errors;
  }

  @override
  List<Vector3> getSuggestedPlacements(BathroomItemType type) {
    final suggestions = <Vector3>[];

    for (final plane in _currentPlanes) {
      if (plane.type == PlaneType.horizontal) {
        // Suggest positions on horizontal planes (floors)
        final center = plane.center;
        final suggestionsOnPlane = [
          center,
          Vector3(center.x + 0.5, center.y, center.z),
          Vector3(center.x - 0.5, center.y, center.z),
          Vector3(center.x, center.y, center.z + 0.5),
          Vector3(center.x, center.y, center.z - 0.5),
        ];

        for (final pos in suggestionsOnPlane) {
          if (canPlaceObjectAt(type, pos)) {
            suggestions.add(pos);
          }
        }
      }
    }

    return suggestions.take(5).toList(); // Return up to 5 suggestions
  }

  /// Generate unique object ID
  String _generateObjectId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = math.Random().nextInt(1000);
    return 'obj_${timestamp}_$random';
  }

  /// Handle object management errors
  void _handleError(ARError error) {
    debugPrint('Object Management Error [${error.type}]: ${error.message}');
    if (error.details != null) {
      debugPrint('Details: ${error.details}');
    }

    // Emit error to stream
    if (!_errorController.isClosed) {
      _errorController.add(error);
    }
  }

  /// Validate transform values are within acceptable bounds
  bool _isValidTransformValues(Transform transform) {
    // Check scale bounds
    if (transform.scale.x < _minScale ||
        transform.scale.x > _maxScale ||
        transform.scale.y < _minScale ||
        transform.scale.y > _maxScale ||
        transform.scale.z < _minScale ||
        transform.scale.z > _maxScale) {
      return false;
    }

    // Check position bounds (basic sanity check)
    if (transform.position.magnitude > 100.0) {
      return false; // Position too far from origin
    }

    return true;
  }

  /// Clamp transform values to valid bounds
  Transform _clampTransform(Transform transform) {
    final clampedScale = Vector3(
      transform.scale.x.clamp(_minScale, _maxScale),
      transform.scale.y.clamp(_minScale, _maxScale),
      transform.scale.z.clamp(_minScale, _maxScale),
    );

    return transform.copyWith(scale: clampedScale);
  }

  /// Dispose of resources
  void dispose() {
    _planesSubscription?.cancel();
    _objectUpdatesController.close();
    _selectionUpdatesController.close();
    _errorController.close();
  }
}
