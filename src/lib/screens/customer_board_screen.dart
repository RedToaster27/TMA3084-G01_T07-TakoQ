import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class CustomerBoardScreen extends StatelessWidget {
  const CustomerBoardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Listen directly to Firestore.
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

            final documents = [...(snapshot.data?.docs ?? [])];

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

            // READY queue numbers.
            final ready = documents
                .where((doc) => doc.data()['status'] == 'READY')
                .map((doc) {
                  final number =
                      (doc.data()['queueNumber'] as num?)?.toInt() ?? 0;

                  return number.toString().padLeft(3, '0');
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
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'AI SMART QUEUE ESTIMATE · Approx. 8–12 minutes\n'
                            '(Static for Demo 1 — Gemini later)',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF2F6B4F),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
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
                          headerColor: const Color(0xFF2F6B4F),
                          numbers: ready,
                          numberColor: const Color(0xFF81C784),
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
  });

  final String title;
  final String? subtitle;
  final Color headerColor;
  final List<String> numbers;
  final Color numberColor;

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
                      final number = numbers[index];

                      return Container(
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
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
