// lib/screens/main_scaffold_home.dart
import 'package:caunt_app/db/import_csv.dart';
import 'package:caunt_app/notifications/notification_scheduler.dart';
import 'package:caunt_app/screens/auth/auth_gate.dart';
import 'package:caunt_app/screens/food_search.dart';
import 'package:caunt_app/services/user_session.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../db/database_helper.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:ionicons/ionicons.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await initializeDateFormatting('tr_TR', null);
  await NotificationScheduler.init();
  await UserSession.init();

  final settings = await DatabaseHelper.instance.getReminderSettings();
  if ((settings['water_reminder'] ?? 0) == 1) {
    final mode = settings['reminder_mode'] ?? 'auto';
    if (mode == 'auto') {
      await NotificationScheduler.scheduleAuto(
        start: settings['reminder_start_hour'] ?? 8,
        end: settings['reminder_end_hour'] ?? 23,
        count: settings['reminder_count'] ?? 6,
      );
    } else {
      await NotificationScheduler.scheduleManual(
        settings['reminder_start_hour'] ?? 8,
        settings['reminder_end_hour'] ?? 23,
        settings['reminder_count'] ?? 3,
      );
    }
  }

  final userId = await UserSession.getUserId();
  if (userId == null) print("⚠️ Kullanıcı ID bulunamadı, giriş yapılmalı");

  try {
    await importFoodsFromCSV();
  } catch (e) {
    print('CSV import hatası: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Caunt App',
      theme: ThemeData(
        brightness: Brightness.light,
        primarySwatch: Colors.green,
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.grey[50],
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green[700],
            foregroundColor: Colors.white,
            textStyle:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class HomeContent extends StatefulWidget {
  const HomeContent({super.key});

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  Map<String, double> _summary = {
    'calories': 0,
    'protein': 0,
    'carbs': 0,
    'fat': 0
  };

  List<Map<String, dynamic>> _dailyLogs = [];

  Future<void> _loadData() async {
    final userId = await UserSession.getUserId();
    if (userId == null) return;

    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final s = await DatabaseHelper.instance.getDailySummary(userId, today);
    final logs = await DatabaseHelper.instance.getDailyLogs(userId, today);

    setState(() {
      _summary = s;
      _dailyLogs = logs;
    });
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    String todayStr = DateFormat("d MMMM y", "tr_TR").format(DateTime.now());

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // ÜSTTE TARİH + MAKRO DEĞERLER
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  todayStr,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _macroCard('Protein', _summary['protein'] ?? 0,
                        Colors.orange, Ionicons.egg_outline),
                    _macroCard('Karbonhidrat', _summary['carbs'] ?? 0,
                        Colors.blue, Ionicons.pizza_outline),
                    _macroCard('Yağ', _summary['fat'] ?? 0, Colors.red,
                        Ionicons.flask_outline),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ORTADA BÜYÜK DAİRE
            Expanded(
              child: Center(
                child: Container(
                  width: 260,
                  height: 260,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.green[100],
                    boxShadow: [
                      BoxShadow(
                        color: Colors.green.withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      "toplam kalori:\n${_summary['calories']?.round() ?? 0} kcal",
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87),
                    ),
                  ),
                ),
              ),
            ),

            // ALTTA LİSTE + BUTON
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: _dailyLogs.isEmpty
                        ? const Center(
                            child: Text(
                              "Henüz yemek eklenmedi\nYemek eklemek için butona tıklayın",
                              textAlign: TextAlign.center,
                              style:
                                  TextStyle(fontSize: 16, color: Colors.grey),
                            ),
                          )
                        : ListView.builder(
                            itemCount: _dailyLogs.length,
                            itemBuilder: (context, index) {
                              final log = _dailyLogs[index];
                              return Card(
                                margin: const EdgeInsets.symmetric(vertical: 6),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                child: ListTile(
                                  leading:
                                      const Icon(Ionicons.restaurant_outline),
                                  title: Text(
                                      "${log['food_name'] ?? 'Bilinmeyen'} - ${log['total_calories']?.round() ?? 0} kcal"),
                                  subtitle: Text(
                                      "${log['quantity']} ${log['unit_name']}"),
                                  trailing: IconButton(
                                    icon: const Icon(Ionicons.trash_outline,
                                        color: Colors.red),
                                    onPressed: () async {
                                      await DatabaseHelper.instance
                                          .deleteDailyLog(log['id'] as int);
                                      _loadData();
                                    },
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () async {
                      await Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => const FoodSearchScreen()));
                      _loadData();
                    },
                    icon: const Icon(Ionicons.add_circle_outline),
                    label: const Text("Yemek Ekle"),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                    ),
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _macroCard(String title, double value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(title,
                style: TextStyle(fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text('${value.round()} g',
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: color, fontSize: 16)),
          ],
        ),
      ),
    );
  }
}
