import 'package:flutter_test/flutter_test.dart';
import 'package:fayansai_mobile/models/ar_models.dart';
import 'package:fayansai_mobile/services/test_ar_service.dart';

void main() {
  test('Simple test AR service test', () {
    final service = TestARService();
    expect(service.currentState, equals(ARSessionState.uninitialized));
  });
}
