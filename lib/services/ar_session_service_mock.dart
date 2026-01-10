import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';

import '../models/ar_models.dart';
import 'ar_services.dart';

/// Mock implementation of ARSessionService for testing
/// This provides the same interface as the real implementation but without
/// platform-specific dependencies that might not work in test environment
class ARSessionServiceMock implements ARSessionService {
  // State management
  ARSessionState _currentState = ARSessionState.uninitialized;
  final StreamController<ARSessionState> _stateController =
      StreamController<ARSessionState>.broadcast();
  final StreamController<List<DetectedPlane>> _planesController =
      StreamController<List<DetectedPlane>>.broadcast();
  final StreamController<ARError> _errorController =
      StreamController<ARError>.broadcast();

  // Error tracking
  ARError? _lastError;

  // Timer management for cleanup
  final List<Timer> _activeTimers = [];

  // Session lifecycle management
  bool _isBackgrounded = false;

  // Detected planes storage
  final List<DetectedPlane> _detectedPlanes = [];
  final Map<String, String> _anchors = {}; // anchorId -> nodeId mapping

  // Scan coverage tracking
  double _scanCoverage = 0.0;
  static const double _minimumScanCoverage = 0.7; // 70% coverage required
  static const double _minimumFloorArea = 2.0; // 2 square meters minimum

  /// Constructor
  ARSessionServiceMock();

  @override
  ARSessionState get currentState => _currentState;

  @override
  Stream<ARSessionState> get sessionState => _stateController.stream;

  @override
  Stream<List<DetectedPlane>> get detectedPlanes => _planesController.stream;

  @override
  Stream<ARError> get errors => _errorController.stream;

  @override
  ARError? get lastError => _lastError;

  @override
  bool get canRecover => _lastError?.isRecoverable ?? false;

  @override
  Map<String, dynamic> get systemHealth => {
    'session_state': _currentState.toString(),
    'state': _currentState.toString(),
    'planes_detected': _detectedPlanes.length,
    'plane_count': _detectedPlanes.length,
    'tracking_quality': _currentState == ARSessionState.tracking
        ? 'good'
        : 'none',
    'scan_coverage': _scanCoverage,
    'anchors_active': _anchors.length,
    'is_backgrounded': _isBackgrounded,
    'last_error': _lastError?.type.toString(),
  };

  @override
  double get scanCoverage => _scanCoverage;

  @override
  bool get isScanComplete =>
      _scanCoverage >= _minimumScanCoverage &&
      _detectedPlanes
              .where((plane) => plane.type == PlaneType.horizontal)
              .fold(0.0, (sum, plane) => sum + plane.area) >=
          _minimumFloorArea;

  /// Whether the session is currently backgrounded
  bool get isBackgrounded => _isBackgrounded;

  /// Get current detected planes (for testing)
  List<DetectedPlane> get currentPlanes => List.from(_detectedPlanes);

  @override
  Future<bool> get isARSupported async {
    // Mock always returns true for testing
    return true;
  }

  @override
  Future<bool> get hasCameraPermission async {
    // Mock always returns true for testing
    return true;
  }

  @override
  Future<bool> requestCameraPermission() async {
    // Mock always returns true for testing
    return true;
  }

  @override
  Future<bool> initialize() async {
    try {
      // If streams are closed, we can't reinitialize
      if (_stateController.isClosed) {
        return false;
      }

      _updateState(ARSessionState.initializing);

      // Mock initialization always succeeds
      _updateState(ARSessionState.ready);
      return true;
    } catch (e) {
      debugPrint('Error initializing AR session: $e');
      if (!_stateController.isClosed) {
        _updateState(ARSessionState.error);
      }
      return false;
    }
  }

  @override
  Future<void> startPlaneDetection() async {
    try {
      if (_currentState != ARSessionState.ready &&
          _currentState != ARSessionState.paused) {
        throw StateError('AR session must be ready to start plane detection');
      }

      // Simulate plane detection startup
      debugPrint('Starting AR plane detection...');

      // Simulate some initial plane detection after a delay
      final timer = Timer(const Duration(milliseconds: 100), () {
        if (!_stateController.isClosed && !_planesController.isClosed) {
          _simulateInitialPlaneDetection();
        }
      });
      _activeTimers.add(timer);

      _updateState(ARSessionState.tracking);
    } catch (e) {
      debugPrint('Error starting plane detection: $e');
      _updateState(ARSessionState.error);
      rethrow;
    }
  }

  @override
  Future<void> pauseSession() async {
    try {
      if (_currentState != ARSessionState.tracking &&
          _currentState != ARSessionState.ready) {
        debugPrint('Cannot pause session from state: $_currentState');
        return;
      }

      _isBackgrounded = true;
      debugPrint('Pausing AR session...');
      _updateState(ARSessionState.paused);
    } catch (e) {
      debugPrint('Error pausing AR session: $e');
      _updateState(ARSessionState.error);
    }
  }

  @override
  Future<void> resumeSession() async {
    try {
      if (_currentState != ARSessionState.paused) {
        debugPrint('Cannot resume session from state: $_currentState');
        return;
      }

      _isBackgrounded = false;
      debugPrint('Resuming AR session...');
      _updateState(ARSessionState.tracking);
    } catch (e) {
      debugPrint('Error resuming AR session: $e');
      _updateState(ARSessionState.error);
    }
  }

  @override
  Future<void> dispose() async {
    try {
      // Cancel all active timers first to prevent callbacks after disposal
      for (final timer in _activeTimers) {
        timer.cancel();
      }
      _activeTimers.clear();

      // Clean up all anchors
      await _clearAllAnchors();

      debugPrint('Disposing AR session...');

      // Clear state first
      _detectedPlanes.clear();
      _anchors.clear();
      _scanCoverage = 0.0;
      _currentState = ARSessionState.uninitialized;

      // Close streams last
      if (!_stateController.isClosed) {
        await _stateController.close();
      }
      if (!_planesController.isClosed) {
        await _planesController.close();
      }
      if (!_errorController.isClosed) {
        await _errorController.close();
      }
    } catch (e) {
      debugPrint('Error disposing AR session: $e');
    }
  }

  @override
  Future<Vector3?> hitTest(double screenX, double screenY) async {
    try {
      if (_currentState != ARSessionState.tracking) {
        return null;
      }

      // Simulate a hit test result on the primary floor plane
      final floorPlane = _detectedPlanes
          .where((plane) => plane.type == PlaneType.horizontal)
          .firstOrNull;

      if (floorPlane != null) {
        // Return a position on the floor plane
        return Vector3(
          floorPlane.center.x + (math.Random().nextDouble() - 0.5) * 2,
          floorPlane.center.y,
          floorPlane.center.z + (math.Random().nextDouble() - 0.5) * 2,
        );
      }

      return null;
    } catch (e) {
      debugPrint('Error performing hit test: $e');
      return null;
    }
  }

  @override
  Future<String?> createAnchor(Vector3 worldPosition) async {
    try {
      if (_currentState != ARSessionState.tracking) {
        return null;
      }

      // Create anchor at the specified world position
      final anchorId = DateTime.now().millisecondsSinceEpoch.toString();

      // Just store the anchor ID
      _anchors[anchorId] = 'node_$anchorId';

      debugPrint('Created anchor $anchorId at position $worldPosition');
      return anchorId;
    } catch (e) {
      debugPrint('Error creating anchor: $e');
      return null;
    }
  }

  @override
  Future<void> removeAnchor(String anchorId) async {
    try {
      if (!_anchors.containsKey(anchorId)) {
        return;
      }

      _anchors.remove(anchorId);
      debugPrint('Removed anchor $anchorId');
    } catch (e) {
      debugPrint('Error removing anchor: $e');
    }
  }

  @override
  void handleOrientationChange() {
    debugPrint('Handling orientation change');
  }

  @override
  void handleTrackingLoss() {
    debugPrint('Handling tracking loss - attempting recovery');

    if (_currentState == ARSessionState.tracking) {
      debugPrint('AR tracking temporarily lost');
      _lastError = ARError.trackingLost(
        details: 'Tracking lost in mock session',
      );
      _handleError(_lastError!);
    }
  }

  @override
  Future<bool> recoverFromError() async {
    try {
      if (_lastError == null || !_lastError!.isRecoverable) {
        return false;
      }

      debugPrint('Attempting to recover from error: ${_lastError!.type}');

      // Simulate recovery process
      await Future.delayed(const Duration(milliseconds: 500));

      // Clear error and restore tracking state
      _lastError = null;
      _updateState(ARSessionState.tracking);

      return true;
    } catch (e) {
      debugPrint('Error during recovery: $e');
      return false;
    }
  }

  @override
  Future<bool> restartSession() async {
    try {
      debugPrint('Restarting AR session...');

      // Dispose current session
      await dispose();

      // Reinitialize
      return await initialize();
    } catch (e) {
      debugPrint('Error restarting session: $e');
      return false;
    }
  }

  // Private helper methods
  void _updateState(ARSessionState newState) {
    if (_currentState != newState && !_stateController.isClosed) {
      _currentState = newState;
      _stateController.add(newState);
    }
  }

  void _handleError(ARError error) {
    _lastError = error;
    if (!_errorController.isClosed) {
      _errorController.add(error);
    }
  }

  void _simulateInitialPlaneDetection() {
    // Simulate detection of a floor plane for testing purposes
    final floorPlane = DetectedPlane(
      id: 'floor_plane_1',
      type: PlaneType.horizontal,
      vertices: [
        const Vector3(-2.0, 0.0, -2.0),
        const Vector3(2.0, 0.0, -2.0),
        const Vector3(2.0, 0.0, 2.0),
        const Vector3(-2.0, 0.0, 2.0),
      ],
      center: const Vector3(0.0, 0.0, 0.0),
      normal: const Vector3(0.0, 1.0, 0.0),
      area: 16.0, // 4x4 meters
      detectedAt: DateTime.now(),
    );

    // Simulate detection of a wall plane
    final wallPlane = DetectedPlane(
      id: 'wall_plane_1',
      type: PlaneType.vertical,
      vertices: [
        const Vector3(-2.0, 0.0, 2.0),
        const Vector3(2.0, 0.0, 2.0),
        const Vector3(2.0, 2.5, 2.0),
        const Vector3(-2.0, 2.5, 2.0),
      ],
      center: const Vector3(0.0, 1.25, 2.0),
      normal: const Vector3(0.0, 0.0, -1.0),
      area: 10.0, // 4x2.5 meters
      detectedAt: DateTime.now(),
    );

    _detectedPlanes.clear();
    _detectedPlanes.addAll([floorPlane, wallPlane]);

    // Update scan coverage
    _updateScanCoverage();

    // Notify listeners if streams are still open
    if (!_planesController.isClosed) {
      _planesController.add(List.from(_detectedPlanes));
    }
  }

  void _updateScanCoverage() {
    // Calculate scan coverage based on detected planes
    final horizontalArea = _detectedPlanes
        .where((plane) => plane.type == PlaneType.horizontal)
        .fold(0.0, (sum, plane) => sum + plane.area);

    // Simple coverage calculation - can be made more sophisticated
    _scanCoverage = (horizontalArea / 10.0).clamp(
      0.0,
      1.0,
    ); // Assume 10 sq meters is 100%
  }

  Future<void> _clearAllAnchors() async {
    try {
      for (final anchorId in _anchors.keys.toList()) {
        await removeAnchor(anchorId);
      }
      _anchors.clear();
    } catch (e) {
      debugPrint('Error clearing anchors: $e');
    }
  }
}
