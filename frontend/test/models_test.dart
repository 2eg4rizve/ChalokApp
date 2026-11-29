import 'package:chalok/core/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('pending request survives local serialization', () {
    final request = PendingRequest(
      id: '1',
      method: 'POST',
      path: '/gate-out',
      body: const {'vehicleId': 'v1'},
      createdAt: DateTime.utc(2026, 1, 1),
    );
    final restored = PendingRequest.fromJson(request.toJson());
    expect(restored.method, 'POST');
    expect(restored.body['vehicleId'], 'v1');
  });
}
