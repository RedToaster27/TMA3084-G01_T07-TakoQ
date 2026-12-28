import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/gemini_wait_time_service.dart';
import '../widgets/ai_wait_time_banner.dart';

class CustomerBoardScreen extends StatefulWidget {
  const CustomerBoardScreen({super.key});

  @override
  State<CustomerBoardScreen> createState() => _CustomerBoardScreenState();
}

class _CustomerBoardScreenState extends State<CustomerBoardScreen> {
  final GeminiWaitTimeService _geminiService = GeminiWaitTimeService();

  WaitTimeEstimate _waitTimeEstimate = GeminiWaitTimeService.fallback;
  bool _isEstimating = false;
  String? _lastQueueSignature;

  final Set<String> _newlyReadyNumbers = {};
  final Set<String> _previousReadyNumbers = {};

  Future<void> _updateQueueEstimate(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) async {
    final signature = docs
        .map((doc) => '${doc.id}:${doc.data()['items']}')
        .join('|');

    if (_lastQueueSignature == signature || _isEstimating) {
      return;
    }

    _lastQueueSignature = signature;

    if (docs.isEmpty) {
      if (!mounted) return;

      setState(() {
        _waitTimeEstimate = GeminiWaitTimeService.fallback;
        _isEstimating = false;
      });
      return;
    }

    int totalItems = 0;

    for (final doc in docs) {
      final items = doc.data()['items'];

      if (items is List) {
        for (final item in items) {
          if (item is Map) {
            final quantity = item['qty'] ?? item['quantity'] ?? 1;
            totalItems += quantity is num
                ? quantity.toInt()
                : int.tryParse('$quantity') ?? 1;
          }
        }
      }
    }

    setState(() => _isEstimating = true);

    try {
      final estimate = await _geminiService.estimateQueue(
        ordersInQueue: docs.length,
        totalItems: totalItems,
      );

      if (!mounted) return;

      setState(() {
        _waitTimeEstimate = estimate;
        _isEstimating = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _waitTimeEstimate = GeminiWaitTimeService.fallback;
        _isEstimating = false;
      });
    }
  }

  void _highlightNewReadyNumbers(List<String> ready) {
    final newNumbers = ready
        .where((number) => !_previousReadyNumbers.contains(number))
        .toSet();

    _previousReadyNumbers
      ..clear()
      ..addAll(ready);

    if (newNumbers.isEmpty) return;

    setState(() {
      _newlyReadyNumbers.addAll(newNumbers);
    });

    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;

      setState(() {
        _newlyReadyNumbers.removeAll(newNumbers);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final ordersStream = FirebaseFirestore.instance
        .collection('orders')
        .where('status', whereIn: ['PREPARING', 'READY'])
        .snapshots();

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A1A),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: ordersStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Text(
                  'Unable to load orders. Please check your connection.',
                  style: TextStyle(color: Colors.white),
                ),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final documents =
                List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
                  snapshot.data?.docs ?? [],
                );

            documents.sort((a, b) {
              final aNumber = (a.data()['queueNumber'] as num?)?.toInt() ?? 0;
              final bNumber = (b.data()['queueNumber'] as num?)?.toInt() ?? 0;
              return aNumber.compareTo(bNumber);
            });

            final preparing = documents
                .where((doc) => doc.data()['status'] == 'PREPARING')
                .map((doc) {
                  final number =
                      (doc.data()['queueNumber'] as num?)?.toInt() ?? 0;
                  return number.toString().padLeft(3, '0');
                })
                .toList();

            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              _updateQueueEstimate(
                documents
                    .where((doc) => doc.data()['status'] == 'PREPARING')
                    .toList(),
              );
            });

            final ready = documents
                .where((doc) => doc.data()['status'] == 'READY')
                .map((doc) {
                  final number =
                      (doc.data()['queueNumber'] as num?)?.toInt() ?? 0;
                  return number.toString().padLeft(3, '0');
                })
                .toList();

            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              _highlightNewReadyNumbers(ready);
            });

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    children: [
                      const Text(
                        'TakoQ',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AiWaitTimeBanner(
                          estimate: _waitTimeEstimate,
                          preparingCount: preparing.length,
                          isLoading: _isEstimating,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'NOW SERVING',
                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 11,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _StatusColumn(
                          title: 'PREPARING',
                          headerColor: const Color(0xFFB45309),
                          numbers: preparing,
                          numberColor: const Color(0xFFB45309),
                        ),
                      ),
                      Expanded(
                        child: _StatusColumn(
                          title: 'READY FOR PICKUP',
                          subtitle: 'PLEASE COLLECT AT COUNTER',
                          headerColor: const Color(0xFF2F6B4F),
                          numbers: ready,
                          numberColor: const Color(0xFF81C784),
                          highlightedNumbers: _newlyReadyNumbers,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatusColumn extends StatelessWidget {
  const _StatusColumn({
    required this.title,
    required this.headerColor,
    required this.numbers,
    required this.numberColor,
    this.subtitle,
    this.highlightedNumbers = const {},
  });

  final String title;
  final String? subtitle;
  final Color headerColor;
  final List<String> numbers;
  final Color numberColor;
  final Set<String> highlightedNumbers;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 90,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            color: headerColor,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFFFFFFF),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else
                  const SizedBox(height: 12),
              ],
            ),
          ),
        ),
        Expanded(
          child: Container(
            color: Colors.black,
            padding: const EdgeInsets.all(12),
            child: numbers.isEmpty
                ? Center(
                    child: Text(
                      '—',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 40,
                      ),
                    ),
                  )
                : GridView.builder(
                    itemCount: numbers.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 1.8,
                        ),
                    itemBuilder: (context, index) {
                      final number = numbers[index];

                      return Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: numberColor,
                            width: highlightedNumbers.contains(number) ? 5 : 2,
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            number,
                            style: TextStyle(
                              color: numberColor,
                              fontSize: 38,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
