import 'dart:async';
import 'package:flutter/foundation.dart';

/// Service for managing AR initialization loading states and progress
class ARLoadingService {
  static final ARLoadingService _instance = ARLoadingService._internal();

  factory ARLoadingService() => _instance;

  ARLoadingService._internal();

  // Loading state management
  final StreamController<ARLoadingState> _loadingStateController =
      StreamController<ARLoadingState>.broadcast();
  final StreamController<double> _progressController =
      StreamController<double>.broadcast();
  final StreamController<String> _statusMessageController =
      StreamController<String>.broadcast();

  ARLoadingState _currentState = ARLoadingState.idle;
  double _currentProgress = 0.0;
  String _currentStatusMessage = '';
  Timer? _progressTimer;
  DateTime? _loadingStartTime;

  /// Stream of loading state changes
  Stream<ARLoadingState> get loadingState => _loadingStateController.stream;

  /// Stream of loading progress (0.0 to 1.0)
  Stream<double> get progress => _progressController.stream;

  /// Stream of status message updates
  Stream<String> get statusMessage => _statusMessageController.stream;

  /// Current loading state
  ARLoadingState get currentState => _currentState;

  /// Current progress value
  double get currentProgress => _currentProgress;

  /// Current status message
  String get currentStatusMessage => _currentStatusMessage;

  /// Check if currently loading
  bool get isLoading => _currentState == ARLoadingState.loading;

  /// Get loading duration
  Duration? get loadingDuration {
    if (_loadingStartTime == null) return null;
    return DateTime.now().difference(_loadingStartTime!);
  }

  /// Start AR initialization loading sequence
  Future<void> startARInitialization() async {
    if (_currentState == ARLoadingState.loading) {
      debugPrint('AR initialization already in progress');
      return;
    }

    _loadingStartTime = DateTime.now();
    _updateState(ARLoadingState.loading);
    _updateProgress(0.0);
    _updateStatusMessage('Initializing AR system...');

    debugPrint('Started AR initialization loading sequence');

    // Simulate AR initialization steps with realistic timing
    await _performInitializationSteps();
  }

  /// Perform AR initialization steps with progress updates
  Future<void> _performInitializationSteps() async {
    try {
      // Step 1: Check AR support (10%)
      _updateStatusMessage('Checking AR support...');
      await _simulateStep(0.1, 500);

      // Step 2: Request permissions (20%)
      _updateStatusMessage('Requesting camera permissions...');
      await _simulateStep(0.2, 800);

      // Step 3: Initialize AR session (40%)
      _updateStatusMessage('Initializing AR session...');
      await _simulateStep(0.4, 1200);

      // Step 4: Configure plane detection (60%)
      _updateStatusMessage('Configuring plane detection...');
      await _simulateStep(0.6, 1000);

      // Step 5: Start tracking (80%)
      _updateStatusMessage('Starting AR tracking...');
      await _simulateStep(0.8, 800);

      // Step 6: Finalize setup (100%)
      _updateStatusMessage('Finalizing AR setup...');
      await _simulateStep(1.0, 600);

      // Complete successfully
      _updateStatusMessage('AR initialization complete');
      _updateState(ARLoadingState.completed);

      final duration = loadingDuration;
      debugPrint(
        'AR initialization completed in ${duration?.inMilliseconds}ms',
      );
    } catch (e) {
      _updateStatusMessage('AR initialization failed: $e');
      _updateState(ARLoadingState.error);
      debugPrint('AR initialization failed: $e');
    }
  }

  /// Simulate an initialization step with progress update
  Future<void> _simulateStep(double targetProgress, int durationMs) async {
    final startProgress = _currentProgress;
    final progressDelta = targetProgress - startProgress;
    final stepDuration = Duration(milliseconds: durationMs);
    const updateInterval = Duration(milliseconds: 50);

    final totalUpdates = durationMs ~/ updateInterval.inMilliseconds;
    final progressIncrement = progressDelta / totalUpdates;

    for (int i = 0; i < totalUpdates; i++) {
      await Future.delayed(updateInterval);
      _updateProgress(startProgress + (progressIncrement * (i + 1)));
    }

    // Ensure we reach the exact target progress
    _updateProgress(targetProgress);
  }

  /// Start scanning initialization
  Future<void> startScanInitialization() async {
    if (_currentState == ARLoadingState.loading) {
      debugPrint('Scan initialization already in progress');
      return;
    }

    _loadingStartTime = DateTime.now();
    _updateState(ARLoadingState.loading);
    _updateProgress(0.0);
    _updateStatusMessage('Preparing scan...');

    debugPrint('Started scan initialization');

    try {
      // Step 1: Validate AR session (20%)
      _updateStatusMessage('Validating AR session...');
      await _simulateStep(0.2, 300);

      // Step 2: Configure plane detection (50%)
      _updateStatusMessage('Configuring plane detection...');
      await _simulateStep(0.5, 500);

      // Step 3: Start plane tracking (80%)
      _updateStatusMessage('Starting plane tracking...');
      await _simulateStep(0.8, 400);

      // Step 4: Ready to scan (100%)
      _updateStatusMessage('Ready to scan');
      await _simulateStep(1.0, 200);

      _updateState(ARLoadingState.completed);
      debugPrint('Scan initialization completed');
    } catch (e) {
      _updateStatusMessage('Scan initialization failed: $e');
      _updateState(ARLoadingState.error);
      debugPrint('Scan initialization failed: $e');
    }
  }

  /// Start object placement initialization
  Future<void> startObjectPlacementInitialization() async {
    if (_currentState == ARLoadingState.loading) {
      debugPrint('Object placement initialization already in progress');
      return;
    }

    _loadingStartTime = DateTime.now();
    _updateState(ARLoadingState.loading);
    _updateProgress(0.0);
    _updateStatusMessage('Preparing object placement...');

    debugPrint('Started object placement initialization');

    try {
      // Step 1: Load object models (30%)
      _updateStatusMessage('Loading 3D models...');
      await _simulateStep(0.3, 800);

      // Step 2: Initialize object management (60%)
      _updateStatusMessage('Initializing object management...');
      await _simulateStep(0.6, 600);

      // Step 3: Setup collision detection (90%)
      _updateStatusMessage('Setting up collision detection...');
      await _simulateStep(0.9, 400);

      // Step 4: Ready for placement (100%)
      _updateStatusMessage('Ready for object placement');
      await _simulateStep(1.0, 200);

      _updateState(ARLoadingState.completed);
      debugPrint('Object placement initialization completed');
    } catch (e) {
      _updateStatusMessage('Object placement initialization failed: $e');
      _updateState(ARLoadingState.error);
      debugPrint('Object placement initialization failed: $e');
    }
  }

  /// Start export initialization
  Future<void> startExportInitialization() async {
    if (_currentState == ARLoadingState.loading) {
      debugPrint('Export initialization already in progress');
      return;
    }

    _loadingStartTime = DateTime.now();
    _updateState(ARLoadingState.loading);
    _updateProgress(0.0);
    _updateStatusMessage('Preparing export...');

    debugPrint('Started export initialization');

    try {
      // Step 1: Validate data (25%)
      _updateStatusMessage('Validating AR data...');
      await _simulateStep(0.25, 400);

      // Step 2: Collect metadata (50%)
      _updateStatusMessage('Collecting metadata...');
      await _simulateStep(0.5, 300);

      // Step 3: Generate export data (75%)
      _updateStatusMessage('Generating export data...');
      await _simulateStep(0.75, 500);

      // Step 4: Finalize export (100%)
      _updateStatusMessage('Finalizing export...');
      await _simulateStep(1.0, 300);

      _updateState(ARLoadingState.completed);
      debugPrint('Export initialization completed');
    } catch (e) {
      _updateStatusMessage('Export initialization failed: $e');
      _updateState(ARLoadingState.error);
      debugPrint('Export initialization failed: $e');
    }
  }

  /// Reset loading state to idle
  void reset() {
    _progressTimer?.cancel();
    _progressTimer = null;
    _loadingStartTime = null;

    _updateState(ARLoadingState.idle);
    _updateProgress(0.0);
    _updateStatusMessage('');

    debugPrint('AR loading service reset');
  }

  /// Handle loading error
  void handleError(String errorMessage) {
    _updateStatusMessage('Error: $errorMessage');
    _updateState(ARLoadingState.error);
    debugPrint('AR loading error: $errorMessage');
  }

  /// Update loading state
  void _updateState(ARLoadingState newState) {
    if (_currentState != newState) {
      _currentState = newState;
      if (!_loadingStateController.isClosed) {
        _loadingStateController.add(newState);
      }
    }
  }

  /// Update progress value
  void _updateProgress(double newProgress) {
    final clampedProgress = newProgress.clamp(0.0, 1.0);
    if (_currentProgress != clampedProgress) {
      _currentProgress = clampedProgress;
      if (!_progressController.isClosed) {
        _progressController.add(clampedProgress);
      }
    }
  }

  /// Update status message
  void _updateStatusMessage(String newMessage) {
    if (_currentStatusMessage != newMessage) {
      _currentStatusMessage = newMessage;
      if (!_statusMessageController.isClosed) {
        _statusMessageController.add(newMessage);
      }
    }
  }

  /// Get loading statistics
  Map<String, dynamic> getLoadingStatistics() {
    return {
      'current_state': _currentState.toString(),
      'current_progress': (_currentProgress * 100).toStringAsFixed(1) + '%',
      'current_status': _currentStatusMessage,
      'loading_duration_ms': loadingDuration?.inMilliseconds ?? 0,
      'is_loading': isLoading,
    };
  }

  /// Dispose of the service
  void dispose() {
    _progressTimer?.cancel();
    _loadingStateController.close();
    _progressController.close();
    _statusMessageController.close();

    debugPrint('AR loading service disposed');
  }
}

/// AR loading states
enum ARLoadingState { idle, loading, completed, error }

/// Extension for ARLoadingState display names
extension ARLoadingStateExtension on ARLoadingState {
  String get displayName {
    switch (this) {
      case ARLoadingState.idle:
        return 'Idle';
      case ARLoadingState.loading:
        return 'Loading';
      case ARLoadingState.completed:
        return 'Completed';
      case ARLoadingState.error:
        return 'Error';
    }
  }

  bool get isLoading => this == ARLoadingState.loading;
  bool get isCompleted => this == ARLoadingState.completed;
  bool get isError => this == ARLoadingState.error;
  bool get isIdle => this == ARLoadingState.idle;
}
