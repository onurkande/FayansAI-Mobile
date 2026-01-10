import 'dart:async';
import 'dart:math' as math;
import '../models/ar_models.dart';
import 'ar_services.dart';

/// Implementation of AnchorManagementService for AR anchor lifecycle management
class AnchorManagementServiceImpl implements AnchorManagementService {
  final Map<String, Vector3> _anchors = {};
  final Map<String, bool> _anchorTrackingStatus = {};
  final StreamController<Map<String, bool>> _trackingUpdatesController =
      StreamController<Map<String, bool>>.broadcast();

  @override
  Future<String?> createAnchor(Vector3 worldPosition) async {
    try {
      // Generate unique anchor ID
      final anchorId = _generateAnchorId();

      // Store anchor position
      _anchors[anchorId] = worldPosition;
      _anchorTrackingStatus[anchorId] = true;

      // Notify tracking updates
      _trackingUpdatesController.add(Map.from(_anchorTrackingStatus));

      return anchorId;
    } catch (e) {
      return null;
    }
  }

  @override
  Future<void> removeAnchor(String anchorId) async {
    _anchors.remove(anchorId);
    _anchorTrackingStatus.remove(anchorId);

    // Notify tracking updates
    _trackingUpdatesController.add(Map.from(_anchorTrackingStatus));
  }

  @override
  Vector3? getAnchorPosition(String anchorId) {
    return _anchors[anchorId];
  }

  @override
  bool isAnchorTracked(String anchorId) {
    return _anchorTrackingStatus[anchorId] ?? false;
  }

  @override
  List<String> get activeAnchors {
    return _anchorTrackingStatus.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();
  }

  @override
  Stream<Map<String, bool>> get anchorTrackingUpdates =>
      _trackingUpdatesController.stream;

  @override
  void updateAnchorPosition(String anchorId, Vector3 newPosition) {
    if (_anchors.containsKey(anchorId)) {
      _anchors[anchorId] = newPosition;
    }
  }

  @override
  void handleAnchorLoss(String anchorId) {
    if (_anchorTrackingStatus.containsKey(anchorId)) {
      _anchorTrackingStatus[anchorId] = false;
      _trackingUpdatesController.add(Map.from(_anchorTrackingStatus));
    }
  }

  @override
  Future<void> clearAllAnchors() async {
    _anchors.clear();
    _anchorTrackingStatus.clear();
    _trackingUpdatesController.add(Map.from(_anchorTrackingStatus));
  }

  /// Generate a unique anchor ID
  String _generateAnchorId() {
    return 'anchor_${DateTime.now().millisecondsSinceEpoch}_${math.Random().nextInt(1000)}';
  }

  /// Dispose of resources
  void dispose() {
    _trackingUpdatesController.close();
  }
}
