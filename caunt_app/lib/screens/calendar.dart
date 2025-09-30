// lib/screens/calendar.dart
import 'package:caunt_app/services/user_session.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ionicons/ionicons.dart';
import '../db/database_helper.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  Map<String, double> _calendarData = {};
  DateTime _selectedDate = DateTime.now();

  Future<void> _loadCalendarData() async {
    final userId = await UserSession.getUserId();
    if (userId == null) return;

    final dates = await DatabaseHelper.instance.getDatesWithData(userId);
    final data = <String, double>{};

    for (final date in dates) {
      final summary =
          await DatabaseHelper.instance.getDailySummary(userId, date);
      data[date] = summary['calories'] ?? 0;
    }

    setState(() => _calendarData = data);
  }

  @override
  void initState() {
    super.initState();
    _loadCalendarData();
  }

  String _formatDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);
  String _displayDate(DateTime date) =>
      DateFormat('d MMMM', 'tr_TR').format(date);

  Future<void> _showDaySummary(DateTime date) async {
    final userId = await UserSession.getUserId();
    if (userId == null) return;

    final summary = await DatabaseHelper.instance
        .getDailySummary(userId, _formatDate(date));

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_displayDate(date),
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(),
            Text("Kalori: ${summary['calories']?.round() ?? 0} kcal"),
            Text("Protein: ${summary['protein']?.round() ?? 0} g"),
            Text("Karbonhidrat: ${summary['carbs']?.round() ?? 0} g"),
            Text("Yağ: ${summary['fat']?.round() ?? 0} g"),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Ionicons.close_outline, color: Colors.black),
                label: const Text(
                  "Kapat",
                  style: TextStyle(color: Colors.black),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dates = _calendarData.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title:
            const Text("Geçmiş Günler", style: TextStyle(color: Colors.black)),
        backgroundColor: const Color(0xFFF5F5F5),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: dates.isEmpty
            ? const Center(
                child: Text(
                  'Henüz kayıtlı veri yok',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              )
            : ListView.builder(
                itemCount: dates.length,
                itemBuilder: (context, index) {
                  final dateStr = dates[index];
                  final date = DateFormat('yyyy-MM-dd').parse(dateStr);
                  final calories = _calendarData[dateStr]?.round() ?? 0;

                  return GestureDetector(
                    onTap: () => _showDaySummary(date),
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border:
                            Border.all(color: Colors.grey.shade300, width: 1),
                        borderRadius: BorderRadius.zero,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Ionicons.calendar_outline,
                                  color: Colors.black54, size: 22),
                              const SizedBox(width: 12),
                              Text(_displayDate(date),
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500)),
                            ],
                          ),
                          Text("$calories kcal",
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 15)),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
