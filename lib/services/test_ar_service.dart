import '../models/ar_models.dart';
import 'ar_services.dart';

class TestARService implements ARSessionService {
  @override
  ARSessionState get currentState => ARSessionState.uninitialized;

  @override
  Stream<ARSessionState> get sessionState =>
      Stream.value(ARSessionState.uninitialized);

  @override
  Stream<List<DetectedPlane>> get detectedPlanes => Stream.value([]);

  @override
  double get scanCoverage => 0.0;

  @override
  bool get isScanComplete => false;

  @override
  Future<bool> get isARSupported => Future.value(false);

  @override
  Future<bool> get hasCameraPermission => Future.value(false);

  @override
  Future<bool> requestCameraPermission() => Future.value(false);

  @override
  Future<bool> initialize() => Future.value(false);

  @override
  Future<void> startPlaneDetection() => Future.value();

  @override
  Future<void> pauseSession() => Future.value();

  @override
  Future<void> resumeSession() => Future.value();

  @override
  Future<void> dispose() => Future.value();

  @override
  Future<Vector3?> hitTest(double screenX, double screenY) =>
      Future.value(null);

  @override
  Future<String?> createAnchor(Vector3 worldPosition) => Future.value(null);

  @override
  Future<void> removeAnchor(String anchorId) => Future.value();

  @override
  void handleOrientationChange() {}

  @override
  void handleTrackingLoss() {}

  @override
  Stream<ARError> get errors => Stream.value(
    ARError(
      type: ARErrorType.unknown,
      message: 'Test error',
      timestamp: DateTime.now(),
    ),
  );

  @override
  ARError? get lastError => null;

  @override
  Future<bool> recoverFromError() => Future.value(false);

  @override
  bool get canRecover => false;

  @override
  Map<String, dynamic> get systemHealth => {
    'tracking': false,
    'planes': 0,
    'anchors': 0,
  };

  @override
  Future<bool> restartSession() => Future.value(false);
}
