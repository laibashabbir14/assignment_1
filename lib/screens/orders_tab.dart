import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// The Orders tab: all-time purchase summary, products bought and order history.
class OrdersTab extends StatefulWidget {
  const OrdersTab({super.key});

  @override
  State<OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends State<OrdersTab> {
  // Only this user's orders. Sorted in the app, so no Firestore index is needed.
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _orders = FirebaseFirestore
      .instance
      .collection('orders')
      .where('userId', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
      .snapshots();

  static int _int(Object? value) => (value as num?)?.toInt() ?? 0;

  // createdAt is empty for a moment right after ordering (server timestamp).
  static DateTime _date(Map<String, dynamic> order) =>
      (order['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();

  static List<Map<String, dynamic>> _items(Map<String, dynamic> order) =>
      (order['items'] as List? ?? [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _orders,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Could not load your orders.'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs.toList()
          ..sort((a, b) => _date(b.data()).compareTo(_date(a.data())));
        if (docs.isEmpty) {
          return const Center(child: Text('You have no orders yet.'));
        }

        var spent = 0;
        var itemCount = 0;
        final quantities = <String, int>{}; // product id -> total quantity
        final amounts = <String, int>{}; // product id -> total money
        final titles = <String, String>{};
        for (final doc in docs) {
          spent += _int(doc.data()['total']);
          for (final item in _items(doc.data())) {
            final id = item['productId']?.toString() ?? '';
            final quantity = _int(item['quantity']);
            itemCount += quantity;
            quantities[id] = (quantities[id] ?? 0) + quantity;
            amounts[id] = (amounts[id] ?? 0) + _int(item['price']) * quantity;
            titles.putIfAbsent(id, () => item['title']?.toString() ?? 'Product');
          }
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _heading('All-time purchases'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _row('Total spent (incl. delivery)', 'Rs $spent'),
                    _row('Orders', '${docs.length}'),
                    _row('Items bought', '$itemCount'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _heading('Products bought'),
            Card(
              child: Column(
                children: [
                  for (final id in quantities.keys)
                    ListTile(
                      title: Text(titles[id]!),
                      subtitle: Text('Quantity: ${quantities[id]}'),
                      trailing: Text('Rs ${amounts[id]}'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _heading('Order history'),
            for (final doc in docs) _orderCard(context, doc.id, doc.data()),
          ],
        );
      },
    );
  }

  Widget _orderCard(BuildContext context, String id, Map<String, dynamic> order) {
    final date = MaterialLocalizations.of(context).formatMediumDate(_date(order));
    return Card(
      child: ExpansionTile(
        key: PageStorageKey(id),
        title: Text('Rs ${_int(order['total'])}',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('$date • ${order['status'] ?? 'placed'}\nID: $id'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          for (final item in _items(order))
            _row('${item['title'] ?? 'Product'} x ${_int(item['quantity'])}',
                'Rs ${_int(item['price']) * _int(item['quantity'])}'),
          _row('Delivery', 'Rs ${_int(order['deliveryFee'])}'),
        ],
      ),
    );
  }

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      );

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            const SizedBox(width: 8),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      );
}
