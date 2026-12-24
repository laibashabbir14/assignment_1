import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'product_detail_screen.dart';

/// The Home tab: greeting + the product grid from Assignment 2.
class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
          builder: (context, snapshot) {
            final name = snapshot.data?.data()?['name'] as String?;
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(name == null ? 'Explore products' : 'Hi, $name! Explore products',
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
              ),
            );
          },
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('products').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(child: Text('Could not load products. Check Firestore rules.'));
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return const Center(child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No products found. Add products to the Firestore products collection.'),
                ));
              }
              return GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2, childAspectRatio: .68,
                  crossAxisSpacing: 12, mainAxisSpacing: 12),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data();
                  final title = data['title']?.toString() ?? 'Product';
                  final price = (data['price'] as num?)?.toInt() ?? 0;
                  final imageUrl = data['imageUrl']?.toString() ?? '';
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    elevation: 2,
                    child: InkWell(
                      onTap: () => Navigator.push(context, MaterialPageRoute(
                        builder: (_) => ProductDetailScreen(productId: doc.id))),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: imageUrl.isEmpty
                            ? const ColoredBox(color: Color(0xFFE9DED3),
                                child: Icon(Icons.shopping_bag_outlined, size: 54, color: Color(0xFF80614F)))
                            : Image.network(imageUrl, fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const ColoredBox(
                                  color: Color(0xFFE9DED3),
                                  child: Icon(Icons.image_not_supported_outlined, size: 48)))),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 9, 10, 3),
                            child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 2, 10, 10),
                            child: Text('Rs $price', style: const TextStyle(
                              color: Color(0xFFA66F4D), fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
