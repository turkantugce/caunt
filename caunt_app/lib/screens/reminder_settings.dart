// lib/screens/reminder_settings.dart
import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../notifications/notification_scheduler.dart';
import 'package:ionicons/ionicons.dart';

class ReminderSettingsScreen extends StatefulWidget {
  const ReminderSettingsScreen({super.key});

  @override
  State<ReminderSettingsScreen> createState() => _ReminderSettingsScreenState();
}

class _ReminderSettingsScreenState extends State<ReminderSettingsScreen> {
  String _mode = 'auto';
  int _count = 6;
  TimeOfDay _start = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 23, minute: 0);
  bool _enabled = false;
  bool _loading = true;

  late TextEditingController _countController;

  @override
  void initState() {
    super.initState();
    _countController = TextEditingController(text: '$_count');
    _load();
  }

  @override
  void dispose() {
    _countController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final s = await DatabaseHelper.instance.getReminderSettings();
    setState(() {
      _enabled = (s['water_reminder'] ?? 0) == 1;
      _mode = (s['reminder_mode'] ?? 'auto') as String;
      _count = (s['reminder_count'] ?? 6) as int;
      int sh = (s['reminder_start_hour'] ?? 8) as int;
      int eh = (s['reminder_end_hour'] ?? 23) as int;
      _start = TimeOfDay(hour: sh, minute: 0);
      _end = TimeOfDay(hour: eh, minute: 0);
      _countController.text = '$_count';
      _loading = false;
    });
  }

  Future<void> _pickStart() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _start,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: TimePickerThemeData(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (t != null) setState(() => _start = t);
  }

  Future<void> _pickEnd() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _end,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: TimePickerThemeData(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (t != null) setState(() => _end = t);
  }

  Future<void> _save() async {
    setState(() => _loading = true);
    final settings = {
      'water_reminder': _enabled ? 1 : 0,
      'reminder_mode': _mode,
      'reminder_count': _count,
      'reminder_start_hour': _start.hour,
      'reminder_end_hour': _end.hour,
    };
    await DatabaseHelper.instance.setReminderSettings(settings);

    if (_enabled) {
      if (_mode == 'auto') {
        await NotificationScheduler.scheduleAuto(
          start: _start.hour,
          end: _end.hour,
          count: _count,
        );
      } else {
        await NotificationScheduler.scheduleManual(
          _start.hour,
          _end.hour,
          _count,
        );
      }
    } else {
      await NotificationScheduler.cancelWaterReminders();
    }

    setState(() => _loading = false);
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Ionicons.checkmark_circle, color: Colors.white),
              const SizedBox(width: 12),
              const Text('Hatırlatıcı ayarları kaydedildi'),
            ],
          ),
          backgroundColor: Colors.green[700],
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Hatırlatıcı Ayarları',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Hatırlatıcı Durumu
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: SwitchListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              secondary: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _enabled ? Colors.blue[50] : Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Ionicons.water,
                  color: _enabled ? Colors.blue[700] : Colors.grey[600],
                ),
              ),
              title: const Text(
                'Hatırlatıcı açık',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'Su içmeyi hatırlat',
                style: TextStyle(color: Colors.grey[600], fontSize: 13),
              ),
              value: _enabled,
              activeColor: Colors.blue[700],
              onChanged: (v) => setState(() => _enabled = v),
            ),
          ),
          const SizedBox(height: 24),

          // Mod Seçimi
          Text(
            'Hatırlatıcı Modu',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                RadioListTile<String>(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  title: const Text(
                    'Otomatik',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${_start.format(context)} — ${_end.format(context)} arası, $_count bildirim',
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                  value: 'auto',
                  groupValue: _mode,
                  activeColor: Colors.blue[700],
                  onChanged: (v) => setState(() => _mode = v!),
                ),
                Divider(height: 1, color: Colors.grey[200]),
                RadioListTile<String>(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  title: const Text(
                    'Manuel',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Saatleri ve bildirim sayısını seç',
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                  value: 'manual',
                  groupValue: _mode,
                  activeColor: Colors.blue[700],
                  onChanged: (v) => setState(() => _mode = v!),
                ),
              ],
            ),
          ),

          // Manuel Ayarlar
          if (_mode == 'manual') ...[
            const SizedBox(height: 24),
            Text(
              'Manuel Ayarlar',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Günde kaç bildirim?',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _countController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.grey[50],
                      prefixIcon:
                          Icon(Ionicons.notifications, color: Colors.grey[600]),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.blue[700]!),
                      ),
                    ),
                    onChanged: (v) => _count = int.tryParse(v) ?? _count,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Başlangıç',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[700],
                              ),
                            ),
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: _pickStart,
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.grey[50],
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey[300]!),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _start.format(context),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Icon(Ionicons.time,
                                        color: Colors.grey[600], size: 20),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bitiş',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[700],
                              ),
                            ),
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: _pickEnd,
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.grey[50],
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey[300]!),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _end.format(context),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Icon(Ionicons.time,
                                        color: Colors.grey[600], size: 20),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 32),
          // Kaydet Butonu
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue[700],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              onPressed: _save,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Ionicons.save_outline),
                  SizedBox(width: 8),
                  Text(
                    'Kaydet',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
