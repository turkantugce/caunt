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
    final t = await showTimePicker(context: context, initialTime: _start);
    if (t != null) setState(() => _start = t);
  }

  Future<void> _pickEnd() async {
    final t = await showTimePicker(context: context, initialTime: _end);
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
        const SnackBar(content: Text('Hatırlatıcı ayarları kaydedildi')),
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
      appBar: AppBar(
        title: const Text('Hatırlatıcı Ayarları',
            style: TextStyle(color: Colors.black)),
        backgroundColor: const Color(0xFFF5F5F5),
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 0,
      ),
      backgroundColor: const Color(0xFFF5F5F5),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: SwitchListTile(
                title: const Text('Hatırlatıcı açık'),
                subtitle: const Text('Su içmeyi hatırlat'),
                value: _enabled,
                onChanged: (v) => setState(() => _enabled = v),
                secondary: const Icon(Ionicons.water, color: Colors.blue),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Column(
                children: [
                  RadioListTile<String>(
                    title: const Text('Otomatik'),
                    subtitle:
                        Text('$_start – $_end arasında, $_count bildirim'),
                    value: 'auto',
                    groupValue: _mode,
                    onChanged: (v) => setState(() => _mode = v!),
                  ),
                  const Divider(height: 1),
                  RadioListTile<String>(
                    title: const Text('Manuel'),
                    subtitle: const Text('Saatleri ve bildirim sayısını seç'),
                    value: 'manual',
                    groupValue: _mode,
                    onChanged: (v) => setState(() => _mode = v!),
                  ),
                  if (_mode == 'manual')
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: Column(
                        children: [
                          TextField(
                            decoration: const InputDecoration(
                              labelText: 'Günde kaç bildirim?',
                              prefixIcon: Icon(Ionicons.notifications_outline),
                            ),
                            keyboardType: TextInputType.number,
                            controller: _countController,
                            onChanged: (v) =>
                                _count = int.tryParse(v) ?? _count,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                  child: Text(
                                      'Başlangıç: ${_start.format(context)}')),
                              TextButton(
                                  onPressed: _pickStart,
                                  child: const Text('Seç')),
                            ],
                          ),
                          Row(
                            children: [
                              Expanded(
                                  child:
                                      Text('Bitiş: ${_end.format(context)}')),
                              TextButton(
                                  onPressed: _pickEnd,
                                  child: const Text('Seç')),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Ionicons.save_outline),
                label: const Text('Kaydet'),
                onPressed: _save,
                style: ElevatedButton.styleFrom(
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
