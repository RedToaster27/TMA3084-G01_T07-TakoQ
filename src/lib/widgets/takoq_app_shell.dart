import 'package:flutter/material.dart';

import '../screens/customer_board_screen.dart';
import '../screens/kitchen_screen.dart';
import '../screens/new_order_screen.dart';
import '../theme/takoq_theme.dart';

class TakoQAppShell extends StatefulWidget {
  const TakoQAppShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<TakoQAppShell> createState() => _TakoQAppShellState();
}

class _TakoQAppShellState extends State<TakoQAppShell> {
  late int _selectedIndex;

  static const List<String> _navLabels = <String>[
    '+ New order',
    'Kitchen orders',
    'Search',
    'TV display',
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  List<Widget> _buildPages() {
    return <Widget>[
      const NewOrderScreen(),
      const KitchenScreen(),
      const _SearchPlaceholderScreen(),
      const CustomerBoardScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final pages = _buildPages();

    return Scaffold(
      backgroundColor: TakoQColors.scaffoldCream,
      appBar: AppBar(
        backgroundColor: TakoQColors.surfaceWhite,
        surfaceTintColor: TakoQColors.surfaceWhite,
        elevation: 0,
        toolbarHeight: 68,
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        title: Row(
          children: <Widget>[
            const _TakoQBrandMark(),
            const SizedBox(width: 24),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: TakoQColors.scaffoldCream,
                      borderRadius: BorderRadius.circular(TakoQRadii.button),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        for (int i = 0; i < _navLabels.length; i++) ...<Widget>[
                          _NavTabButton(
                            label: _navLabels[i],
                            isSelected: _selectedIndex == i,
                            onTap: () => setState(() => _selectedIndex = i),
                          ),
                          if (i < _navLabels.length - 1)
                            const SizedBox(width: 4),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: const <Widget>[
          Padding(
            padding: EdgeInsets.only(right: 20),
            child: _RightChromeBadge(),
          ),
        ],
      ),
      body: pages[_selectedIndex],
    );
  }
}

class _TakoQBrandMark extends StatelessWidget {
  const _TakoQBrandMark();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: TakoQColors.accentOrange,
            borderRadius: BorderRadius.circular(TakoQRadii.pill),
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.lunch_dining,
            color: TakoQColors.surfaceWhite,
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        const Text(
          'TakoQ',
          style: TextStyle(
            color: TakoQColors.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 22,
          ),
        ),
      ],
    );
  }
}

class _NavTabButton extends StatelessWidget {
  const _NavTabButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? TakoQColors.surfaceWhite : Colors.transparent,
      borderRadius: BorderRadius.circular(TakoQRadii.button),
      child: InkWell(
        borderRadius: BorderRadius.circular(TakoQRadii.button),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected
                  ? TakoQColors.primaryGreen
                  : TakoQColors.textPrimary,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 13.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _RightChromeBadge extends StatelessWidget {
  const _RightChromeBadge();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: TakoQColors.bannerMint,
            borderRadius: BorderRadius.circular(TakoQRadii.pill),
          ),
          alignment: Alignment.center,
          child: const Text(
            'ST',
            style: TextStyle(
              color: TakoQColors.primaryGreen,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(width: 10),
        const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Staff Portal',
              style: TextStyle(
                color: TakoQColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            Text(
              'Counter 01',
              style: TextStyle(
                color: TakoQColors.textSecondary,
                fontWeight: FontWeight.w500,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SearchPlaceholderScreen extends StatelessWidget {
  const _SearchPlaceholderScreen();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Find a customer — Search (Placeholder)',
        style: TextStyle(
          color: TakoQColors.textSecondary,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
