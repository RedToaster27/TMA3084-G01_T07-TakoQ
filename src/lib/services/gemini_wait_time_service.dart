import 'package:flutter/foundation.dart';
import 'package:firebase_ai/firebase_ai.dart';

class WaitTimeEstimate {
  const WaitTimeEstimate({required this.label, required this.isLive});

  final String label;
  final bool isLive;
}

class GeminiWaitTimeService {
  GeminiWaitTimeService()
    : _model = FirebaseAI.googleAI().generativeModel(
        model: 'gemini-3.5-flash-lite',
      );

  final GenerativeModel _model;

  static const WaitTimeEstimate fallback = WaitTimeEstimate(
    label: 'Approx. 8–12 minutes',
    isLive: false,
  );

  Future<WaitTimeEstimate> estimate({
    required int ordersAhead,
    required int itemCount,
  }) async {
    try {
      final prompt =
          '''
Estimate the takoyaki order waiting time.

Orders ahead: $ordersAhead
Items in this order: $itemCount

Estimate a reasonable wait time in minutes.
Reply with only one whole number, with no words or symbols.
''';

      final response = await _model
          .generateContent([Content.text(prompt)])
          .timeout(const Duration(seconds: 10));

      debugPrint('Gemini raw response: ${response.text}');
      final minutes = int.tryParse(response.text?.trim() ?? '');

      if (minutes == null || minutes < 1 || minutes > 60) {
        return fallback;
      }

      return WaitTimeEstimate(label: 'About $minutes minutes', isLive: true);
    } catch (error) {
      debugPrint('Gemini estimate failed: $error');
      return fallback;
    }
  }

  Future<WaitTimeEstimate> estimateQueue({
    required int ordersInQueue,
    required int totalItems,
  }) async {
    try {
      final prompt =
          '''
Estimate the takoyaki kitchen queue waiting time.

Number of preparing orders: $ordersInQueue
Total items across all preparing orders: $totalItems

Estimate a reasonable queue waiting time in minutes.
Reply with only one whole number, with no words or symbols.
''';

      final response = await _model
          .generateContent([Content.text(prompt)])
          .timeout(const Duration(seconds: 10));

      debugPrint('Gemini queue response: ${response.text} ');
      final minutes = int.tryParse(response.text?.trim() ?? '');

      if (minutes == null || minutes < 1 || minutes > 60) {
        return fallback;
      }

      return WaitTimeEstimate(label: 'About $minutes minutes', isLive: true);
    } catch (error) {
      debugPrint('Gemini queue estimate failed: $error');
      return fallback;
    }
  }
}
