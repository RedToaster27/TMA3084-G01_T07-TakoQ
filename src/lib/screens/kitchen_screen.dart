import '../services/gemini_wait_time_service.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/firestore_order_service.dart';
import '../theme/takoq_theme.dart';
import '../utils/queue_formatter.dart';
import '../widgets/ai_wait_time_banner.dart';

class KitchenScreen extends StatefulWidget {
  const KitchenScreen({super.key});

  @override
  State<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends State<KitchenScreen> {
  final FirestoreOrderService _orderService = FirestoreOrderService();
  final GeminiWaitTimeService _geminiService = GeminiWaitTimeService();

  final Set<String> _markingIds = <String>{};

  WaitTimeEstimate _waitTimeEstimate = GeminiWaitTimeService.fallback;
  bool _isEstimating = false;
  int? _lastEstimatedQueueSize;

  Future<void> _onMarkReady(String orderId) async {
    if (_markingIds.contains(orderId)) return;
    setState(() => _markingIds.add(orderId));
    try {
      await _orderService.markReady(orderId);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Order marked as READY')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not mark order ready. Try again.')),
      );
    } finally {
      if (mounted) {
        setState(() => _markingIds.remove(orderId));
      }
    }
  }

  String _itemsLabel(dynamic rawItems) {
    if (rawItems is! List || rawItems.isEmpty) return 'No items';
    final parts = <String>[];
    for (final item in rawItems) {
      if (item is! Map) continue;
      final name = (item['name'] as String?) ?? 'Item';
      final qty = item['qty'] ?? item['quantity'] ?? 1;
      parts.add('$name ×$qty');
    }
    return parts.isEmpty ? 'No items' : parts.join(', ');
  }

  String _elapsedLabel(dynamic createdAt) {
    DateTime? created;
    if (createdAt is Timestamp) {
      created = createdAt.toDate();
    } else if (createdAt is DateTime) {
      created = createdAt;
    }
    if (created == null) return 'ELAPSED —';
    final seconds = DateTime.now().difference(created).inSeconds;
    if (seconds < 60) return 'ELAPSED ${seconds}s';
    final minutes = seconds ~/ 60;
    final rem = seconds % 60;
    return 'ELAPSED ${minutes}m ${rem.toString().padLeft(2, '0')}s';
  }

  Future<void> _updateQueueEstimate(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) async {
    if (docs.isEmpty) {
      if (_lastEstimatedQueueSize == 0 && !_isEstimating) {
        return;
      }

      if (!mounted) return;

      setState(() {
        _waitTimeEstimate = GeminiWaitTimeService.fallback;
        _isEstimating = false;
        _lastEstimatedQueueSize = 0;
      });
      return;
    }

    if (_lastEstimatedQueueSize == docs.length || _isEstimating) {
      return;
    }

    _lastEstimatedQueueSize = docs.length;
    setState(() => _isEstimating = true);

    int totalItems = 0;

    for (final doc in docs) {
      final items = doc.data()['items'];

      if (items is List) {
        for (final item in items) {
          if (item is Map) {
            final quantity = item['qty'] ?? item['quantity'] ?? 1;
            totalItems += (quantity as num).toInt();
          }
        }
      }
    }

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

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _orderService.watchPreparingOrders(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Unable to load kitchen orders. Check your connection.',
              style: TextStyle(color: Colors.red),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs =
            snapshot.data?.docs.toList() ??
            <QueryDocumentSnapshot<Map<String, dynamic>>>[];

        docs.sort((a, b) {
          final aNo = (a.data()['queueNumber'] as num?)?.toInt() ?? 0;
          final bNo = (b.data()['queueNumber'] as num?)?.toInt() ?? 0;
          return aNo.compareTo(bNo);
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _updateQueueEstimate(docs);
          }
        });

        return ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          children: [
            const Text(
              'LIVE OPERATIONS',
              style: TextStyle(
                color: TakoQColors.primaryGreen,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Text(
                    'Active Kitchen Orders',
                    style: TextStyle(
                      color: TakoQColors.textPrimary,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: TakoQColors.accentOrange.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(TakoQRadii.pill),
                  ),
                  child: Text(
                    '${docs.length} PREPARING',
                    style: const TextStyle(
                      color: TakoQColors.accentOrange,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Track preparation and move completed orders to pickup.',
              style: TextStyle(color: TakoQColors.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 16),

            AiWaitTimeBanner(
              estimate: _waitTimeEstimate,
              preparingCount: docs.length,
              isLoading: _isEstimating,
            ),
            const SizedBox(height: 20),

            if (docs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text(
                    'No preparing orders yet. Create one from New Order.',
                    style: TextStyle(color: TakoQColors.textSecondary),
                  ),
                ),
              )
            else
              for (final doc in docs)
                _KitchenOrderCard(
                  queueLabel: formatQueueNo(
                    (doc.data()['queueNumber'] as num?)?.toInt() ?? 0,
                  ),
                  customerName:
                      (doc.data()['customerName'] as String?)
                              ?.trim()
                              .isNotEmpty ==
                          true
                      ? (doc.data()['customerName'] as String)
                      : 'Walk-in',
                  itemsLabel: _itemsLabel(doc.data()['items']),
                  elapsedLabel: _elapsedLabel(doc.data()['createdAt']),
                  isMarking: _markingIds.contains(doc.id),
                  onMarkReady: () => _onMarkReady(doc.id),
                ),
          ],
        );
      },
    );
  }
}

class _KitchenOrderCard extends StatelessWidget {
  const _KitchenOrderCard({
    required this.queueLabel,
    required this.customerName,
    required this.itemsLabel,
    required this.elapsedLabel,
    required this.isMarking,
    required this.onMarkReady,
  });

  final String queueLabel;
  final String customerName;
  final String itemsLabel;
  final String elapsedLabel;
  final bool isMarking;
  final VoidCallback onMarkReady;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TakoQColors.surfaceWhite,
        borderRadius: BorderRadius.circular(TakoQRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                queueLabel,
                style: const TextStyle(
                  color: TakoQColors.accentOrange,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                elapsedLabel,
                style: const TextStyle(
                  color: TakoQColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            customerName,
            style: const TextStyle(
              color: TakoQColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            itemsLabel,
            style: const TextStyle(
              color: TakoQColors.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: isMarking ? null : onMarkReady,
              style: FilledButton.styleFrom(
                backgroundColor: TakoQColors.primaryGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(TakoQRadii.button),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
                minimumSize: const Size(double.infinity, 48),
              ),
              child: Text(isMarking ? 'UPDATING…' : 'MARK AS READY'),
            ),
          ),
        ],
      ),
    );
  }
}
