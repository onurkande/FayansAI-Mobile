import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';
import 'package:device_info_plus/device_info_plus.dart';

import '../models/ar_models.dart';
import 'ar_services.dart';

/// Concrete implementation of ARSessionService using ar_flutter_plugin
/// This is a foundational implementation that provides the core AR session management
/// functionality. The actual AR plugin integration will be added in the UI layer.
class ARSessionServiceImpl implements ARSessionService {
  // AR Plugin managers (to be initialized from AR view widget)
  dynamic _arSessionManager;
  dynamic _arObjectManager;
  dynamic _arAnchorManager;
  dynamic _arLocationManager;

  // Plane detection service
  late final PlaneDetectionServiceImpl _planeDetectionService;

  // State management
  ARSessionState _currentState = ARSessionState.uninitialized;
  final StreamController<ARSessionState> _stateController =
      StreamController<ARSessionState>.broadcast();
  final StreamController<List<DetectedPlane>> _planesController =
      StreamController<List<DetectedPlane>>.broadcast();
  final StreamController<ARError> _errorController =
      StreamController<ARError>.broadcast();

  // Error handling
  ARError? _lastError;
  int _errorCount = 0;
  DateTime? _lastErrorTime;
  Timer? _errorRecoveryTimer;

  // Session lifecycle management
  bool _isBackgrounded = false;
  bool _trackingLost = false;
  DateTime? _lastTrackingLossTime;
  int _trackingLossCount = 0;
  Timer? _trackingRecoveryTimer;

  // Detected planes storage (legacy - now handled by plane detection service)
  final List<DetectedPlane> _detectedPlanes = [];
  final Map<String, String> _anchors = {}; // anchorId -> nodeId mapping

  /// Constructor
  ARSessionServiceImpl() {
    _planeDetectionService = PlaneDetectionServiceImpl();
  }

  @override
  ARSessionState get currentState => _currentState;

  @override
  Stream<ARSessionState> get sessionState => _stateController.stream;

  @override
  Stream<List<DetectedPlane>> get detectedPlanes => _planeDetectionService
      .horizontalPlanes
      .asyncMap((horizontalPlanes) async {
        final verticalPlanes =
            await _planeDetectionService.verticalPlanes.first;
        return [...horizontalPlanes, ...verticalPlanes];
      });

  @override
  Stream<ARError> get errors => _errorController.stream;

  @override
  ARError? get lastError => _lastError;

  @override
  bool get canRecover => _lastError?.isRecoverable ?? false;

  @override
  Map<String, dynamic> get systemHealth => {
    'state': _currentState.toString(),
    'error_count': _errorCount,
    'tracking_loss_count': _trackingLossCount,
    'is_backgrounded': _isBackgrounded,
    'tracking_lost': _trackingLost,
    'last_error': _lastError?.toJson(),
    'plane_count': _planeDetectionService.allPlanes.length,
    'scan_coverage': _planeDetectionService.scanCoverage,
  };

  @override
  Future<bool> recoverFromError() async {
    if (_lastError == null || !canRecover) {
      return false;
    }

    try {
      debugPrint('Attempting to recover from error: ${_lastError?.type}');

      switch (_lastError?.type) {
        case ARErrorType.trackingLost:
        case ARErrorType.trackingLimitedMotion:
        case ARErrorType.trackingLimitedFeatures:
          _startTrackingRecovery();
          return true;

        case ARErrorType.sessionInterrupted:
          return await restartSession();

        case ARErrorType.invalidPlacement:
        case ARErrorType.transformOutOfBounds:
        case ARErrorType.collisionDetected:
          _clearError();
          return true;

        default:
          return false;
      }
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
      _currentState = ARSessionState.uninitialized;
      _stateController.add(_currentState);

      // Wait a moment for cleanup
      await Future.delayed(const Duration(milliseconds: 500));

      // Initialize again
      return await initialize();
    } catch (e) {
      debugPrint('Error restarting session: $e');
      _handleError(
        ARError.fromException(
          e is Exception ? e : Exception(e.toString()),
          context: 'Failed to restart AR session',
        ),
      );
      return false;
    }
  }

  /// Handle and broadcast errors
  void _handleError(ARError error) {
    _lastError = error;
    _lastErrorTime = DateTime.now();
    _errorCount++;

    debugPrint('AR Error: ${error.type} - ${error.message}');

    if (!_errorController.isClosed) {
      _errorController.add(error);
    }
  }

  /// Clear current error state
  void _clearError() {
    _lastError = null;
  }

  /// Check system resources availability
  Future<bool> _checkSystemResources() async {
    // In a real implementation, this would check:
    // - Available memory
    // - Battery level
    // - Device temperature
    // - Storage space
    // For now, return true
    return true;
  }

  @override
  double get scanCoverage => _planeDetectionService.scanCoverage;

  @override
  bool get isScanComplete => _planeDetectionService.isScanComplete;

  @override
  Future<bool> get isARSupported async {
    try {
      if (Platform.isAndroid) {
        // Check if ARCore is supported
        final deviceInfo = DeviceInfoPlugin();
        final androidInfo = await deviceInfo.androidInfo;

        // Check minimum Android version (API 24+)
        if (androidInfo.version.sdkInt < 24) {
          _handleError(
            ARError(
              type: ARErrorType.deviceNotSupported,
              message: 'Android version too old for ARCore',
              details: 'ARCore requires Android 7.0 (API level 24) or higher',
              timestamp: DateTime.now(),
              metadata: {'sdk_version': androidInfo.version.sdkInt},
            ),
          );
          return false;
        }

        // In a real implementation, this would check ARCore availability
        // For now, assume supported if device meets minimum requirements
        return true;
      } else if (Platform.isIOS) {
        // Check if ARKit is supported
        final deviceInfo = DeviceInfoPlugin();
        final iosInfo = await deviceInfo.iosInfo;

        // ARKit requires iOS 11.0+
        final version = iosInfo.systemVersion.split('.').first;
        final majorVersion = int.tryParse(version) ?? 0;

        if (majorVersion < 11) {
          _handleError(
            ARError(
              type: ARErrorType.deviceNotSupported,
              message: 'iOS version too old for ARKit',
              details: 'ARKit requires iOS 11.0 or higher',
              timestamp: DateTime.now(),
              metadata: {'ios_version': iosInfo.systemVersion},
            ),
          );
          return false;
        }

        return true;
      }

      _handleError(
        ARError(
          type: ARErrorType.arNotSupported,
          message: 'AR not supported on this platform',
          details: 'AR is only supported on Android and iOS devices',
          timestamp: DateTime.now(),
        ),
      );
      return false;
    } catch (e) {
      _handleError(
        ARError.fromException(
          e is Exception ? e : Exception(e.toString()),
          context: 'Error checking AR support',
        ),
      );
      return false;
    }
  }

  @override
  Future<bool> get hasCameraPermission async {
    try {
      final status = await Permission.camera.status;
      return status.isGranted;
    } catch (e) {
      _handleError(
        ARError.fromException(
          e is Exception ? e : Exception(e.toString()),
          context: 'Error checking camera permission',
        ),
      );
      return false;
    }
  }

  @override
  Future<bool> requestCameraPermission() async {
    try {
      final status = await Permission.camera.request();

      if (status.isGranted) {
        return true;
      } else if (status.isDenied) {
        _handleError(
          ARError.cameraPermissionDenied(
            details: 'Camera permission was denied by user',
          ),
        );
        return false;
      } else if (status.isPermanentlyDenied) {
        _handleError(
          ARError(
            type: ARErrorType.cameraPermissionRestricted,
            message: 'Camera permission permanently denied',
            details: 'Please enable camera permission in device settings',
            timestamp: DateTime.now(),
          ),
        );
        return false;
      } else {
        _handleError(
          ARError(
            type: ARErrorType.cameraUnavailable,
            message: 'Camera is not available',
            details: 'Camera may be in use by another app',
            timestamp: DateTime.now(),
          ),
        );
        return false;
      }
    } catch (e) {
      _handleError(
        ARError.fromException(
          e is Exception ? e : Exception(e.toString()),
          context: 'Error requesting camera permission',
        ),
      );
      return false;
    }
  }

  @override
  Future<bool> initialize() async {
    try {
      _updateState(ARSessionState.initializing);
      _clearError(); // Clear any previous errors

      // Check AR support
      if (!await isARSupported) {
        _updateState(ARSessionState.error);
        return false;
      }

      // Check camera permissions
      if (!await hasCameraPermission) {
        final granted = await requestCameraPermission();
        if (!granted) {
          _updateState(ARSessionState.error);
          return false;
        }
      }

      // Check system resources
      if (!await _checkSystemResources()) {
        _updateState(ARSessionState.error);
        return false;
      }

      _updateState(ARSessionState.ready);
      return true;
    } catch (e) {
      _handleError(
        ARError.fromException(
          e is Exception ? e : Exception(e.toString()),
          context: 'AR session initialization failed',
        ),
      );
      _updateState(ARSessionState.error);
      return false;
    }
  }

  @override
  Future<void> startPlaneDetection() async {
    try {
      if (_currentState != ARSessionState.ready &&
          _currentState != ARSessionState.paused) {
        throw StateError(
          'AR session must be ready to start plane detection. Current state: $_currentState',
        );
      }

      // Clear any previous tracking errors
      if (_lastError?.type == ARErrorType.trackingLost) {
        _clearError();
      }

      // This will be implemented with actual AR plugin initialization
      // For now, simulate plane detection startup
      debugPrint('Starting AR plane detection...');

      // Simulate some initial plane detection after a delay
      Timer(const Duration(seconds: 2), () {
        if (_currentState == ARSessionState.tracking) {
          _simulateInitialPlaneDetection();
        }
      });

      _updateState(ARSessionState.tracking);
    } catch (e) {
      _handleError(
        ARError.fromException(
          e is Exception ? e : Exception(e.toString()),
          context: 'Failed to start plane detection',
        ),
      );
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

      // Cancel any ongoing recovery timers
      _trackingRecoveryTimer?.cancel();
      _trackingRecoveryTimer = null;
      _errorRecoveryTimer?.cancel();
      _errorRecoveryTimer = null;

      // This will be implemented with actual AR plugin API
      debugPrint('Pausing AR session...');
      _updateState(ARSessionState.paused);
    } catch (e) {
      _handleError(
        ARError.fromException(
          e is Exception ? e : Exception(e.toString()),
          context: 'Failed to pause AR session',
        ),
      );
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

      // Check if system resources are still available
      if (!await _checkSystemResources()) {
        _updateState(ARSessionState.error);
        return;
      }

      // This will be implemented with actual AR plugin API
      debugPrint('Resuming AR session...');

      // If we had tracking loss before backgrounding, start recovery
      if (_trackingLost) {
        _startTrackingRecovery();
      } else {
        _updateState(ARSessionState.tracking);
      }
    } catch (e) {
      _handleError(
        ARError.fromException(
          e is Exception ? e : Exception(e.toString()),
          context: 'Failed to resume AR session',
        ),
      );
      _updateState(ARSessionState.error);
    }
  }

  @override
  Future<void> dispose() async {
    try {
      // Cancel any ongoing timers
      _trackingRecoveryTimer?.cancel();
      _trackingRecoveryTimer = null;
      _errorRecoveryTimer?.cancel();
      _errorRecoveryTimer = null;

      // Clean up all anchors
      await _clearAllAnchors();

      // Dispose plane detection service
      await _planeDetectionService.dispose();

      // This will be implemented with actual AR plugin disposal
      debugPrint('Disposing AR session...');

      // Clear state first
      _detectedPlanes.clear();
      _anchors.clear();
      _isBackgrounded = false;
      _trackingLost = false;
      _lastTrackingLossTime = null;
      _trackingLossCount = 0;
      _lastError = null;
      _lastErrorTime = null;
      _errorCount = 0;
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

      // This will be implemented with actual AR plugin hit testing
      // For now, simulate a hit test result on the primary floor plane
      final floorPlane = _planeDetectionService.primaryFloorPlane;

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

      // This will be implemented with actual AR plugin anchor creation
      // For now, just store the anchor ID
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

      // This will be implemented with actual AR plugin anchor removal
      _anchors.remove(anchorId);
      debugPrint('Removed anchor $anchorId');
    } catch (e) {
      debugPrint('Error removing anchor: $e');
    }
  }

  @override
  void handleOrientationChange() {
    // Handle device orientation changes
    debugPrint('Handling orientation change');

    if (_currentState == ARSessionState.tracking) {
      // Temporarily pause tracking during orientation change
      debugPrint('Pausing tracking for orientation change');

      // In a real implementation, this would coordinate with the AR plugin
      // to handle the orientation change gracefully

      // Simulate brief pause and resume
      Timer(const Duration(milliseconds: 500), () {
        if (_currentState == ARSessionState.tracking && !_isBackgrounded) {
          debugPrint('Resuming tracking after orientation change');
          // The AR plugin would handle the actual orientation adjustment
        }
      });
    }
  }

  @override
  void handleTrackingLoss() {
    // Handle tracking loss scenarios
    debugPrint('Handling tracking loss - attempting recovery');

    _trackingLost = true;
    _lastTrackingLossTime = DateTime.now();
    _trackingLossCount++;

    // Create tracking loss error
    _handleError(
      ARError.trackingLost(
        details: 'Tracking lost (attempt $_trackingLossCount)',
        metadata: {
          'tracking_loss_count': _trackingLossCount,
          'last_loss_time': _lastTrackingLossTime?.toIso8601String(),
        },
      ),
    );

    if (_currentState == ARSessionState.tracking) {
      debugPrint('AR tracking lost (count: $_trackingLossCount)');

      // Start recovery process
      _startTrackingRecovery();
    }
  }

  // Initialize AR managers (called from AR view widget)
  void initializeManagers({
    required dynamic arSessionManager,
    required dynamic arObjectManager,
    required dynamic arAnchorManager,
    required dynamic arLocationManager,
  }) {
    _arSessionManager = arSessionManager;
    _arObjectManager = arObjectManager;
    _arAnchorManager = arAnchorManager;
    _arLocationManager = arLocationManager;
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

    // Update plane detection service
    _planeDetectionService.updateDetectedPlanes([floorPlane, wallPlane]);

    // Notify listeners
    _planesController.add(List.from(_detectedPlanes));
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

  /// Start tracking recovery process
  void _startTrackingRecovery() {
    debugPrint('Starting tracking recovery process...');

    // Cancel any existing recovery timer
    _trackingRecoveryTimer?.cancel();

    // Set up recovery timer with exponential backoff
    final recoveryDelay = Duration(
      milliseconds: math.min(
        1000 * math.pow(2, _trackingLossCount - 1).toInt(),
        10000,
      ),
    );

    debugPrint(
      'Attempting tracking recovery in ${recoveryDelay.inMilliseconds}ms',
    );

    _trackingRecoveryTimer = Timer(recoveryDelay, () {
      _attemptTrackingRecovery();
    });
  }

  /// Attempt to recover tracking
  void _attemptTrackingRecovery() {
    if (_isBackgrounded || _currentState != ARSessionState.tracking) {
      debugPrint('Skipping tracking recovery - session not active');
      return;
    }

    debugPrint('Attempting to recover AR tracking...');

    // In a real implementation, this would:
    // 1. Check if the AR session is still valid
    // 2. Attempt to relocalize using saved map data
    // 3. Reset tracking if necessary
    // 4. Restore anchors and objects

    // For now, simulate recovery success/failure
    final recoverySuccess =
        _trackingLossCount <= 3; // Allow up to 3 recovery attempts

    if (recoverySuccess) {
      debugPrint('Tracking recovery successful');
      _trackingLost = false;
      _trackingLossCount = 0;
      _lastTrackingLossTime = null;
      _trackingRecoveryTimer = null;

      // Tracking is restored, continue normal operation
      // The AR plugin would handle the actual recovery
    } else {
      debugPrint('Tracking recovery failed, will retry...');

      if (_trackingLossCount >= 5) {
        // Too many failures, give up and go to error state
        debugPrint('Too many tracking recovery failures, entering error state');
        _updateState(ARSessionState.error);
        _trackingRecoveryTimer = null;
      } else {
        // Try again with longer delay
        _startTrackingRecovery();
      }
    }
  }

  /// Enhanced state update with validation
  void _updateState(ARSessionState newState) {
    if (_currentState == newState) return;

    // Validate state transitions
    if (!_isValidStateTransition(_currentState, newState)) {
      debugPrint('Invalid state transition from $_currentState to $newState');
      return;
    }

    final oldState = _currentState;
    _currentState = newState;

    debugPrint('AR session state changed: $oldState -> $newState');

    // Notify listeners if stream is still open
    if (!_stateController.isClosed) {
      _stateController.add(newState);
    }

    // Handle state-specific logic
    _handleStateChange(oldState, newState);
  }

  /// Validate state transitions
  bool _isValidStateTransition(ARSessionState from, ARSessionState to) {
    // Define valid state transitions
    switch (from) {
      case ARSessionState.uninitialized:
        return to == ARSessionState.initializing || to == ARSessionState.error;

      case ARSessionState.initializing:
        return to == ARSessionState.ready || to == ARSessionState.error;

      case ARSessionState.ready:
        return to == ARSessionState.tracking ||
            to == ARSessionState.paused ||
            to == ARSessionState.error ||
            to == ARSessionState.uninitialized;

      case ARSessionState.tracking:
        return to == ARSessionState.paused ||
            to == ARSessionState.error ||
            to == ARSessionState.uninitialized;

      case ARSessionState.paused:
        return to == ARSessionState.tracking ||
            to == ARSessionState.error ||
            to == ARSessionState.uninitialized;

      case ARSessionState.error:
        return to == ARSessionState.uninitialized ||
            to == ARSessionState.initializing;
    }
  }

  /// Handle state change side effects
  void _handleStateChange(ARSessionState from, ARSessionState to) {
    switch (to) {
      case ARSessionState.error:
        // Cancel any ongoing operations
        _trackingRecoveryTimer?.cancel();
        _trackingRecoveryTimer = null;
        break;

      case ARSessionState.uninitialized:
        // Reset all state
        _trackingLost = false;
        _trackingLossCount = 0;
        _lastTrackingLossTime = null;
        _isBackgrounded = false;
        break;

      case ARSessionState.tracking:
        // Reset tracking loss state when successfully tracking
        if (_trackingLost) {
          _trackingLost = false;
          _trackingLossCount = 0;
          _lastTrackingLossTime = null;
        }
        break;

      default:
        break;
    }
  }
}
