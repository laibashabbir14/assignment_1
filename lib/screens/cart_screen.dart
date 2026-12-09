import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'checkout_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  CollectionReference<Map<String, dynamic>> _cartRef() {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return FirebaseFirestore.instance.collection('carts').doc(uid).collection('items');
  }

  Future<void> _setQuantity(String id, int quantity) async {
    final ref = _cartRef().doc(id);
    if (quantity < 1) {
      await ref.delete();
    } else {
      await ref.update({'quantity': quantity});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Cart')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _cartRef().snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Could not load your cart.'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) return const Center(child: Text('Your cart is empty'));
          var subtotal = 0;
          for (final doc in docs) {
            final d = doc.data();
            subtotal += ((d['price'] as num?)?.toInt() ?? 0) *
              ((d['quantity'] as num?)?.toInt() ?? 1);
          }
          final delivery = subtotal >= 5000 ? 0 : 200;
          final total = subtotal + delivery;

          return Column(
            children: [
              Expanded(child: ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: docs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final d = doc.data();
                  final title = d['title']?.toString() ?? 'Product';
                  final price = (d['price'] as num?)?.toInt() ?? 0;
                  final qty = (d['quantity'] as num?)?.toInt() ?? 1;
                  final image = d['imageUrl']?.toString() ?? '';
                  return Card(child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(children: [
                      ClipRRect(borderRadius: BorderRadius.circular(8),
                        child: SizedBox(width: 72, height: 72,
                          child: image.isEmpty
                            ? const ColoredBox(color: Color(0xFFE9DED3),
                                child: Icon(Icons.shopping_bag_outlined))
                            : Image.network(image, fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const ColoredBox(
                                  color: Color(0xFFE9DED3),
                                  child: Icon(Icons.image_not_supported_outlined))))),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text('Rs ${price * qty}',
                            style: const TextStyle(color: Color(0xFFA66F4D), fontWeight: FontWeight.w600)),
                          TextButton(
                            style: TextButton.styleFrom(padding: EdgeInsets.zero,
                              minimumSize: const Size(40, 28), alignment: Alignment.centerLeft),
                            onPressed: () => _setQuantity(doc.id, 0),
                            child: const Text('Remove')),
                        ])),
                      IconButton(
                        onPressed: qty > 1 ? () => _setQuantity(doc.id, qty - 1) : null,
                        icon: const Icon(Icons.remove_circle_outline)),
                      Text('$qty', style: const TextStyle(fontWeight: FontWeight.bold)),
                      IconButton(
                        onPressed: () => _setQuantity(doc.id, qty + 1),
                        icon: const Icon(Icons.add_circle_outline)),
                    ]),
                  ));
                },
              )),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _totalRow('Subtotal', 'Rs $subtotal'),
                  const SizedBox(height: 6),
                  _totalRow('Delivery', delivery == 0 ? 'Free' : 'Rs $delivery'),
                  const Divider(height: 18),
                  _totalRow('Total', 'Rs $total', bold: true),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => const CheckoutScreen())),
                    child: const Text('CHECKOUT'),
                  ),
                ]),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _totalRow(String label, String value, {bool bold = false}) {
    final style = TextStyle(fontSize: bold ? 18 : 15,
      fontWeight: bold ? FontWeight.bold : FontWeight.normal);
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [Text(label, style: style), Text(value, style: style)]);
  }
}
