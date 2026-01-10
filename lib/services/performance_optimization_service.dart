import 'dart:async';
import 'dart:collection';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/ar_models.dart';
import '../models/layout_data.dart';

/// Performance optimization service for AR operations
/// Implements object pooling, frame rate optimization, and memory management
class PerformanceOptimizationService {
  static final PerformanceOptimizationService _instance =
      PerformanceOptimizationService._internal();

  factory PerformanceOptimizationService() => _instance;

  PerformanceOptimizationService._internal();

  // Object pooling
  final Map<String, Queue<PooledARObject>> _objectPools = {};
  final Map<String, int> _poolSizes = {};
  final Map<String, int> _maxPoolSizes = {};

  // Frame rate optimization
  final List<double> _frameTimeHistory = [];
  static const int _frameHistorySize = 60; // Track last 60 frames
  static const double _targetFrameTime = 16.67; // 60 FPS target (1000ms/60)
  Timer? _performanceMonitorTimer;

  // Memory management
  int _totalObjectsCreated = 0;
  int _totalObjectsPooled = 0;
  int _totalObjectsReused = 0;
  DateTime _lastMemoryCleanup = DateTime.now();

  // Performance metrics
  final StreamController<PerformanceMetrics> _metricsController =
      StreamController<PerformanceMetrics>.broadcast();

  /// Stream of performance metrics updates
  Stream<PerformanceMetrics> get performanceMetrics =>
      _metricsController.stream;

  /// Initialize performance optimization service
  void initialize() {
    _initializeObjectPools();
    _startPerformanceMonitoring();
    debugPrint('Performance optimization service initialized');
  }

  /// Initialize object pools for different AR object types
  void _initializeObjectPools() {
    // Configure pool sizes for different object types
    _maxPoolSizes[BathroomItemType.sink.toString()] = 10;
    _maxPoolSizes[BathroomItemType.toilet.toString()] = 8;
    _maxPoolSizes[BathroomItemType.showerCabin.toString()] = 6;
    _maxPoolSizes[BathroomItemType.cabinet.toString()] = 12;
    _maxPoolSizes[BathroomItemType.mirror.toString()] = 15;

    // Initialize empty pools
    for (final type in BathroomItemType.values) {
      final key = type.toString();
      _objectPools[key] = Queue<PooledARObject>();
      _poolSizes[key] = 0;
    }

    debugPrint(
      'Object pools initialized for ${BathroomItemType.values.length} types',
    );
  }

  /// Start performance monitoring
  void _startPerformanceMonitoring() {
    _performanceMonitorTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _updatePerformanceMetrics(),
    );
  }

  /// Get or create an AR object from the pool
  PooledARObject getPooledObject(BathroomItemType type) {
    final key = type.toString();
    final pool = _objectPools[key]!;

    PooledARObject pooledObject;

    if (pool.isNotEmpty) {
      // Reuse from pool
      pooledObject = pool.removeFirst();
      _poolSizes[key] = _poolSizes[key]! - 1;
      _totalObjectsReused++;

      // Reset object state
      pooledObject.reset();

      debugPrint(
        'Reused pooled object for $type (pool size: ${_poolSizes[key]})',
      );
    } else {
      // Create new object
      pooledObject = PooledARObject(type: type);
      _totalObjectsCreated++;

      debugPrint('Created new pooled object for $type');
    }

    pooledObject.markInUse();
    return pooledObject;
  }

  /// Return an AR object to the pool
  void returnToPool(PooledARObject pooledObject) {
    final key = pooledObject.type.toString();
    final pool = _objectPools[key]!;
    final maxSize = _maxPoolSizes[key]!;

    if (_poolSizes[key]! < maxSize) {
      // Return to pool
      pooledObject.markAvailable();
      pool.addLast(pooledObject);
      _poolSizes[key] = _poolSizes[key]! + 1;
      _totalObjectsPooled++;

      debugPrint(
        'Returned object to pool for ${pooledObject.type} (pool size: ${_poolSizes[key]})',
      );
    } else {
      // Pool is full, dispose object
      pooledObject.dispose();
      debugPrint('Pool full, disposed object for ${pooledObject.type}');
    }
  }

  /// Record frame time for performance monitoring
  void recordFrameTime(double frameTimeMs) {
    _frameTimeHistory.add(frameTimeMs);

    // Keep only recent history
    if (_frameTimeHistory.length > _frameHistorySize) {
      _frameTimeHistory.removeAt(0);
    }
  }

  /// Get current frame rate
  double get currentFrameRate {
    if (_frameTimeHistory.isEmpty) return 0.0;

    final averageFrameTime =
        _frameTimeHistory.reduce((a, b) => a + b) / _frameTimeHistory.length;

    return averageFrameTime > 0 ? 1000.0 / averageFrameTime : 0.0;
  }

  /// Check if frame rate optimization is needed
  bool get needsFrameRateOptimization {
    return currentFrameRate < 30.0; // Below 30 FPS needs optimization
  }

  /// Apply frame rate optimizations
  void optimizeFrameRate() {
    if (!needsFrameRateOptimization) return;

    debugPrint(
      'Applying frame rate optimizations (current: ${currentFrameRate.toStringAsFixed(1)} FPS)',
    );

    // Reduce object pool sizes temporarily
    _reducePoolSizes();

    // Trigger garbage collection
    _performMemoryCleanup();

    // Reduce rendering quality temporarily
    _applyRenderingOptimizations();
  }

  /// Reduce object pool sizes to free memory
  void _reducePoolSizes() {
    for (final key in _objectPools.keys) {
      final pool = _objectPools[key]!;
      final currentSize = _poolSizes[key]!;
      final targetSize = (currentSize * 0.7).round(); // Reduce by 30%

      while (pool.length > targetSize && pool.isNotEmpty) {
        final obj = pool.removeFirst();
        obj.dispose();
        _poolSizes[key] = _poolSizes[key]! - 1;
      }
    }

    debugPrint('Reduced pool sizes for frame rate optimization');
  }

  /// Apply rendering optimizations
  void _applyRenderingOptimizations() {
    // In a real implementation, this would:
    // - Reduce texture quality
    // - Disable expensive visual effects
    // - Reduce polygon count for distant objects
    // - Implement level-of-detail (LOD) systems

    debugPrint('Applied rendering optimizations');
  }

  /// Perform memory cleanup
  void _performMemoryCleanup() {
    final now = DateTime.now();
    if (now.difference(_lastMemoryCleanup).inSeconds < 30) {
      return; // Don't cleanup too frequently
    }

    // Clear unused objects from pools
    for (final key in _objectPools.keys) {
      final pool = _objectPools[key]!;
      final objectsToRemove = <PooledARObject>[];

      for (final obj in pool) {
        if (obj.shouldDispose) {
          objectsToRemove.add(obj);
        }
      }

      for (final obj in objectsToRemove) {
        pool.remove(obj);
        obj.dispose();
        _poolSizes[key] = _poolSizes[key]! - 1;
      }
    }

    // Force garbage collection
    if (kDebugMode) {
      // Only in debug mode to avoid performance impact in release
      SystemChannels.platform.invokeMethod('System.gc');
    }

    _lastMemoryCleanup = now;
    debugPrint('Performed memory cleanup');
  }

  /// Update performance metrics
  void _updatePerformanceMetrics() {
    final metrics = PerformanceMetrics(
      frameRate: currentFrameRate,
      totalObjectsCreated: _totalObjectsCreated,
      totalObjectsPooled: _totalObjectsPooled,
      totalObjectsReused: _totalObjectsReused,
      poolEfficiency: _totalObjectsCreated > 0
          ? _totalObjectsReused / _totalObjectsCreated
          : 0.0,
      memoryUsageMB: _estimateMemoryUsage(),
      poolSizes: Map.from(_poolSizes),
      needsOptimization: needsFrameRateOptimization,
    );

    if (!_metricsController.isClosed) {
      _metricsController.add(metrics);
    }
  }

  /// Estimate current memory usage in MB
  double _estimateMemoryUsage() {
    double totalMB = 0.0;

    // Estimate based on pooled objects
    for (final entry in _poolSizes.entries) {
      final count = entry.value;
      totalMB += count * 0.5; // Rough estimate: 0.5MB per pooled object
    }

    // Add base AR system overhead
    totalMB += 10.0; // Base AR system memory

    return totalMB;
  }

  /// Get current pool statistics
  Map<String, dynamic> getPoolStatistics() {
    return {
      'total_objects_created': _totalObjectsCreated,
      'total_objects_pooled': _totalObjectsPooled,
      'total_objects_reused': _totalObjectsReused,
      'pool_efficiency': _totalObjectsCreated > 0
          ? (_totalObjectsReused / _totalObjectsCreated * 100).toStringAsFixed(
                  1,
                ) +
                '%'
          : '0%',
      'current_pool_sizes': Map.from(_poolSizes),
      'max_pool_sizes': Map.from(_maxPoolSizes),
      'estimated_memory_mb': _estimateMemoryUsage().toStringAsFixed(1),
    };
  }

  /// Dispose of the service and cleanup resources
  void dispose() {
    _performanceMonitorTimer?.cancel();

    // Dispose all pooled objects
    for (final pool in _objectPools.values) {
      for (final obj in pool) {
        obj.dispose();
      }
      pool.clear();
    }

    _objectPools.clear();
    _poolSizes.clear();
    _maxPoolSizes.clear();
    _frameTimeHistory.clear();

    _metricsController.close();

    debugPrint('Performance optimization service disposed');
  }
}

/// Pooled AR object wrapper
class PooledARObject {
  final BathroomItemType type;
  final DateTime createdAt;
  DateTime lastUsed;
  bool _inUse = false;
  bool _disposed = false;

  // Object state that can be reset
  Transform? _transform;
  String? _anchorId;
  Map<String, dynamic>? _metadata;

  PooledARObject({required this.type})
    : createdAt = DateTime.now(),
      lastUsed = DateTime.now();

  /// Check if object is currently in use
  bool get inUse => _inUse;

  /// Check if object should be disposed (old and unused)
  bool get shouldDispose {
    if (_disposed || _inUse) return false;

    final age = DateTime.now().difference(lastUsed);
    return age.inMinutes > 5; // Dispose objects unused for 5+ minutes
  }

  /// Mark object as in use
  void markInUse() {
    _inUse = true;
    lastUsed = DateTime.now();
  }

  /// Mark object as available for reuse
  void markAvailable() {
    _inUse = false;
    lastUsed = DateTime.now();
  }

  /// Reset object state for reuse
  void reset() {
    _transform = null;
    _anchorId = null;
    _metadata = null;
    lastUsed = DateTime.now();
  }

  /// Set transform data
  void setTransform(Transform transform) {
    _transform = transform;
  }

  /// Get transform data
  Transform? get transform => _transform;

  /// Set anchor ID
  void setAnchorId(String anchorId) {
    _anchorId = anchorId;
  }

  /// Get anchor ID
  String? get anchorId => _anchorId;

  /// Set metadata
  void setMetadata(Map<String, dynamic> metadata) {
    _metadata = Map.from(metadata);
  }

  /// Get metadata
  Map<String, dynamic>? get metadata => _metadata;

  /// Dispose of the object
  void dispose() {
    if (_disposed) return;

    _disposed = true;
    _transform = null;
    _anchorId = null;
    _metadata = null;

    debugPrint('Disposed pooled AR object: $type');
  }
}

/// Performance metrics data class
class PerformanceMetrics {
  final double frameRate;
  final int totalObjectsCreated;
  final int totalObjectsPooled;
  final int totalObjectsReused;
  final double poolEfficiency;
  final double memoryUsageMB;
  final Map<String, int> poolSizes;
  final bool needsOptimization;
  final DateTime timestamp;

  PerformanceMetrics({
    required this.frameRate,
    required this.totalObjectsCreated,
    required this.totalObjectsPooled,
    required this.totalObjectsReused,
    required this.poolEfficiency,
    required this.memoryUsageMB,
    required this.poolSizes,
    required this.needsOptimization,
  }) : timestamp = DateTime.now();

  /// Convert to JSON for logging/debugging
  Map<String, dynamic> toJson() {
    return {
      'frame_rate': frameRate.toStringAsFixed(1),
      'total_objects_created': totalObjectsCreated,
      'total_objects_pooled': totalObjectsPooled,
      'total_objects_reused': totalObjectsReused,
      'pool_efficiency': (poolEfficiency * 100).toStringAsFixed(1) + '%',
      'memory_usage_mb': memoryUsageMB.toStringAsFixed(1),
      'pool_sizes': poolSizes,
      'needs_optimization': needsOptimization,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  @override
  String toString() {
    return 'PerformanceMetrics(FPS: ${frameRate.toStringAsFixed(1)}, '
        'Memory: ${memoryUsageMB.toStringAsFixed(1)}MB, '
        'Pool Efficiency: ${(poolEfficiency * 100).toStringAsFixed(1)}%)';
  }
}
