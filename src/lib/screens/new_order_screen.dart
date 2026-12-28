import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../services/firestore_order_service.dart';
import '../services/gemini_wait_time_service.dart';
import '../theme/takoq_theme.dart';
import '../utils/queue_formatter.dart';
import '../widgets/ai_wait_time_banner.dart';

class _MenuItemSpec {
  const _MenuItemSpec({
    required this.name,
    required this.piecesLabel,
    required this.unitPriceRm,
    required this.badgeColor,
  });

  final String name;
  final String piecesLabel;
  final int unitPriceRm;
  final Color badgeColor;
}

class NewOrderScreen extends StatefulWidget {
  const NewOrderScreen({super.key});

  @override
  State<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends State<NewOrderScreen> {
  static const List<_MenuItemSpec> _menuItems = <_MenuItemSpec>[
    _MenuItemSpec(
      name: 'Takoyaki Original',
      piecesLabel: '6 pieces',
      unitPriceRm: 8,
      badgeColor: TakoQColors.accentOrange,
    ),
    _MenuItemSpec(
      name: 'Cheese Takoyaki',
      piecesLabel: '6 pieces',
      unitPriceRm: 10,
      badgeColor: TakoQColors.preparing,
    ),
    _MenuItemSpec(
      name: 'Spicy Mentai',
      piecesLabel: '6 pieces',
      unitPriceRm: 11,
      badgeColor: TakoQColors.accentOrange,
    ),
    _MenuItemSpec(
      name: 'TakoQ Combo',
      piecesLabel: '12 pieces',
      unitPriceRm: 18,
      badgeColor: TakoQColors.primaryGreen,
    ),
  ];

  final TextEditingController _customerNameController = TextEditingController();
  FirestoreOrderService get _orderService => FirestoreOrderService();
  GeminiWaitTimeService get _waitTimeService => GeminiWaitTimeService();

  final Map<String, int> _quantities = <String, int>{
    for (final item in _menuItems) item.name: 0,
  };

  bool _isSubmitting = false;
  bool _isLoadingWaitTime = false;
  int _preparingCount = 0;
  WaitTimeEstimate _waitEstimate = GeminiWaitTimeService.fallback;
  String? _lastCreatedBanner;

  int get _totalItems =>
      _quantities.values.fold(0, (totalQty, qty) => totalQty + qty);

  int get _totalAmountRm {
    var total = 0;
    for (final item in _menuItems) {
      total += item.unitPriceRm * (_quantities[item.name] ?? 0);
    }
    return total;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshWaitTimeEstimate();
    });
  }

  @override
  void dispose() {
    _customerNameController.dispose();
    super.dispose();
  }

  Future<void> _refreshWaitTimeEstimate() async {
    if (Firebase.apps.isEmpty) return;
    setState(() => _isLoadingWaitTime = true);
    var ordersAhead = 0;
    try {
      final preparingSnap = await FirebaseFirestore.instance
          .collection('orders')
          .where('status', isEqualTo: 'PREPARING')
          .get();
      ordersAhead = preparingSnap.docs.length;
    } catch (_) {
      ordersAhead = 0;
    }
    final estimate = await _waitTimeService.estimate(
      ordersAhead: ordersAhead,
      itemCount: _totalItems,
    );
    if (!mounted) return;
    final cleanLabel = estimate.isLive
        ? estimate.label
        : GeminiWaitTimeService.fallback.label;
    setState(() {
      _preparingCount = ordersAhead;
      _waitEstimate = WaitTimeEstimate(
        label: cleanLabel,
        isLive: estimate.isLive,
      );
      _isLoadingWaitTime = false;
    });
  }

  void _changeQuantity(String itemName, int delta) {
    final current = _quantities[itemName] ?? 0;
    final next = current + delta;
    if (next < 0) return;

    setState(() {
      _quantities[itemName] = next;
    });
    _refreshWaitTimeEstimate();
  }

  Future<void> _submitOrder() async {
    if (_isSubmitting) return;

    final selectedItems = [
      for (final item in _menuItems)
        if ((_quantities[item.name] ?? 0) > 0)
          <String, dynamic>{
            'name': item.name,
            'qty': _quantities[item.name]!,
            'unitPrice': item.unitPriceRm,
          },
    ];

    if (selectedItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one takoyaki item.'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final trimmedName = _customerNameController.text.trim();
      final int queueNo = await _orderService.createOrder(
        customerName: trimmedName.isEmpty ? null : trimmedName,
        items: selectedItems,
      );

      if (!mounted) return;

      final formattedNo = formatQueueNo(queueNo);
      setState(() {
        for (final key in _quantities.keys) {
          _quantities[key] = 0;
        }
        _customerNameController.clear();
        _lastCreatedBanner = 'Order $formattedNo created • Status: PREPARING';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order $formattedNo created (PREPARING).')),
      );

      await _refreshWaitTimeEstimate();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not create order: $e')));
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_lastCreatedBanner != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: TakoQColors.bannerMint,
                    borderRadius: BorderRadius.circular(TakoQRadii.card),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        color: TakoQColors.primaryGreen,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _lastCreatedBanner!,
                          style: const TextStyle(
                            color: TakoQColors.primaryGreen,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Wrap(
                spacing: 16,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.start,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ORDER MANAGEMENT',
                        style: TextStyle(
                          color: TakoQColors.primaryGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'New Order',
                        style: TextStyle(
                          color: TakoQColors.textPrimary,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Create an order and send it directly to the kitchen.',
                        style: TextStyle(
                          color: TakoQColors.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const _QueuePreviewCard(),
                ],
              ),
              const SizedBox(height: 18),
              AiWaitTimeBanner(
                estimate: _waitEstimate,
                preparingCount: _preparingCount,
                isLoading: _isLoadingWaitTime,
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: TakoQColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(TakoQRadii.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Customer name',
                          style: TextStyle(
                            color: TakoQColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: TakoQColors.scaffoldCream,
                            borderRadius: BorderRadius.circular(
                              TakoQRadii.pill,
                            ),
                          ),
                          child: const Text(
                            'OPTIONAL',
                            style: TextStyle(
                              color: TakoQColors.textSecondary,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _customerNameController,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        hintText: 'e.g. John',
                        filled: true,
                        fillColor: TakoQColors.surfaceWhite,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(TakoQRadii.input),
                          borderSide: const BorderSide(
                            color: TakoQColors.scaffoldCream,
                            width: 1.5,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(TakoQRadii.input),
                          borderSide: const BorderSide(
                            color: TakoQColors.primaryGreen,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Select items',
                              style: TextStyle(
                                color: TakoQColors.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Tap + to add an item to the order',
                              style: TextStyle(
                                color: TakoQColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: TakoQColors.bannerMint,
                            borderRadius: BorderRadius.circular(
                              TakoQRadii.pill,
                            ),
                          ),
                          child: Text(
                            '$_totalItems items selected',
                            style: const TextStyle(
                              color: TakoQColors.primaryGreen,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 760;
                        const spacing = 14.0;
                        final cardWidth = isWide
                            ? (constraints.maxWidth - spacing * 3) / 4
                            : (constraints.maxWidth - spacing) / 2;

                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            for (final item in _menuItems)
                              SizedBox(
                                width: cardWidth < 160
                                    ? constraints.maxWidth
                                    : cardWidth,
                                child: _MenuCardTile(
                                  item: item,
                                  quantity: _quantities[item.name] ?? 0,
                                  onDecrement: () =>
                                      _changeQuantity(item.name, -1),
                                  onIncrement: () =>
                                      _changeQuantity(item.name, 1),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 52,
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _submitOrder,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: TakoQColors.primaryGreen,
                          foregroundColor: TakoQColors.surfaceWhite,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              TakoQRadii.button,
                            ),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: TakoQColors.surfaceWhite,
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Text(
                                      'CONFIRM & SEND TO KITCHEN • RM$_totalAmountRm',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: TakoQColors.surfaceWhite,
                                      borderRadius: BorderRadius.circular(
                                        TakoQRadii.pill,
                                      ),
                                    ),
                                    child: Text(
                                      '$_totalItems',
                                      style: const TextStyle(
                                        color: TakoQColors.primaryGreen,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QueuePreviewCard extends StatelessWidget {
  const _QueuePreviewCard();

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: TakoQColors.surfaceWhite,
          borderRadius: BorderRadius.circular(TakoQRadii.card),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Auto-generated',
                  style: TextStyle(
                    color: TakoQColors.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
                Text(
                  'queue no.',
                  style: TextStyle(
                    color: TakoQColors.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Text(
              formatQueueNo(1),
              style: const TextStyle(
                color: TakoQColors.accentOrange,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
    }

    final counterDoc = FirebaseFirestore.instance
        .collection('counters')
        .doc('queue')
        .snapshots();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: TakoQColors.surfaceWhite,
        borderRadius: BorderRadius.circular(TakoQRadii.card),
      ),
      child: StreamBuilder<DocumentSnapshot<Object?>>(
        stream: counterDoc,
        builder: (context, snapshot) {
          final rawData = snapshot.data?.data();
          final data = rawData is Map<String, dynamic> ? rawData : null;
          final current = (data?['current'] as num?)?.toInt() ?? 0;
          final nextNo = formatQueueNo(current + 1);

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Auto-generated',
                    style: TextStyle(
                      color: TakoQColors.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                  Text(
                    'queue no.',
                    style: TextStyle(
                      color: TakoQColors.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                nextNo,
                style: const TextStyle(
                  color: TakoQColors.accentOrange,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MenuCardTile extends StatelessWidget {
  const _MenuCardTile({
    required this.item,
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
  });

  final _MenuItemSpec item;
  final int quantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final isSelected = quantity > 0;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: TakoQColors.surfaceWhite,
        borderRadius: BorderRadius.circular(TakoQRadii.card),
        border: Border.all(
          color: isSelected
              ? TakoQColors.primaryGreen
              : TakoQColors.scaffoldCream,
          width: isSelected ? 1.8 : 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 92,
            decoration: BoxDecoration(
              color: TakoQColors.scaffoldCream,
              borderRadius: BorderRadius.circular(TakoQRadii.button),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                3,
                (_) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: item.badgeColor,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: TakoQColors.surfaceWhite,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  item.name,
                  style: const TextStyle(
                    color: TakoQColors.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'RM ${item.unitPriceRm}',
                style: const TextStyle(
                  color: TakoQColors.primaryGreen,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            item.piecesLabel,
            style: const TextStyle(
              color: TakoQColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 48,
            decoration: BoxDecoration(
              color: TakoQColors.scaffoldCream,
              borderRadius: BorderRadius.circular(TakoQRadii.button),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Semantics(
                  label: 'Decrease quantity',
                  button: true,
                  child: IconButton(
                    tooltip: 'Decrease quantity',
                    style: IconButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      fixedSize: const Size(48, 48),
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: quantity > 0 ? onDecrement : null,
                    icon: const Icon(Icons.remove, size: 18),
                    color: TakoQColors.textPrimary,
                  ),
                ),
                Text(
                  '$quantity',
                  style: const TextStyle(
                    color: TakoQColors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Semantics(
                  label: 'Increase quantity',
                  button: true,
                  child: IconButton(
                    tooltip: 'Increase quantity',
                    style: IconButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      fixedSize: const Size(48, 48),
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: onIncrement,
                    icon: const Icon(Icons.add, size: 18),
                    color: TakoQColors.primaryGreen,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
