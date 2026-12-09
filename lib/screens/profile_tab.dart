import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// The Profile tab: shows the user's email and lets them edit
/// name, phone, city and address (stored in users/{uid}).
class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  final _address = TextEditingController();
  bool _saving = false;

  late final User _user = FirebaseAuth.instance.currentUser!;
  late final DocumentReference<Map<String, dynamic>> _userRef =
      FirebaseFirestore.instance.collection('users').doc(_user.uid);

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _city.dispose();
    _address.dispose();
    super.dispose();
  }

  // Fill the form from Firestore.
  Future<void> _loadProfile() async {
    try {
      final doc = await _userRef.get();
      if (!mounted) return; // the user left this tab
      final data = doc.data() ?? {};
      _name.text = data['name']?.toString() ?? '';
      _phone.text = data['phone']?.toString() ?? '';
      _city.text = data['city']?.toString() ?? '';
      _address.text = data['address']?.toString() ?? '';
    } catch (_) {
      if (!mounted) return;
      _showMessage('Could not load your profile.');
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      // merge: true keeps email and createdAt from sign-up.
      await _userRef.set({
        'name': _name.text.trim(),
        'phone': _phone.text.trim(),
        'city': _city.text.trim(),
        'address': _address.text.trim(),
      }, SetOptions(merge: true));
      if (!mounted) return;
      _showMessage('Profile saved');
    } catch (_) {
      if (!mounted) return;
      _showMessage('Could not save, try again');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Text(_user.email ?? '', style: const TextStyle(fontSize: 16)),
            ),
            const SizedBox(height: 16),
            _field(_name, 'Full name', Icons.person_outline,
                validator: (v) => (v?.trim().isNotEmpty ?? false) ? null : 'Enter your name'),
            _field(_phone, 'Phone (03xxxxxxxxx)', Icons.phone_outlined,
                keyboard: TextInputType.phone,
                validator: (v) => RegExp(r'^03\d{9}$').hasMatch((v ?? '').trim())
                    ? null
                    : '11 digits starting with 03'),
            _field(_city, 'City', Icons.location_city_outlined),
            _field(_address, 'Street address', Icons.home_outlined,
                keyboard: TextInputType.streetAddress),
            const SizedBox(height: 4),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _saving ? null : _saveProfile,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('SAVE PROFILE'),
              ),
            ),
            // Step 4 adds the settings section here.
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController controller, String label, IconData icon,
      {TextInputType keyboard = TextInputType.text,
      String? Function(String?)? validator}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        decoration: InputDecoration(
            labelText: label, prefixIcon: Icon(icon), border: const OutlineInputBorder()),
        validator: validator,
      ),
    );
  }
}
