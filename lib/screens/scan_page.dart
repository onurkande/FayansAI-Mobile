import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';
import '../utils/constants.dart';
import '../services/ar_services.dart';
import '../services/ar_session_service_impl.dart';
import '../services/plane_detection_service_impl.dart';
import '../models/ar_models.dart';

/// Scan Page - AR scanning page with real ARCore/ARKit integration
class ScanPage extends StatefulWidget {
  final String projectId;

  const ScanPage({super.key, required this.projectId});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> with WidgetsBindingObserver {
  late ARSessionService _arSessionService;
  late PlaneDetectionService _planeDetectionService;
  late ARLoadingService _loadingService;
  late FrameRateMonitor _frameRateMonitor;
  late PerformanceOptimizationService _performanceService;

  double _coveragePercentage = 0.0;
  bool _isScanning = false;
  bool _isInitializing = false;
  ARSessionState _sessionState = ARSessionState.uninitialized;
  List<DetectedPlane> _detectedPlanes = [];
  String? _errorMessage;
  String? _guidanceMessage;

  // Performance monitoring
  double _currentFrameRate = 0.0;
  PerformanceLevel _performanceLevel = PerformanceLevel.unknown;

  // Loading state
  ARLoadingState _loadingState = ARLoadingState.idle;
  double _loadingProgress = 0.0;
  String _loadingStatusMessage = '';

  // Environmental feedback state
  bool _isLightingPoor = false;
  bool _isMovingTooFast = false;
  bool _isScanComplete = false;
  DateTime _lastMotionCheck = DateTime.now();
  Vector3? _lastCameraPosition;
  double _motionSpeed = 0.0;

  StreamSubscription<ARSessionState>? _sessionStateSubscription;
  StreamSubscription<List<DetectedPlane>>? _planesSubscription;
  StreamSubscription<ARLoadingState>? _loadingStateSubscription;
  StreamSubscription<double>? _loadingProgressSubscription;
  StreamSubscription<String>? _loadingStatusSubscription;
  StreamSubscription<PerformanceLevel>? _performanceLevelSubscription;
  Timer? _guidanceTimer;
  Timer? _environmentalCheckTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeServices();
    _initializeARServices();
  }

  void _initializeServices() {
    // Initialize performance and loading services
    _loadingService = ARLoadingService();
    _frameRateMonitor = FrameRateMonitor();
    _performanceService = PerformanceOptimizationService();

    // Initialize performance service
    _performanceService.initialize();

    // Set up loading service subscriptions
    _loadingStateSubscription = _loadingService.loadingState.listen((state) {
      setState(() {
        _loadingState = state;
      });
    });

    _loadingProgressSubscription = _loadingService.progress.listen((progress) {
      setState(() {
        _loadingProgress = progress;
      });
    });

    _loadingStatusSubscription = _loadingService.statusMessage.listen((
      message,
    ) {
      setState(() {
        _loadingStatusMessage = message;
      });
    });

    // Set up performance monitoring
    _performanceLevelSubscription = _frameRateMonitor.performanceLevel.listen((
      level,
    ) {
      setState(() {
        _performanceLevel = level;
      });

      // Apply optimizations if needed
      if (level.needsOptimization) {
        _performanceService.optimizeFrameRate();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _guidanceTimer?.cancel();
    _environmentalCheckTimer?.cancel();
    _sessionStateSubscription?.cancel();
    _planesSubscription?.cancel();
    _loadingStateSubscription?.cancel();
    _loadingProgressSubscription?.cancel();
    _loadingStatusSubscription?.cancel();
    _performanceLevelSubscription?.cancel();

    _frameRateMonitor.stopMonitoring();
    _frameRateMonitor.dispose();
    _performanceService.dispose();
    _loadingService.dispose();
    _arSessionService.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
        _arSessionService.pauseSession();
        break;
      case AppLifecycleState.resumed:
        _arSessionService.resumeSession();
        break;
      default:
        break;
    }
  }

  Future<void> _initializeARServices() async {
    // Start loading sequence
    await _loadingService.startARInitialization();

    setState(() {
      _isInitializing = true;
      _errorMessage = null;
    });

    try {
      // Initialize AR services
      _arSessionService = ARSessionServiceImpl();
      _planeDetectionService = PlaneDetectionServiceImpl();

      // Check AR support and permissions
      final isSupported = await _arSessionService.isARSupported;
      if (!isSupported) {
        _loadingService.handleError('AR is not supported on this device');
        setState(() {
          _errorMessage = 'AR is not supported on this device';
          _isInitializing = false;
        });
        return;
      }

      final hasPermission = await _arSessionService.hasCameraPermission;
      if (!hasPermission) {
        final granted = await _arSessionService.requestCameraPermission();
        if (!granted) {
          _loadingService.handleError(
            'Camera permission is required for AR scanning',
          );
          setState(() {
            _errorMessage = 'Camera permission is required for AR scanning';
            _isInitializing = false;
          });
          return;
        }
      }

      // Initialize AR session
      final initialized = await _arSessionService.initialize();
      if (!initialized) {
        _loadingService.handleError('Failed to initialize AR session');
        setState(() {
          _errorMessage = 'Failed to initialize AR session';
          _isInitializing = false;
        });
        return;
      }

      // Set up subscriptions
      _sessionStateSubscription = _arSessionService.sessionState.listen((
        state,
      ) {
        setState(() {
          _sessionState = state;
        });
      });

      _planesSubscription = _arSessionService.detectedPlanes.listen((planes) {
        setState(() {
          _detectedPlanes = planes;
          _coveragePercentage = _planeDetectionService.scanCoverage;
        });
      });

      // Start frame rate monitoring
      _frameRateMonitor.startMonitoring();

      setState(() {
        _isInitializing = false;
      });

      // Start guidance timer
      _startGuidanceTimer();

      // Start environmental monitoring
      _startEnvironmentalMonitoring();
    } catch (e) {
      _loadingService.handleError('Error initializing AR: $e');
      setState(() {
        _errorMessage = 'Error initializing AR: $e';
        _isInitializing = false;
      });
    }
  }

  void _startGuidanceTimer() {
    _guidanceTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _updateGuidanceMessage();
    });
  }

  void _startEnvironmentalMonitoring() {
    _environmentalCheckTimer = Timer.periodic(
      const Duration(milliseconds: 500),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        _checkEnvironmentalConditions();
      },
    );
  }

  void _checkEnvironmentalConditions() {
    if (!_isScanning) return;

    // Simulate lighting condition detection
    // In a real implementation, this would use camera sensor data
    _checkLightingConditions();

    // Check motion speed
    _checkMotionSpeed();

    // Update scan completion status
    _updateScanCompletionStatus();
  }

  void _checkLightingConditions() {
    // Simulate lighting detection based on session state and plane detection quality
    // In a real implementation, this would analyze camera frames
    final wasLightingPoor = _isLightingPoor;

    if (_sessionState == ARSessionState.error) {
      _isLightingPoor = true;
    } else if (_detectedPlanes.isEmpty && _isScanning) {
      // If we've been scanning for a while but no planes detected, might be lighting
      _isLightingPoor = true;
    } else if (_detectedPlanes.isNotEmpty) {
      // If we're detecting planes, lighting is probably okay
      _isLightingPoor = false;
    }

    // Update guidance if lighting condition changed
    if (wasLightingPoor != _isLightingPoor) {
      _updateGuidanceMessage();
    }
  }

  void _checkMotionSpeed() {
    final now = DateTime.now();
    final timeDelta = now.difference(_lastMotionCheck).inMilliseconds / 1000.0;

    if (timeDelta < 0.1) return; // Don't check too frequently

    // Simulate camera position tracking
    // In a real implementation, this would come from AR session
    final currentPosition = _simulateCameraPosition();

    if (_lastCameraPosition != null) {
      final distance = currentPosition.distanceTo(_lastCameraPosition!);
      _motionSpeed = distance / timeDelta;

      final wasMovingTooFast = _isMovingTooFast;
      _isMovingTooFast = _motionSpeed > 0.5; // 0.5 meters per second threshold

      if (wasMovingTooFast != _isMovingTooFast) {
        _updateGuidanceMessage();
      }
    }

    _lastCameraPosition = currentPosition;
    _lastMotionCheck = now;
  }

  Vector3 _simulateCameraPosition() {
    // Simulate camera movement for demonstration
    // In a real implementation, this would come from AR session tracking
    final time = DateTime.now().millisecondsSinceEpoch / 1000.0;
    return Vector3(
      (time * 0.1) % 4.0 - 2.0, // -2 to 2 meters
      1.5, // Fixed height
      (time * 0.05) % 4.0 - 2.0, // -2 to 2 meters
    );
  }

  void _updateScanCompletionStatus() {
    final wasComplete = _isScanComplete;
    _isScanComplete = _planeDetectionService.isScanComplete;

    if (!wasComplete && _isScanComplete) {
      _updateGuidanceMessage();
    }
  }

  void _updateGuidanceMessage() {
    if (!_isScanning) return;

    String? newMessage;

    // Priority order: Critical issues first, then progress feedback

    // Check for critical environmental issues
    if (_isLightingPoor) {
      newMessage = 'Poor lighting detected. Move to a brighter area';
    } else if (_isMovingTooFast) {
      newMessage = 'Moving too fast. Slow down for better tracking';
    } else if (_sessionState == ARSessionState.error) {
      newMessage = 'Tracking lost. Move to a well-lit area and scan slowly';
    }
    // Check scan completion
    else if (_isScanComplete) {
      newMessage = 'Excellent! Scan complete. You can finish scanning now';
    }
    // Provide progress-based guidance
    else if (_coveragePercentage < 10) {
      newMessage = 'Point your camera at the floor to start detecting surfaces';
    } else if (_coveragePercentage < 30) {
      newMessage = 'Good start! Continue scanning the floor area';
    } else if (_coveragePercentage < 60) {
      newMessage = 'Great progress! Now scan the walls and corners';
    } else if (_coveragePercentage < 80) {
      newMessage = 'Almost done! Scan any remaining areas';
    } else {
      newMessage = 'Excellent coverage! You can finish scanning now';
    }

    if (newMessage != _guidanceMessage) {
      setState(() {
        _guidanceMessage = newMessage;
      });
    }
  }

  Future<void> _startScanning() async {
    if (_sessionState != ARSessionState.ready &&
        _sessionState != ARSessionState.tracking) {
      return;
    }

    // Start scan initialization loading
    await _loadingService.startScanInitialization();

    setState(() {
      _isScanning = true;
      _coveragePercentage = 0.0;
      _guidanceMessage = 'Point your camera at the floor and walls';
    });

    try {
      await _arSessionService.startPlaneDetection();

      // Update frame rate monitoring for scanning
      _currentFrameRate = _frameRateMonitor.getCurrentFrameRate();
    } catch (e) {
      _loadingService.handleError('Failed to start plane detection: $e');
      setState(() {
        _errorMessage = 'Failed to start plane detection: $e';
        _isScanning = false;
      });
    }
  }

  void _finishScanning() {
    setState(() {
      _isScanning = false;
      _guidanceMessage = null;
    });

    // Navigate to scan review with the detected planes data
    context.push('${AppConstants.routeScanReview}/${widget.projectId}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bathroom Scanning')),
      body: Stack(
        children: [
          // AR Camera view or error state
          _buildCameraView(),

          // Top overlay - Guidance and tips
          if (!_isInitializing && _errorMessage == null)
            _buildGuidanceOverlay(),

          // Bottom overlay - Controls and progress
          if (!_isInitializing && _errorMessage == null)
            _buildControlsOverlay(),

          // Loading overlay
          if (_isInitializing) _buildLoadingOverlay(),

          // Error overlay
          if (_errorMessage != null) _buildErrorOverlay(),
        ],
      ),
    );
  }

  Widget _buildCameraView() {
    if (_isInitializing) {
      return Container(
        color: Colors.black,
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null) {
      return Container(
        color: Colors.black,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 80,
                color: Colors.red.withValues(alpha: 0.7),
              ),
              const SizedBox(height: 16),
              Text(
                'AR Error',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // AR Camera view with plane visualization
    return Container(
      color: Colors.black,
      child: Stack(
        children: [
          // AR camera feed placeholder (would be replaced with actual AR view)
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.view_in_ar,
                  size: 80,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
                const SizedBox(height: 16),
                Text(
                  'AR Camera Active',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 16,
                  ),
                ),
                if (_sessionState != ARSessionState.uninitialized)
                  Text(
                    'State: ${_sessionState.name}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),

          // Plane detection visualization
          if (_detectedPlanes.isNotEmpty) _buildPlaneVisualization(),
        ],
      ),
    );
  }

  Widget _buildPlaneVisualization() {
    return Positioned.fill(
      child: CustomPaint(painter: PlaneVisualizationPainter(_detectedPlanes)),
    );
  }

  Widget _buildGuidanceOverlay() {
    return Positioned(
      top: 16,
      left: 16,
      right: 16,
      child: Card(
        color: Colors.black.withValues(alpha: 0.8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    _guidanceMessage != null
                        ? Icons.lightbulb
                        : Icons.info_outline,
                    color: _guidanceMessage != null
                        ? Colors.amber
                        : Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _guidanceMessage != null ? 'Guidance' : 'Scanning Tips',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  // Environmental status indicators
                  if (_isScanning) ...[
                    _buildStatusIndicator(
                      icon: Icons.wb_sunny,
                      isGood: !_isLightingPoor,
                      tooltip: _isLightingPoor
                          ? 'Poor lighting'
                          : 'Good lighting',
                    ),
                    const SizedBox(width: 8),
                    _buildStatusIndicator(
                      icon: Icons.speed,
                      isGood: !_isMovingTooFast,
                      tooltip: _isMovingTooFast
                          ? 'Moving too fast'
                          : 'Good speed',
                    ),
                    const SizedBox(width: 8),
                    _buildStatusIndicator(
                      icon: Icons.check_circle,
                      isGood: _isScanComplete,
                      tooltip: _isScanComplete
                          ? 'Scan complete'
                          : 'Scanning...',
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              if (_guidanceMessage != null)
                Text(
                  _guidanceMessage!,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                )
              else ...[
                _buildTip('Move slowly and steadily'),
                _buildTip('Ensure good lighting'),
                _buildTip('Scan all corners and walls'),
                _buildTip('Avoid reflective surfaces'),
              ],

              // Environmental feedback details when scanning
              if (_isScanning) ...[
                const SizedBox(height: 12),
                _buildEnvironmentalFeedback(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusIndicator({
    required IconData icon,
    required bool isGood,
    required String tooltip,
  }) {
    return Tooltip(
      message: tooltip,
      child: Icon(
        icon,
        size: 16,
        color: isGood ? Colors.green : Colors.red.withValues(alpha: 0.7),
      ),
    );
  }

  Widget _buildEnvironmentalFeedback() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Environmental Status',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.speed,
                size: 12,
                color: Colors.white.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 4),
              Text(
                'Motion: ${_motionSpeed.toStringAsFixed(1)} m/s',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 11,
                ),
              ),
              const SizedBox(width: 16),
              Icon(
                Icons.visibility,
                size: 12,
                color: Colors.white.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 4),
              Text(
                'Tracking: ${_sessionState.name}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildControlsOverlay() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.8),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Scan progress
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Scan Progress: ${_coveragePercentage.toStringAsFixed(0)}%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_isScanComplete)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green, width: 1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle, size: 16, color: Colors.green),
                        const SizedBox(width: 4),
                        Text(
                          'Complete',
                          style: TextStyle(
                            color: Colors.green,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Detected planes: ${_detectedPlanes.length}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 14,
                  ),
                ),
                if (_isScanning)
                  Text(
                    'Quality: ${(_planeDetectionService.scanMetrics['scan_quality'] ?? 0.0 * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 14,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: _coveragePercentage / 100,
              backgroundColor: Colors.grey.shade700,
              valueColor: AlwaysStoppedAnimation<Color>(
                _planeDetectionService.isScanComplete
                    ? Colors.green
                    : Colors.blue,
              ),
            ),
            const SizedBox(height: 24),

            // Control buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                if (!_isScanning && _sessionState == ARSessionState.ready)
                  ElevatedButton.icon(
                    onPressed: _startScanning,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Start Scanning'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                  ),
                if (_isScanning)
                  ElevatedButton.icon(
                    onPressed: _coveragePercentage >= 30
                        ? _finishScanning
                        : null,
                    icon: const Icon(Icons.stop),
                    label: const Text('Finish Scanning'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _planeDetectionService.isScanComplete
                          ? Colors.green
                          : Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.8),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Loading animation
            SizedBox(
              width: 80,
              height: 80,
              child: CircularProgressIndicator(
                value: _loadingProgress,
                strokeWidth: 6,
                backgroundColor: Colors.white.withValues(alpha: 0.3),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
              ),
            ),
            const SizedBox(height: 24),

            // Progress percentage
            Text(
              '${(_loadingProgress * 100).round()}%',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Status message
            Text(
              _loadingStatusMessage.isNotEmpty
                  ? _loadingStatusMessage
                  : 'Initializing AR...',
              style: const TextStyle(color: Colors.white, fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),

            // Performance indicator
            if (_performanceLevel != PerformanceLevel.unknown)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.speed,
                      size: 16,
                      color: _getPerformanceColor(_performanceLevel),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Performance: ${_performanceLevel.displayName}',
                      style: TextStyle(
                        color: _getPerformanceColor(_performanceLevel),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Color _getPerformanceColor(PerformanceLevel level) {
    switch (level) {
      case PerformanceLevel.excellent:
      case PerformanceLevel.good:
        return Colors.green;
      case PerformanceLevel.acceptable:
        return Colors.yellow;
      case PerformanceLevel.poor:
        return Colors.orange;
      case PerformanceLevel.critical:
        return Colors.red;
      case PerformanceLevel.unknown:
        return Colors.grey;
    }
  }

  Widget _buildErrorOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.8),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 80,
                color: Colors.red.withValues(alpha: 0.7),
              ),
              const SizedBox(height: 16),
              Text(
                'AR Error',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _errorMessage = null;
                  });
                  _initializeARServices();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTip(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            Icons.check_circle_outline,
            color: Colors.green.shade300,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom painter for visualizing detected AR planes
class PlaneVisualizationPainter extends CustomPainter {
  final List<DetectedPlane> planes;

  PlaneVisualizationPainter(this.planes);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.blue.withValues(alpha: 0.3)
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = Colors.blue.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    for (final plane in planes) {
      // Convert 3D plane vertices to 2D screen coordinates
      // This is a simplified visualization - in a real implementation,
      // you would use the AR camera's projection matrix
      final path = Path();

      if (plane.vertices.isNotEmpty) {
        // Simple projection: use X and Z coordinates, scale to screen
        final firstVertex = plane.vertices.first;
        final screenX = (firstVertex.x + 1) * size.width * 0.5;
        final screenY = (firstVertex.z + 1) * size.height * 0.5;
        path.moveTo(screenX, screenY);

        for (int i = 1; i < plane.vertices.length; i++) {
          final vertex = plane.vertices[i];
          final x = (vertex.x + 1) * size.width * 0.5;
          final y = (vertex.z + 1) * size.height * 0.5;
          path.lineTo(x, y);
        }
        path.close();

        // Draw filled plane
        canvas.drawPath(path, paint);
        // Draw border
        canvas.drawPath(path, borderPaint);
      }
    }
  }

  @override
  bool shouldRepaint(PlaneVisualizationPainter oldDelegate) {
    return planes != oldDelegate.planes;
  }
}
