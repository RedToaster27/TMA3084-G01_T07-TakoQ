import '../services/gemini_wait_time_service.dart';
import '../widgets/ai_wait_time_banner.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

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

  Future<void> _markCollected(String orderId) async {
    await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
      'status': 'COLLECTED',
      'collectedAt': FieldValue.serverTimestamp(),
    });
  }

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

    final estimate = await _geminiService.estimateQueue(
      ordersInQueue: docs.length,
      totalItems: totalItems,
    );

    if (!mounted) return;

    setState(() {
      _waitTimeEstimate = estimate;
      _isEstimating = false;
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

            final List<QueryDocumentSnapshot<Map<String, dynamic>>> documents =
                List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
                  snapshot.data?.docs ?? [],
                );
            // Sort orders by queue number.
            documents.sort((a, b) {
              final aNumber = (a.data()['queueNumber'] as num?)?.toInt() ?? 0;
              final bNumber = (b.data()['queueNumber'] as num?)?.toInt() ?? 0;

              return aNumber.compareTo(bNumber);
            });

            // PREPARING queue numbers.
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

            // READY orders, retaining their Firestore document IDs.
            final ready = documents
                .where((doc) => doc.data()['status'] == 'READY')
                .map((doc) {
                  final number =
                      (doc.data()['queueNumber'] as num?)?.toInt() ?? 0;

                  return {
                    'id': doc.id,
                    'number': number.toString().padLeft(3, '0'),
                  };
                })
                .toList();

            return Column(
              children: [
                // TakoQ Header and AI Estimate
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

                // Preparing and Ready Sections
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _StatusColumn(
                          title: 'PREPARING',
                          headerColor: const Color(0xFFE87524),
                          numbers: preparing,
                          numberColor: const Color(0xFFE87524),
                        ),
                      ),
                      Expanded(
                        child: _StatusColumn(
                          title: 'READY FOR PICKUP',
                          subtitle: 'PLEASE COLLECT AT COUNTER',
                          numbers: ready,
                          numberColor: const Color(0xFF81C784),
                          headerColor: const Color(0xFF2F6B4F),
                          onDoubleTap: (orderId) async {
                            await _markCollected(orderId);
                          },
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
    this.onDoubleTap,
  });

  final String title;
  final String? subtitle;
  final Color headerColor;
  final List<dynamic> numbers;
  final Color numberColor;
  final Future<void> Function(String orderId)? onDoubleTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Equal header width and height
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
                      color: Colors.white70,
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

        // Table-style queue number grid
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
                      final item = numbers[index];

                      final isReady = item is Map<String, dynamic>;

                      final number = isReady
                          ? item['number'] as String
                          : item as String;

                      final orderId = isReady ? item['id'] as String : null;

                      final queueCard = Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: numberColor, width: 2),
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

                      // Only READY numbers can be double-clicked.
                      if (isReady && onDoubleTap != null) {
                        return GestureDetector(
                          onDoubleTap: () async {
                            try {
                              await onDoubleTap!(orderId!);
                            } catch (error) {
                              if (!context.mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Unable to confirm collection. Please try again.',
                                  ),
                                ),
                              );
                            }
                          },
                          child: queueCard,
                        );
                      }

                      return queueCard;
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
