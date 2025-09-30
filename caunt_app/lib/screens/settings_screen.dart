// lib/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:ionicons/ionicons.dart';
import '../db/database_helper.dart';
import 'reminder_settings.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _waterReminder = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final val = await DatabaseHelper.instance.getWaterReminder();
    setState(() => _waterReminder = val);
  }

  Future<void> _toggleWaterReminder(bool v) async {
    setState(() => _loading = true);
    await DatabaseHelper.instance.setWaterReminder(v);
    setState(() {
      _waterReminder = v;
      _loading = false;
    });
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
  }

  Future<void> _changePasswordDialog() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
        ),
        title: const Text('Şifre Değiştir'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: currentCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Mevcut şifre')),
          TextField(
              controller: newCtrl,
              obscureText: true,
              decoration:
                  const InputDecoration(labelText: 'Yeni şifre (min 6)')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('İptal')),
          ElevatedButton(
            onPressed: () async {
              final current = currentCtrl.text.trim();
              final neu = newCtrl.text.trim();
              Navigator.of(context).pop();
              await _changePassword(current, neu);
            },
            child: const Text('Değiştir'),
          )
        ],
      ),
    );
  }

  Future<void> _changePassword(String current, String newPass) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Oturum bulunamadı.')));
      return;
    }
    setState(() => _loading = true);
    try {
      final cred =
          EmailAuthProvider.credential(email: user.email!, password: current);
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPass);
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Şifre başarıyla değiştirildi.')));
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message ?? 'Hata')));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('Ayarlar', style: TextStyle(color: Colors.black)),
        backgroundColor: const Color(0xFFF5F5F5),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (user != null)
              Text(
                'Hesap: ${user.email}',
                style: const TextStyle(fontSize: 16),
              ),
            const SizedBox(height: 24),

            // Su hatırlatıcı satırı
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Su hatırlatıcısı',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                _loading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Switch(
                        value: _waterReminder,
                        onChanged: _toggleWaterReminder,
                      ),
              ],
            ),
            const SizedBox(height: 12),

            // Hatırlatıcı Ayarları
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Ionicons.notifications_outline),
                label: const Text('Hatırlatıcı Ayarları'),
                onPressed: () async {
                  await Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const ReminderSettingsScreen()));
                  _loadSettings();
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.black),
                  shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  foregroundColor: Colors.black,
                  textStyle: const TextStyle(fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Şifre Değiştir
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Ionicons.lock_closed_outline),
                label: const Text('Şifre Değiştir'),
                onPressed: _changePasswordDialog,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.black),
                  shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  foregroundColor: Colors.black,
                  textStyle: const TextStyle(fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Çıkış Yap
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Ionicons.log_out_outline),
                onPressed: _signOut,
                label: const Text('Çıkış Yap'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  textStyle: const TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
