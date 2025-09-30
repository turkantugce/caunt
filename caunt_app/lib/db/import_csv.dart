// lib/db/import_csv.dart
import 'dart:async';
import 'package:flutter/services.dart' show rootBundle;
import 'package:csv/csv.dart';
import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';

double _toDouble(dynamic v) {
  if (v == null) return 0.0;
  if (v is double) return v;
  if (v is int) return v.toDouble();
  final s = v.toString().replaceAll(',', '.');
  return double.tryParse(s) ?? 0.0;
}

// Category cache helper: name -> id
Future<int> _getOrCreateCategoryId(
    Database db, Map<String, int> cache, String? catName) async {
  if (catName == null || catName.trim().isEmpty) return 0;
  final lower = catName.trim();
  if (cache.containsKey(lower)) return cache[lower]!;
  final res = await db.query('Categories',
      where: 'name = ?', whereArgs: [lower], limit: 1);
  if (res.isNotEmpty) {
    final id = res.first['id'] as int;
    cache[lower] = id;
    return id;
  }
  final id = await db.insert('Categories', {'name': lower});
  cache[lower] = id;
  return id;
}

Future<void> importFoodsFromCSV(
    {Function(int processed, int total)? onProgress}) async {
  final db = await DatabaseHelper.instance.database;

  // 1) Eğer Foods tablosunda veri varsa importu atla (bir daha import olmayacak)
  final countRes = await db.rawQuery('SELECT COUNT(1) as c FROM Foods');
  final existing = (countRes.first['c'] as num).toInt();
  if (existing > 10) {
    print('Foods tablosu zaten dolu (count=$existing). Import atlandı.');
    return;
  }

  // 2) CSV oku
  final csvString = await rootBundle.loadString('assets/usda.csv');
  final rows = const CsvToListConverter(eol: '\n').convert(csvString);

  if (rows.isEmpty) {
    print('CSV boş.');
    return;
  }

  // 3) Başlığı çöz
  final headers = rows.first.map((h) => h.toString().trim()).toList();
  final indexOf = (String name) {
    final i = headers.indexWhere((h) => h.toLowerCase() == name.toLowerCase());
    return i;
  };

  final idxFoodItem = indexOf('Food_Item');
  final idxCategory = indexOf('Category');
  final idxProtein = indexOf('Protein_g_per_100g');
  final idxCalories = indexOf('Calories_per_100g');
  final idxFat = indexOf('Fat_g_per_100g');
  final idxCarbs = indexOf('Carbs_g_per_100g');
  final idxFiber = indexOf('Fiber_g_per_100g');
  final idxSugar = indexOf('Sugar_g_per_100g');

  // 4) Hazır batch ile ekle (bellek/sürücü koruması için chunk)
  final total = rows.length - 1;
  int processed = 0;
  final batchSize = 500;
  var batch = db.batch();
  final categoryCache = <String, int>{};

  for (int r = 1; r < rows.length; r++) {
    final row = rows[r];
    if (row.length <= idxFoodItem) continue;
    final name = row[idxFoodItem].toString();
    final categoryName = (idxCategory >= 0 && row.length > idxCategory)
        ? row[idxCategory].toString()
        : null;

    final calories = (idxCalories >= 0 && row.length > idxCalories)
        ? _toDouble(row[idxCalories])
        : 0.0;
    final protein = (idxProtein >= 0 && row.length > idxProtein)
        ? _toDouble(row[idxProtein])
        : 0.0;
    final fat =
        (idxFat >= 0 && row.length > idxFat) ? _toDouble(row[idxFat]) : 0.0;
    final carbs = (idxCarbs >= 0 && row.length > idxCarbs)
        ? _toDouble(row[idxCarbs])
        : 0.0;
    final fiber = (idxFiber >= 0 && row.length > idxFiber)
        ? _toDouble(row[idxFiber])
        : 0.0;
    final sugar = (idxSugar >= 0 && row.length > idxSugar)
        ? _toDouble(row[idxSugar])
        : 0.0;

    // category id (create if not exist)
    final catId = await _getOrCreateCategoryId(db, categoryCache, categoryName);

    batch.insert('Foods', {
      'name': name,
      'category_id': (catId == 0 ? null : catId),
      'calories': calories,
      'protein': protein,
      'fat': fat,
      'carbs': carbs,
      'fiber': fiber,
      'sugar': sugar,
      'serving_size': '100g'
    });

    processed++;

    // commit chunk
    if (processed % batchSize == 0) {
      await batch.commit(noResult: true);
      batch = db.batch();
      if (onProgress != null) onProgress(processed, total);
    }
  }

  // kalanları commit et
  await batch.commit(noResult: true);
  if (onProgress != null) onProgress(processed, total);

  print('CSV import tamamlandı: $processed kayıt eklendi.');
}
