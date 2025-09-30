import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _db;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB('nutrition.db');
    return _db!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(
      path,
      version: 2, // versiyon 2 oldu
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future _createDB(Database db, int version) async {
    // 1) Categories
    await db.execute('''
      CREATE TABLE Categories(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL
      );
    ''');

    // 2) Foods
    await db.execute('''
      CREATE TABLE Foods(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category_id INTEGER,
        calories REAL,
        protein REAL,
        fat REAL,
        carbs REAL,
        fiber REAL,
        sugar REAL,
        serving_size TEXT,
        FOREIGN KEY(category_id) REFERENCES Categories(id)
      );
    ''');

    // 3) UnitConversions
    await db.execute('''
      CREATE TABLE UnitConversions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        food_id INTEGER,
        unit_name TEXT,
        grams REAL,
        FOREIGN KEY(food_id) REFERENCES Foods(id)
      );
    ''');

    // 4) DailyLogs
    await db.execute('''
      CREATE TABLE DailyLogs(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT,
        date TEXT,
        food_id INTEGER,
        unit_name TEXT,
        quantity REAL,
        total_calories REAL,
        total_protein REAL,
        total_carbs REAL,
        total_fat REAL,
        FOREIGN KEY(food_id) REFERENCES Foods(id)
      );
    ''');

    // 5) Settings (yeni sütunlarla)
    await db.execute('''
      CREATE TABLE Settings(
        id INTEGER PRIMARY KEY,
        water_reminder INTEGER,
        reminder_mode TEXT,
        reminder_count INTEGER,
        reminder_start_hour INTEGER,
        reminder_end_hour INTEGER
      );
    ''');

    // Seed: temel kategoriler
    final categories = [];
    final batch = db.batch();
    for (final c in categories) {
      batch.insert('Categories', {'name': c});
    }
    await batch.commit(noResult: true);
  }

  // onUpgrade: eski DB'den yeniye geçiş
  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      try {
        await db.execute(
            "ALTER TABLE Settings ADD COLUMN reminder_mode TEXT DEFAULT 'auto';");
      } catch (_) {}
      try {
        await db.execute(
            "ALTER TABLE Settings ADD COLUMN reminder_count INTEGER DEFAULT 6;");
      } catch (_) {}
      try {
        await db.execute(
            "ALTER TABLE Settings ADD COLUMN reminder_start_hour INTEGER DEFAULT 8;");
      } catch (_) {}
      try {
        await db.execute(
            "ALTER TABLE Settings ADD COLUMN reminder_end_hour INTEGER DEFAULT 23;");
      } catch (_) {}
    }
  }

  // Settings: sadece su aç/kapa için (eski yöntem)
  Future<int> setWaterReminder(bool enabled) async {
    final db = await instance.database;
    final rows = await db.query('Settings', where: 'id = ?', whereArgs: [1]);
    final value = enabled ? 1 : 0;
    if (rows.isEmpty) {
      return await db.insert('Settings', {'id': 1, 'water_reminder': value});
    } else {
      return await db.update('Settings', {'water_reminder': value},
          where: 'id = ?', whereArgs: [1]);
    }
  }

  Future<bool> getWaterReminder() async {
    final db = await instance.database;
    final rows =
        await db.query('Settings', where: 'id = ?', whereArgs: [1], limit: 1);
    if (rows.isEmpty) return false;
    return (rows.first['water_reminder'] as int) == 1;
  }

  // Yeni: hatırlatıcı ayarlarını al/set
  Future<Map<String, dynamic>> getReminderSettings() async {
    final db = await instance.database;
    final rows =
        await db.query('Settings', where: 'id = ?', whereArgs: [1], limit: 1);
    if (rows.isEmpty) {
      return {
        'water_reminder': 0,
        'reminder_mode': 'auto',
        'reminder_count': 6,
        'reminder_start_hour': 8,
        'reminder_end_hour': 23,
      };
    }
    return rows.first;
  }

  Future<int> setReminderSettings(Map<String, dynamic> settings) async {
    final db = await instance.database;
    final rows =
        await db.query('Settings', where: 'id = ?', whereArgs: [1], limit: 1);
    if (rows.isEmpty) {
      settings['id'] = 1;
      return await db.insert('Settings', settings);
    } else {
      return await db
          .update('Settings', settings, where: 'id = ?', whereArgs: [1]);
    }
  }

  // --- CRUD helpers ---
  Future<int> insertFood(Map<String, dynamic> food) async {
    final db = await instance.database;
    return await db.insert('Foods', food);
  }

  Future<int> insertUnitConversion(Map<String, dynamic> conv) async {
    final db = await instance.database;
    return await db.insert('UnitConversions', conv);
  }

  Future<List<Map<String, dynamic>>> getUnitConversionsForFood(
      int foodId) async {
    final db = await instance.database;
    return await db
        .query('UnitConversions', where: 'food_id = ?', whereArgs: [foodId]);
  }

  Future<int> deleteDailyLog(int logId) async {
    final db = await instance.database;
    return await db.delete('DailyLogs', where: 'id = ?', whereArgs: [logId]);
  }

  Future<List<Map<String, dynamic>>> getDailyLogs(
      String userId, String date) async {
    final db = await instance.database;
    return await db.rawQuery('''
      SELECT dl.*, f.name as food_name 
      FROM DailyLogs dl 
      LEFT JOIN Foods f ON dl.food_id = f.id 
      WHERE dl.user_id = ? AND dl.date = ? 
      ORDER BY dl.id DESC
    ''', [userId, date]);
  }

  Future<List<String>> getDatesWithData(String userId) async {
    final db = await instance.database;
    final res = await db.rawQuery('''
      SELECT DISTINCT date 
      FROM DailyLogs 
      WHERE user_id = ? 
      ORDER BY date DESC
    ''', [userId]);
    return res.map((row) => row['date'] as String).toList();
  }

  Future<int> insertCategory(Map<String, dynamic> cat) async {
    final db = await instance.database;
    return await db.insert('Categories', cat);
  }

  Future<Map<String, dynamic>?> getFoodById(int id) async {
    final db = await instance.database;
    final res = await db.query('Foods', where: 'id = ?', whereArgs: [id]);
    if (res.isEmpty) return null;
    return res.first;
  }

  Future<List<Map<String, dynamic>>> getCategories() async {
    final db = await instance.database;
    return await db.query('Categories', orderBy: 'name');
  }

  Future<List<Map<String, dynamic>>> getFoodsByCategory(int categoryId,
      {int limit = 200}) async {
    final db = await instance.database;
    return await db.query('Foods',
        where: 'category_id = ?', whereArgs: [categoryId], limit: limit);
  }

  // GÜNCELLENDİ: Kategori filtresi eklenmiş arama metodu
  Future<List<Map<String, dynamic>>> searchFoods(String q,
      {int? categoryId, int limit = 100}) async {
    final db = await instance.database;

    if (categoryId != null) {
      // Belirli bir kategoride arama
      return await db.query('Foods',
          where: 'category_id = ? AND name LIKE ?',
          whereArgs: [categoryId, '%$q%'],
          limit: limit);
    } else {
      // Tüm yemeklerde arama
      return await db.query('Foods',
          where: 'name LIKE ?', whereArgs: ['%$q%'], limit: limit);
    }
  }

  Future<double> _getGramsFor(int foodId, String unitName) async {
    final db = await instance.database;
    final res = await db.query('UnitConversions',
        where: 'food_id = ? AND unit_name = ?', whereArgs: [foodId, unitName]);
    if (res.isNotEmpty) return (res.first['grams'] as num).toDouble();

    final defaults = {
      'kase': 250.0,
      'bardak': 200.0,
      'yemek kaşığı': 15.0,
      'tatlı kaşığı': 5.0,
      'adet': 100.0,
      'gram': 1.0
    };
    return defaults[unitName.toLowerCase()] ?? 100.0;
  }

  Future<List<Map<String, dynamic>>> getNonEmptyCategories() async {
    final db = await instance.database;
    return await db.rawQuery('''
      SELECT DISTINCT c.* 
      FROM Categories c 
      INNER JOIN Foods f ON c.id = f.category_id 
      ORDER BY c.name
    ''');
  }

  Future<int> addDailyLog({
    required String userId,
    required String date,
    required int foodId,
    required String unitName,
    required double quantity,
  }) async {
    final db = await instance.database;
    final food = await getFoodById(foodId);
    if (food == null) throw Exception('Food not found: $foodId');

    final gramsPerUnit = await _getGramsFor(foodId, unitName);
    final totalGrams = gramsPerUnit * quantity;
    final factor = totalGrams / 100.0;

    final calories = ((food['calories'] ?? 0) as num).toDouble() * factor;
    final protein = ((food['protein'] ?? 0) as num).toDouble() * factor;
    final carbs = ((food['carbs'] ?? 0) as num).toDouble() * factor;
    final fat = ((food['fat'] ?? 0) as num).toDouble() * factor;

    return await db.insert('DailyLogs', {
      'user_id': userId,
      'date': date,
      'food_id': foodId,
      'unit_name': unitName,
      'quantity': quantity,
      'total_calories': calories,
      'total_protein': protein,
      'total_carbs': carbs,
      'total_fat': fat
    });
  }

  Future<Map<String, double>> getDailySummary(
      String userId, String date) async {
    final db = await instance.database;
    final res = await db.rawQuery('''
      SELECT 
        COALESCE(SUM(total_calories),0) as calories,
        COALESCE(SUM(total_protein),0) as protein,
        COALESCE(SUM(total_carbs),0) as carbs,
        COALESCE(SUM(total_fat),0) as fat
      FROM DailyLogs 
      WHERE user_id = ? AND date = ?
    ''', [userId, date]);

    final row = res.first;
    return {
      'calories': (row['calories'] as num).toDouble(),
      'protein': (row['protein'] as num).toDouble(),
      'carbs': (row['carbs'] as num).toDouble(),
      'fat': (row['fat'] as num).toDouble(),
    };
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
