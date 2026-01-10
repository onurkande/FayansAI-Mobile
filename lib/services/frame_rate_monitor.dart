import 'dart:async';
import 'dart:collection';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Frame rate monitoring service for AR performance optimization
class FrameRateMonitor {
  static final FrameRateMonitor _instance = FrameRateMonitor._internal();

  factory FrameRateMonitor() => _instance;

  FrameRateMonitor._internal();

  // Frame rate tracking
  final Queue<Duration> _frameTimes = Queue<Duration>();
  static const int _maxFrameHistory = 120; // Track last 2 seconds at 60fps
  static const Duration _targetFrameTime = Duration(
    microseconds: 16667,
  ); // 60 FPS

  // Performance thresholds
  static const double _goodFrameRate = 55.0;
  static const double _acceptableFrameRate = 30.0;
  static const double _poorFrameRate = 20.0;

  // Monitoring state
  bool _isMonitoring = false;
  DateTime? _lastFrameTime;
  Timer? _performanceTimer;
  int? _frameCallbackId;

  // Performance metrics
  final StreamController<FrameRateMetrics> _metricsController =
      StreamController<FrameRateMetrics>.broadcast();
  final StreamController<PerformanceLevel> _performanceLevelController =
      StreamController<PerformanceLevel>.broadcast();

  PerformanceLevel _currentPerformanceLevel = PerformanceLevel.unknown;
  int _consecutivePoorFrames = 0;
  int _consecutiveGoodFrames = 0;

  /// Stream of frame rate metrics
  Stream<FrameRateMetrics> get metrics => _metricsController.stream;

  /// Stream of performance level changes
  Stream<PerformanceLevel> get performanceLevel =>
      _performanceLevelController.stream;

  /// Current performance level
  PerformanceLevel get currentPerformanceLevel => _currentPerformanceLevel;

  /// Check if monitoring is active
  bool get isMonitoring => _isMonitoring;

  /// Start frame rate monitoring
  void startMonitoring() {
    if (_isMonitoring) {
      debugPrint('Frame rate monitoring already active');
      return;
    }

    _isMonitoring = true;
    _lastFrameTime = DateTime.now();
    _frameTimes.clear();
    _consecutivePoorFrames = 0;
    _consecutiveGoodFrames = 0;

    // Start frame callback monitoring
    _scheduleNextFrame();

    // Start periodic performance analysis
    _performanceTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _analyzePerformance(),
    );

    debugPrint('Frame rate monitoring started');
  }

  /// Stop frame rate monitoring
  void stopMonitoring() {
    if (!_isMonitoring) return;

    _isMonitoring = false;

    // Remove frame callback
    if (_frameCallbackId != null) {
      try {
        SchedulerBinding.instance.cancelFrameCallbackWithId(_frameCallbackId!);
      } catch (e) {
        // In test environment, SchedulerBinding might not be available
        debugPrint('Could not cancel frame callback: $e');
      }
      _frameCallbackId = null;
    }

    // Cancel performance timer
    _performanceTimer?.cancel();
    _performanceTimer = null;

    debugPrint('Frame rate monitoring stopped');
  }

  /// Schedule next frame callback
  void _scheduleNextFrame() {
    if (!_isMonitoring) return;

    try {
      _frameCallbackId = SchedulerBinding.instance.scheduleFrameCallback(
        _onFrame,
      );
    } catch (e) {
      // In test environment, SchedulerBinding might not be initialized
      // Fall back to timer-based monitoring with reduced frequency
      debugPrint('SchedulerBinding not available, using timer fallback');
      Timer(const Duration(milliseconds: 100), () => _onFrame(Duration.zero));
    }
  }

  /// Frame callback handler
  void _onFrame(Duration timestamp) {
    if (!_isMonitoring) return;

    final now = DateTime.now();

    if (_lastFrameTime != null) {
      final frameDuration = now.difference(_lastFrameTime!);
      _recordFrameTime(frameDuration);
    }

    _lastFrameTime = now;

    // Schedule next frame callback
    _scheduleNextFrame();
  }

  /// Record frame time
  void _recordFrameTime(Duration frameTime) {
    _frameTimes.addLast(frameTime);

    // Keep only recent frame history
    while (_frameTimes.length > _maxFrameHistory) {
      _frameTimes.removeFirst();
    }

    // Track consecutive frame performance
    final frameRate = _calculateInstantFrameRate(frameTime);

    if (frameRate < _poorFrameRate) {
      _consecutivePoorFrames++;
      _consecutiveGoodFrames = 0;
    } else if (frameRate > _goodFrameRate) {
      _consecutiveGoodFrames++;
      _consecutivePoorFrames = 0;
    } else {
      // Acceptable range - reset counters gradually
      if (_consecutivePoorFrames > 0) _consecutivePoorFrames--;
      if (_consecutiveGoodFrames > 0) _consecutiveGoodFrames--;
    }
  }

  /// Record frame time for performance monitoring (public method for testing)
  void recordFrameTime(double frameTimeMs) {
    _recordFrameTime(Duration(microseconds: (frameTimeMs * 1000).round()));
  }

  /// Calculate instantaneous frame rate from frame time
  double _calculateInstantFrameRate(Duration frameTime) {
    if (frameTime.inMicroseconds == 0) return 0.0;
    return 1000000.0 / frameTime.inMicroseconds;
  }

  /// Analyze performance and update metrics
  void _analyzePerformance() {
    if (_frameTimes.isEmpty) return;

    final metrics = _calculateMetrics();
    final newPerformanceLevel = _determinePerformanceLevel(metrics);

    // Update performance level if changed
    if (newPerformanceLevel != _currentPerformanceLevel) {
      _currentPerformanceLevel = newPerformanceLevel;
      if (!_performanceLevelController.isClosed) {
        _performanceLevelController.add(newPerformanceLevel);
      }

      debugPrint(
        'Performance level changed to: ${newPerformanceLevel.displayName}',
      );
    }

    // Emit metrics
    if (!_metricsController.isClosed) {
      _metricsController.add(metrics);
    }
  }

  /// Calculate frame rate metrics
  FrameRateMetrics _calculateMetrics() {
    if (_frameTimes.isEmpty) {
      return FrameRateMetrics(
        averageFrameRate: 0.0,
        minFrameRate: 0.0,
        maxFrameRate: 0.0,
        frameTimeVariance: 0.0,
        droppedFrames: 0,
        totalFrames: 0,
        performanceLevel: PerformanceLevel.unknown,
      );
    }

    // Calculate average frame rate
    final totalMicroseconds = _frameTimes
        .map((d) => d.inMicroseconds)
        .reduce((a, b) => a + b);
    final averageFrameTime = totalMicroseconds / _frameTimes.length;
    final averageFrameRate = 1000000.0 / averageFrameTime;

    // Calculate min/max frame rates
    final frameRates = _frameTimes
        .map((d) => _calculateInstantFrameRate(d))
        .toList();
    final minFrameRate = frameRates.reduce((a, b) => a < b ? a : b);
    final maxFrameRate = frameRates.reduce((a, b) => a > b ? a : b);

    // Calculate frame time variance
    final averageFrameTimeMicros = averageFrameTime;
    final variance =
        _frameTimes
            .map((d) => (d.inMicroseconds - averageFrameTimeMicros))
            .map((diff) => diff * diff)
            .reduce((a, b) => a + b) /
        _frameTimes.length;

    // Count dropped frames (frames that took longer than target + 50%)
    final droppedFrameThreshold = _targetFrameTime.inMicroseconds * 1.5;
    final droppedFrames = _frameTimes
        .where((d) => d.inMicroseconds > droppedFrameThreshold)
        .length;

    return FrameRateMetrics(
      averageFrameRate: averageFrameRate,
      minFrameRate: minFrameRate,
      maxFrameRate: maxFrameRate,
      frameTimeVariance: variance,
      droppedFrames: droppedFrames,
      totalFrames: _frameTimes.length,
      performanceLevel: _currentPerformanceLevel,
    );
  }

  /// Determine performance level based on metrics
  PerformanceLevel _determinePerformanceLevel(FrameRateMetrics metrics) {
    // Consider consecutive frame performance for stability
    if (_consecutivePoorFrames > 10) {
      return PerformanceLevel.poor;
    }

    if (_consecutiveGoodFrames > 30) {
      return PerformanceLevel.excellent;
    }

    // Base decision on average frame rate
    if (metrics.averageFrameRate >= _goodFrameRate) {
      return PerformanceLevel.good;
    } else if (metrics.averageFrameRate >= _acceptableFrameRate) {
      return PerformanceLevel.acceptable;
    } else if (metrics.averageFrameRate >= _poorFrameRate) {
      return PerformanceLevel.poor;
    } else {
      return PerformanceLevel.critical;
    }
  }

  /// Get current frame rate
  double getCurrentFrameRate() {
    if (_frameTimes.isEmpty) return 0.0;

    // Use recent frames for current rate
    final recentFrames = _frameTimes.length > 10
        ? _frameTimes.toList().sublist(_frameTimes.length - 10)
        : _frameTimes.toList();

    if (recentFrames.isEmpty) return 0.0;

    final totalMicroseconds = recentFrames
        .map((d) => d.inMicroseconds)
        .reduce((a, b) => a + b);
    final averageFrameTime = totalMicroseconds / recentFrames.length;

    return 1000000.0 / averageFrameTime;
  }

  /// Check if performance optimization is needed
  bool needsOptimization() {
    return _currentPerformanceLevel == PerformanceLevel.poor ||
        _currentPerformanceLevel == PerformanceLevel.critical ||
        _consecutivePoorFrames > 5;
  }

  /// Get optimization suggestions based on current performance
  List<String> getOptimizationSuggestions() {
    final suggestions = <String>[];

    switch (_currentPerformanceLevel) {
      case PerformanceLevel.critical:
        suggestions.addAll([
          'Reduce object count significantly',
          'Disable visual effects',
          'Lower rendering quality',
          'Close other applications',
          'Restart the AR session',
        ]);
        break;

      case PerformanceLevel.poor:
        suggestions.addAll([
          'Reduce number of placed objects',
          'Simplify object models',
          'Disable non-essential features',
          'Check device temperature',
        ]);
        break;

      case PerformanceLevel.acceptable:
        suggestions.addAll([
          'Monitor object placement',
          'Consider reducing visual quality if needed',
        ]);
        break;

      case PerformanceLevel.good:
      case PerformanceLevel.excellent:
        suggestions.add('Performance is good - no optimization needed');
        break;

      case PerformanceLevel.unknown:
        suggestions.add('Start monitoring to get performance data');
        break;
    }

    return suggestions;
  }

  /// Get performance statistics
  Map<String, dynamic> getPerformanceStatistics() {
    final metrics = _calculateMetrics();

    return {
      'current_frame_rate': getCurrentFrameRate().toStringAsFixed(1),
      'average_frame_rate': metrics.averageFrameRate.toStringAsFixed(1),
      'min_frame_rate': metrics.minFrameRate.toStringAsFixed(1),
      'max_frame_rate': metrics.maxFrameRate.toStringAsFixed(1),
      'dropped_frames': metrics.droppedFrames,
      'total_frames': metrics.totalFrames,
      'performance_level': _currentPerformanceLevel.displayName,
      'consecutive_poor_frames': _consecutivePoorFrames,
      'consecutive_good_frames': _consecutiveGoodFrames,
      'needs_optimization': needsOptimization(),
      'is_monitoring': _isMonitoring,
    };
  }

  /// Dispose of the monitor
  void dispose() {
    stopMonitoring();
    _metricsController.close();
    _performanceLevelController.close();
    _frameTimes.clear();

    debugPrint('Frame rate monitor disposed');
  }
}

/// Frame rate metrics data class
class FrameRateMetrics {
  final double averageFrameRate;
  final double minFrameRate;
  final double maxFrameRate;
  final double frameTimeVariance;
  final int droppedFrames;
  final int totalFrames;
  final PerformanceLevel performanceLevel;
  final DateTime timestamp;

  FrameRateMetrics({
    required this.averageFrameRate,
    required this.minFrameRate,
    required this.maxFrameRate,
    required this.frameTimeVariance,
    required this.droppedFrames,
    required this.totalFrames,
    required this.performanceLevel,
  }) : timestamp = DateTime.now();

  /// Get dropped frame percentage
  double get droppedFramePercentage {
    if (totalFrames == 0) return 0.0;
    return (droppedFrames / totalFrames) * 100.0;
  }

  /// Check if performance is stable
  bool get isStable {
    return frameTimeVariance < 1000000.0; // Low variance indicates stability
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'average_frame_rate': averageFrameRate.toStringAsFixed(1),
      'min_frame_rate': minFrameRate.toStringAsFixed(1),
      'max_frame_rate': maxFrameRate.toStringAsFixed(1),
      'frame_time_variance': frameTimeVariance.toStringAsFixed(0),
      'dropped_frames': droppedFrames,
      'total_frames': totalFrames,
      'dropped_frame_percentage':
          '${droppedFramePercentage.toStringAsFixed(1)}%',
      'performance_level': performanceLevel.displayName,
      'is_stable': isStable,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  @override
  String toString() {
    return 'FrameRateMetrics(avg: ${averageFrameRate.toStringAsFixed(1)} FPS, '
        'dropped: ${droppedFramePercentage.toStringAsFixed(1)}%, '
        'level: ${performanceLevel.displayName})';
  }
}

/// Performance levels for frame rate monitoring
enum PerformanceLevel {
  unknown,
  critical, // < 20 FPS
  poor, // 20-30 FPS
  acceptable, // 30-55 FPS
  good, // 55-60 FPS
  excellent, // > 60 FPS (sustained)
}

/// Extension for PerformanceLevel display
extension PerformanceLevelExtension on PerformanceLevel {
  String get displayName {
    switch (this) {
      case PerformanceLevel.unknown:
        return 'Unknown';
      case PerformanceLevel.critical:
        return 'Critical';
      case PerformanceLevel.poor:
        return 'Poor';
      case PerformanceLevel.acceptable:
        return 'Acceptable';
      case PerformanceLevel.good:
        return 'Good';
      case PerformanceLevel.excellent:
        return 'Excellent';
    }
  }

  /// Get color representation for UI
  String get colorHex {
    switch (this) {
      case PerformanceLevel.unknown:
        return '#9E9E9E'; // Grey
      case PerformanceLevel.critical:
        return '#F44336'; // Red
      case PerformanceLevel.poor:
        return '#FF9800'; // Orange
      case PerformanceLevel.acceptable:
        return '#FFEB3B'; // Yellow
      case PerformanceLevel.good:
        return '#8BC34A'; // Light Green
      case PerformanceLevel.excellent:
        return '#4CAF50'; // Green
    }
  }

  bool get needsOptimization {
    return this == PerformanceLevel.critical || this == PerformanceLevel.poor;
  }
}
