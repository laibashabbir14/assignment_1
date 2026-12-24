import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/location_service.dart';
import '../theme_controller.dart';
import 'location_picker_screen.dart';
import 'login_screen.dart';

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
  DeliveryLocation? _location; // pin saved from Settings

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
      setState(() => _location = DeliveryLocation.fromMap(data['location']));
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

  // Opens the map, then saves the chosen spot for checkout.
  Future<void> _pickLocation() async {
    final picked = await Navigator.push<DeliveryLocation>(
      context,
      MaterialPageRoute(
          builder: (_) => LocationPickerScreen(initialPoint: _location?.point)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _location = picked;
      if (picked.city.isNotEmpty) _city.text = picked.city;
      if (picked.street.isNotEmpty) _address.text = picked.street;
    });
    try {
      // mergeFields replaces the whole location, so no old address is left in it.
      await _userRef.set({
        'location': picked.toMap(),
        if (picked.city.isNotEmpty) 'city': picked.city,
        if (picked.street.isNotEmpty) 'address': picked.street,
      }, SetOptions(mergeFields: [
        'location',
        if (picked.city.isNotEmpty) 'city',
        if (picked.street.isNotEmpty) 'address',
      ]));
      if (!mounted) return;
      _showMessage('Location saved');
    } catch (_) {
      if (mounted) _showMessage('Could not save location, try again');
    }
  }

  // Opens the system share sheet (WhatsApp, Gmail, ...).
  Future<void> _shareApp() async {
    await Share.share('I shop on ShopEase. Try it!');
  }

  // Opens an email app with the address and subject filled in.
  Future<void> _contactSupport() async {
    final mail = Uri.parse('mailto:support@shopease.pk?subject=ShopEase%20help');
    try {
      final opened = await launchUrl(mail);
      if (!opened && mounted) _showMessage('No email app found');
    } catch (_) {
      if (mounted) _showMessage('No email app found');
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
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
            const SizedBox(height: 32),
            const Text('Settings',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            // Dark mode: saved with SharedPreferences inside ThemeController.
            ValueListenableBuilder<ThemeMode>(
              valueListenable: ThemeController.mode,
              builder: (context, mode, _) => SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Dark mode'),
                value: mode == ThemeMode.dark,
                onChanged: (on) => ThemeController.setDark(on),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.map_outlined),
              title: const Text('My location'),
              subtitle: Text(
                _location == null
                    ? 'Set your delivery location on the map'
                    : [_location!.street, _location!.city]
                            .where((part) => part.isNotEmpty)
                            .join(', '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: _pickLocation,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.share_outlined),
              title: const Text('Share ShopEase'),
              onTap: _shareApp,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.support_agent_outlined),
              title: const Text('Contact support'),
              onTap: _contactSupport,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.logout),
              title: const Text('Log out'),
              onTap: _logout,
            ),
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
