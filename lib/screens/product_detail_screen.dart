import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ProductDetailScreen extends StatefulWidget {
  final String productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int quantity = 1;
  bool adding = false;

  Future<void> _addToCart(Map<String, dynamic> product) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final stock = (product['stock'] as num?)?.toInt() ?? 0;
    if (stock < 1 || quantity > stock) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This product is out of stock.')));
      return;
    }
    setState(() => adding = true);
    try {
      final ref = FirebaseFirestore.instance.collection('carts')
        .doc(uid).collection('items').doc(widget.productId);
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final current = await transaction.get(ref);
        final oldQty = (current.data()?['quantity'] as num?)?.toInt() ?? 0;
        if (oldQty + quantity > stock) {
          throw Exception('Only $stock items are available in stock.');
        }
        transaction.set(ref, {
          'title': product['title'] ?? 'Product',
          'price': (product['price'] as num?)?.toInt() ?? 0,
          'imageUrl': product['imageUrl'] ?? '',
          'quantity': oldQty + quantity,
        }, SetOptions(merge: true));
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Added to cart successfully.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
    } finally {
      if (mounted) setState(() => adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Product Details')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('products').doc(widget.productId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Product not found.'));
          }
          final p = snapshot.data!.data()!;
          final title = p['title']?.toString() ?? 'Product';
          final description = p['description']?.toString() ?? '';
          final imageUrl = p['imageUrl']?.toString() ?? '';
          final price = (p['price'] as num?)?.toInt() ?? 0;
          final stock = (p['stock'] as num?)?.toInt() ?? 0;
          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(height: 270, child: imageUrl.isEmpty
                  ? const ColoredBox(color: Color(0xFFE9DED3),
                      child: Icon(Icons.shopping_bag_outlined, size: 80))
                  : Image.network(imageUrl, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const ColoredBox(
                        color: Color(0xFFE9DED3),
                        child: Icon(Icons.image_not_supported_outlined, size: 70)))),
              ),
              const SizedBox(height: 18),
              Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('Rs $price', style: const TextStyle(fontSize: 21,
                color: Color(0xFFA66F4D), fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(stock < 5 ? 'Only $stock left · ${p['category'] ?? 'General'}'
                : '${p['category'] ?? 'General'} · $stock in stock'),
              const SizedBox(height: 14),
              Text(description, style: const TextStyle(fontSize: 15, height: 1.5)),
              const SizedBox(height: 24),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                IconButton.filledTonal(
                  onPressed: quantity > 1 ? () => setState(() => quantity--) : null,
                  icon: const Icon(Icons.remove)),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Text('$quantity', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
                IconButton.filledTonal(
                  onPressed: quantity < stock ? () => setState(() => quantity++) : null,
                  icon: const Icon(Icons.add)),
              ]),
              const SizedBox(height: 18),
              SizedBox(height: 50, child: ElevatedButton.icon(
                onPressed: adding || stock < 1 ? null : () => _addToCart(p),
                icon: adding ? const SizedBox(width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.shopping_cart_outlined),
                label: Text(stock < 1 ? 'OUT OF STOCK' : 'ADD TO CART'),
              )),
            ],
          );
        },
      ),
    );
  }
}
