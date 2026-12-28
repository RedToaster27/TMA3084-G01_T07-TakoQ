import 'package:flutter_test/flutter_test.dart';
import 'package:takoq/services/gemini_wait_time_service.dart';

void main() {
  group('GeminiWaitTimeService Tests', () {
    test('returns fallback when Gemini call fails', () async {
      final service = GeminiWaitTimeService(
        generateForTesting: (prompt) async {
          throw Exception('Simulated Gemini failure');
        },
      );

      final result = await service.estimate(ordersAhead: 2, itemCount: 5);

      expect(result.label, 'Approx. 8–12 minutes');
      expect(result.isLive, false);
    });

    test('returns fallback when queue estimation fails', () async {
      final service = GeminiWaitTimeService(
        generateForTesting: (prompt) async {
          throw Exception('Simulated Gemini failure');
        },
      );

      final result = await service.estimateQueue(
        ordersInQueue: 3,
        totalItems: 8,
      );

      expect(result.label, 'Approx. 8–12 minutes');
      expect(result.isLive, false);
    });

    test('returns live estimate when Gemini returns a valid number', () async {
      final service = GeminiWaitTimeService(
        generateForTesting: (prompt) async => '15',
      );

      final result = await service.estimate(ordersAhead: 2, itemCount: 5);

      expect(result.label, 'About 15 minutes');
      expect(result.isLive, true);
    });
  });
}
