import 'package:flutter/material.dart';

import '../services/firestore_order_service.dart';
import '../services/gemini_wait_time_service.dart';
import '../theme/takoq_theme.dart';
import '../utils/queue_formatter.dart';

class _MenuItemSpec {
  const _MenuItemSpec({
    required this.name,
    required this.unitPriceRm,
  });

  final String name;
  final int unitPriceRm;
}

class NewOrderScreen extends StatefulWidget {
  const NewOrderScreen({super.key});

  @override
  State<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends State<NewOrderScreen> {
  static const List<_MenuItemSpec> _menuItems = <_MenuItemSpec>[
    _MenuItemSpec(name: 'Original', unitPriceRm: 8),
    _MenuItemSpec(name: 'Cheese', unitPriceRm: 10),
    _MenuItemSpec(name: 'Spicy Mentai', unitPriceRm: 11),
    _MenuItemSpec(name: 'Combo', unitPriceRm: 18),
  ];

  final TextEditingController _customerNameController = TextEditingController();
  final FirestoreOrderService _orderService = FirestoreOrderService();
  final GeminiWaitTimeService _waitTimeService = GeminiWaitTimeService();

  final Map<String, int> _quantities = <String, int>{
    for (final item in _menuItems) item.name: 0,
  };

  bool _isSubmitting = false;
  bool _isLoadingWaitTime = false;
  WaitTimeEstimate _waitEstimate = const WaitTimeEstimate(
    label: 'Approx. 8-12 minutes',
    isLive: false,
  );
  String? _lastCreatedBanner;

  int get _totalItems =>
      _quantities.values.fold<int>(0, (sum, qty) => sum + qty);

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
    _refreshWaitTimeEstimate();
  }

  @override
  void dispose() {
    _customerNameController.dispose();
    super.dispose();
  }

  Future<void> _refreshWaitTimeEstimate() async {
    setState(() => _isLoadingWaitTime = true);
    final estimate = await _waitTimeService.estimate(
      ordersAhead: 0,
      itemCount: _totalItems,
    );
    if (!mounted) return;
    final cleanLabel = estimate.isLive
        ? estimate.label
        : 'Approx. 8-12 minutes';
    setState(() {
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
            'unitPriceRm': item.unitPriceRm,
            'lineTotalRm': item.unitPriceRm * _quantities[item.name]!,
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
        _lastCreatedBanner =
            'Order $formattedNo created • Status: PREPARING';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Order $formattedNo created (PREPARING).'),
        ),
      );

      await _refreshWaitTimeEstimate();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not create order: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (_lastCreatedBanner != null) ...<Widget>[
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
                    children: <Widget>[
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
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: TakoQColors.bannerMint,
                  borderRadius: BorderRadius.circular(TakoQRadii.card),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.schedule,
                      color: TakoQColors.primaryGreen,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text(
                            'Estimated Wait Time',
                            style: TextStyle(
                              color: TakoQColors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isLoadingWaitTime
                                ? 'Updating estimate...'
                                : _waitEstimate.label,
                            style: const TextStyle(
                              color: TakoQColors.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: TakoQColors.surfaceWhite,
                        borderRadius: BorderRadius.circular(TakoQRadii.pill),
                      ),
                      child: Text(
                        _waitEstimate.isLive ? 'AI Estimate' : 'Standard',
                        style: const TextStyle(
                          color: TakoQColors.primaryGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: TakoQColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(TakoQRadii.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Customer Name (Optional)',
                      style: TextStyle(
                        color: TakoQColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _customerNameController,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        hintText: 'Walk-in customer (optional)',
                        filled: true,
                        fillColor: TakoQColors.scaffoldCream,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(TakoQRadii.input),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: TakoQColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(TakoQRadii.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Takoyaki Menu',
                      style: TextStyle(
                        color: TakoQColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (int i = 0; i < _menuItems.length; i++) ...<Widget>[
                      _MenuItemRow(
                        item: _menuItems[i],
                        quantity: _quantities[_menuItems[i].name] ?? 0,
                        onDecrement: () =>
                            _changeQuantity(_menuItems[i].name, -1),
                        onIncrement: () =>
                            _changeQuantity(_menuItems[i].name, 1),
                      ),
                      if (i < _menuItems.length - 1) const Divider(height: 20),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: TakoQColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(TakoQRadii.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          'Items: $_totalItems',
                          style: const TextStyle(
                            color: TakoQColors.textSecondary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Total: RM$_totalAmountRm',
                          style: const TextStyle(
                            color: TakoQColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _submitOrder,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: TakoQColors.accentOrange,
                          foregroundColor: TakoQColors.surfaceWhite,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              TakoQRadii.button,
                            ),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: TakoQColors.surfaceWhite,
                                ),
                              )
                            : const Text(
                                'Create Order',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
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

class _MenuItemRow extends StatelessWidget {
  const _MenuItemRow({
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
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                item.name,
                style: const TextStyle(
                  color: TakoQColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'RM${item.unitPriceRm}',
                style: const TextStyle(
                  color: TakoQColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: quantity > 0 ? onDecrement : null,
          icon: const Icon(Icons.remove_circle_outline),
          color: TakoQColors.primaryGreen,
        ),
        SizedBox(
          width: 28,
          child: Text(
            '$quantity',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: TakoQColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        IconButton(
          onPressed: onIncrement,
          icon: const Icon(Icons.add_circle_outline),
          color: TakoQColors.primaryGreen,
        ),
      ],
    );
  }
}


