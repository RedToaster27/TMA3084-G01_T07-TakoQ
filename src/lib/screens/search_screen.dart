import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../theme/takoq_theme.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'All';
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _ordersStream =
      FirebaseFirestore.instance.collection('orders').snapshots();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ORDER LOOKUP',
            style: TextStyle(
              color: TakoQColors.primaryGreen,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Find a customer',
            style: TextStyle(
              color: TakoQColors.textPrimary,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Quickly check order status by customer name.',
            style: TextStyle(color: TakoQColors.textSecondary, fontSize: 14),
          ),

          const SizedBox(height: 24),

          TextField(
            controller: _searchController,
            onChanged: (value) {
              setState(() {});
            },
            decoration: InputDecoration(
              hintText: 'Search customer name...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: TakoQColors.surfaceWhite,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(TakoQRadii.input),
                borderSide: BorderSide.none,
              ),
            ),
          ),

          const SizedBox(height: 20),

          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: ['All', 'Preparing', 'Ready'].map((filter) {
              final isSelected = _selectedFilter == filter;
              return ChoiceChip(
                label: Text(filter),
                selected: isSelected,
                selectedColor: TakoQColors.primaryGreen,
                backgroundColor: TakoQColors.surfaceWhite,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : TakoQColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (selected) {
                  setState(() {
                    _selectedFilter = filter;
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 24),

          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _ordersStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text(
                  'Unable to load orders. Please check your connection.',
                  style: TextStyle(color: Colors.red, fontSize: 14),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final searchText = _searchController.text.trim().toLowerCase();
              final filteredOrders = (snapshot.data?.docs ?? []).where((doc) {
                final data = doc.data();
                final name =
                    (data['customerName'] as String? ?? 'Walk-In customer')
                        .toLowerCase();
                final status = (data['status'] as String? ?? 'PREPARING')
                    .toUpperCase();

                final matchesSearch =
                    searchText.isEmpty || name.contains(searchText);
                final isValidStatus =
                    status == 'PREPARING' || status == 'READY';

                final matchesFilter =
                    isValidStatus &&
                    (_selectedFilter == 'All' ||
                        status == _selectedFilter.toUpperCase());

                return matchesSearch && matchesFilter;
              }).toList();

              if (filteredOrders.isEmpty) {
                return const Center(
                  child: Text(
                    'No orders found.',
                    style: TextStyle(
                      color: TakoQColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                );
              }

              return Column(
                children: filteredOrders.map((doc) {
                  final data = doc.data();

                  final name =
                      data['customerName'] as String? ?? 'Walk-In customer';
                  final queueNumber = data['queueNumber'];
                  final orderStatus = (data['status'] as String? ?? 'PREPARING')
                      .toUpperCase();
                  final items = (data['items'] as List<dynamic>?) ?? [];

                  final queueText = queueNumber?.toString() ?? '';
                  final formattedQueue = '#${queueText.padLeft(3, '0')}';
                  final isReady = orderStatus == 'READY';

                  return Card(
                    color: TakoQColors.surfaceWhite,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(TakoQRadii.card),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: TakoQColors.bannerMint,
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: const TextStyle(
                            color: TakoQColors.primaryGreen,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          ...items.map((item) {
                            final itemData = item as Map<String, dynamic>;
                            final itemName =
                                itemData['name'] as String? ?? 'Unknown item.';
                            final quantity = itemData['qty'] ?? 1;

                            return Text(
                              '$quantity x $itemName',
                              style: const TextStyle(
                                color: TakoQColors.textSecondary,
                                fontSize: 13,
                              ),
                            );
                          }),
                          Text(
                            'QUEUE NO. $formattedQueue',
                            style: const TextStyle(
                              color: TakoQColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isReady
                              ? TakoQColors.bannerMint
                              : TakoQColors.accentOrange.withValues(
                                  alpha: 0.12,
                                ),
                          borderRadius: BorderRadius.circular(TakoQRadii.pill),
                        ),
                        child: Text(
                          orderStatus,
                          style: TextStyle(
                            color: isReady
                                ? TakoQColors.ready
                                : TakoQColors.preparing,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
