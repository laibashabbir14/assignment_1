import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/location_service.dart';
import '../services/order_notifier.dart';
import 'location_picker_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  final _address = TextEditingController();
  bool _loading = false;
  bool _readingCart = true;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _cartDocs = [];
  int _subtotal = 0;
  DeliveryLocation? _location; // map pin sent with the order

  @override
  void initState() {
    super.initState();
    _loadCart();
    _loadSavedDetails();
  }

  @override
  void dispose() {
    _name.dispose(); _phone.dispose(); _city.dispose(); _address.dispose();
    super.dispose();
  }

  Future<void> _loadCart() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final snap = await FirebaseFirestore.instance.collection('carts')
      .doc(uid).collection('items').get();
    if (!mounted) return;
    _cartDocs = snap.docs;
    _subtotal = 0;
    for (final doc in _cartDocs) {
      final data = doc.data();
      _subtotal += ((data['price'] as num?)?.toInt() ?? 0) *
        ((data['quantity'] as num?)?.toInt() ?? 1);
    }
    setState(() => _readingCart = false);
  }

  // Fill empty fields with the details saved in Profile / Settings.
  Future<void> _loadSavedDetails() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (!mounted) return;
      final data = doc.data() ?? {};
      void fill(TextEditingController field, String key) {
        if (field.text.isEmpty) field.text = data[key]?.toString() ?? '';
      }
      fill(_name, 'name');
      fill(_phone, 'phone');
      fill(_city, 'city');
      fill(_address, 'address');
      setState(() => _location ??= DeliveryLocation.fromMap(data['location']));
    } catch (_) {
      // The user can still type the details.
    }
  }

  Future<void> _pickLocation() async {
    final picked = await Navigator.push<DeliveryLocation>(
      context,
      MaterialPageRoute(
          builder: (_) => LocationPickerScreen(initialPoint: _location?.point)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _location = picked;
      // Clear first: an old address must not stay with a new pin.
      _city.text = picked.city;
      _address.text = picked.street;
    });
  }

  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) return;
    if (_cartDocs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your cart is empty.')));
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _loading = true);
    final delivery = _subtotal >= 5000 ? 0 : 200;
    final db = FirebaseFirestore.instance;
    final cartRef = db.collection('carts').doc(user.uid).collection('items');
    final orderRef = db.collection('orders').doc();
    final items = _cartDocs.map((doc) {
      final d = doc.data();
      return {
        'productId': doc.id,
        'title': d['title'] ?? 'Product',
        'price': (d['price'] as num?)?.toInt() ?? 0,
        'quantity': (d['quantity'] as num?)?.toInt() ?? 1,
      };
    }).toList();

    final order = <String, dynamic>{
      'userId': user.uid,
      'items': items,
      'subtotal': _subtotal,
      'deliveryFee': delivery,
      'total': _subtotal + delivery,
      'address': {
        'name': _name.text.trim(),
        'phone': _phone.text.trim(),
        'city': _city.text.trim(),
        'street': _address.text.trim(),
        if (_location != null) 'lat': _location!.point.latitude,
        if (_location != null) 'lng': _location!.point.longitude,
      },
      'paymentMethod': 'COD',
      'status': 'placed',
      'createdAt': FieldValue.serverTimestamp(),
    };

    try {
      final batch = db.batch();
      batch.set(orderRef, order);
      for (final doc in _cartDocs) {
        batch.delete(cartRef.doc(doc.id));
      }
      await batch.commit();
      OrderNotifier.show(orderRef.id); // NEW: notification (never blocks the order)
      if (!mounted) return;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Order placed!'),
          content: Text('Your order ID is:\n${orderRef.id}'),
          actions: [TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text('CONTINUE SHOPPING'))],
        ),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not place order: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final delivery = _subtotal >= 5000 ? 0 : 200;
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: _readingCart
        ? const Center(child: CircularProgressIndicator())
        : _cartDocs.isEmpty
          ? const Center(child: Text('Your cart is empty.'))
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text('Delivery details', style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.location_on_outlined,
                              color: Color(0xFFA66F4D)),
                          title: Text(_location == null
                              ? 'Choose location on map'
                              : 'Location selected'),
                          subtitle: Text(_location == null
                              ? 'Or use your current location'
                              : 'Tap to change'),
                          trailing: const Icon(Icons.map_outlined),
                          onTap: _loading ? null : _pickLocation,
                        ),
                        if (_location != null)
                          TextButton(
                            onPressed: () => setState(() => _location = null),
                            child: const Text('Remove map pin'),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _field(_name, 'Full name', Icons.person_outline),
                  _field(_phone, 'Phone (03xxxxxxxxx)', Icons.phone_outlined,
                    keyboard: TextInputType.phone,
                    validator: (v) => RegExp(r'^03\d{9}$').hasMatch((v ?? '').trim())
                      ? null : 'Enter 11 digits starting with 03'),
                  _field(_city, 'City', Icons.location_city_outlined),
                  _field(_address, 'Street address', Icons.home_outlined, lines: 3),
                  const SizedBox(height: 18),
                  Card(child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Payment method', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      const Row(children: [
                        Icon(Icons.payments_outlined, color: Color(0xFFA66F4D)),
                        SizedBox(width: 8),
                        Text('Cash on Delivery'),
                      ]),
                      const Divider(height: 24),
                      _summaryRow('Items', '${_cartDocs.length}'),
                      _summaryRow('Subtotal', 'Rs $_subtotal'),
                      _summaryRow('Delivery', delivery == 0 ? 'Free' : 'Rs $delivery'),
                      const Divider(),
                      _summaryRow('Total', 'Rs ${_subtotal + delivery}', bold: true),
                    ]),
                  )),
                  const SizedBox(height: 18),
                  SizedBox(height: 50, child: ElevatedButton(
                    onPressed: _loading ? null : _placeOrder,
                    child: _loading
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('PLACE ORDER'),
                  )),
                ],
              ),
            ),
    );
  }

  Widget _field(TextEditingController controller, String label, IconData icon,
      {TextInputType keyboard = TextInputType.text, int lines = 1,
       String? Function(String?)? validator}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller, keyboardType: keyboard, maxLines: lines,
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon),
          border: const OutlineInputBorder()),
        validator: validator ?? (v) =>
          (v?.trim().isNotEmpty ?? false) ? null : 'Please enter $label',
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) {
    final style = TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal,
      fontSize: bold ? 18 : 14);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label, style: style), Text(value, style: style)]),
    );
  }
}
