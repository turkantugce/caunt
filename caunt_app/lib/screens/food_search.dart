// lib/screens/food_search.dart
import 'package:caunt_app/services/user_session.dart';
import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import 'package:intl/intl.dart';
import 'package:ionicons/ionicons.dart';

class FoodSearchScreen extends StatefulWidget {
  const FoodSearchScreen({super.key});
  @override
  State<FoodSearchScreen> createState() => _FoodSearchScreenState();
}

class _FoodSearchScreenState extends State<FoodSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _foods = [];
  List<Map<String, dynamic>> _searchResults = [];
  int? _selectedCategoryId;
  bool _loadingCategories = false;
  bool _loadingFoods = false;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _loadNonEmptyCategories();
  }

  void _loadNonEmptyCategories() async {
    setState(() => _loadingCategories = true);
    final categories = await DatabaseHelper.instance.getNonEmptyCategories();
    setState(() {
      _categories = categories;
      _loadingCategories = false;
    });
  }

  void _loadFoodsByCategory(int categoryId) async {
    setState(() {
      _selectedCategoryId = categoryId;
      _loadingFoods = true;
      _searchController.clear();
      _searchResults.clear();
      _searching = false;
    });

    final foods = await DatabaseHelper.instance.getFoodsByCategory(categoryId);
    setState(() {
      _foods = foods;
      _loadingFoods = false;
    });
  }

  void _searchFoods(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searching = false;
        _searchResults.clear();
      });
      return;
    }

    setState(() => _searching = true);

    final results = await DatabaseHelper.instance
        .searchFoods(query, categoryId: _selectedCategoryId, limit: 50);

    setState(() {
      _searchResults = results;
    });
  }

  void _openAddSheet(Map<String, dynamic> food) async {
    final units = await DatabaseHelper.instance
        .getUnitConversionsForFood(food['id'] as int);

    final unitList = <String>[];
    if (units.isNotEmpty) {
      for (final u in units) unitList.add(u['unit_name'] as String);
    }

    // Varsayılan birimler
    if (!unitList.contains('adet')) unitList.add('adet');
    if (!unitList.contains('gram')) unitList.add('gram');
    if (!unitList.contains('kase')) unitList.add('kase');
    if (!unitList.contains('bardak')) unitList.add('bardak');

    String selectedUnit = unitList.first;
    final quantityController = TextEditingController(text: '1');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 16,
                right: 16,
                top: 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    food['name'],
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedUnit,
                    decoration: const InputDecoration(
                      labelText: 'Birim',
                      border: OutlineInputBorder(),
                    ),
                    items: unitList
                        .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setModalState(() => selectedUnit = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: quantityController,
                    keyboardType:
                        TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Miktar',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Ionicons.add_circle_outline),
                      label: const Text('Ekle'),
                      onPressed: () async {
                        final quantity = double.tryParse(
                                quantityController.text.replaceAll(',', '.')) ??
                            1.0;

                        if (quantity <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Geçerli bir miktar giriniz.')),
                          );
                          return;
                        }

                        final today =
                            DateFormat('yyyy-MM-dd').format(DateTime.now());
                        final userId = await UserSession.getUserId();

                        if (userId == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Kullanıcı bulunamadı')),
                          );
                          return;
                        }

                        try {
                          await DatabaseHelper.instance.addDailyLog(
                            userId: userId,
                            date: today,
                            foodId: food['id'] as int,
                            unitName: selectedUnit,
                            quantity: quantity,
                          );

                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Besin eklendi.')),
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Hata: $e')),
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCategoryChips() {
    if (_loadingCategories)
      return const Center(child: CircularProgressIndicator());
    if (_categories.isEmpty)
      return const Center(
          child: Padding(
        padding: EdgeInsets.all(16.0),
        child: Text('Henüz hiç yemek eklenmemiş'),
      ));

    return SizedBox(
      height: 60,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          final isSelected = _selectedCategoryId == category['id'];

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: FilterChip(
              label: Text(category['name']),
              selected: isSelected,
              selectedColor: Colors.green[100],
              onSelected: (selected) {
                if (selected) {
                  _loadFoodsByCategory(category['id'] as int);
                } else if (isSelected) {
                  setState(() {
                    _selectedCategoryId = null;
                    _foods.clear();
                    _searchResults.clear();
                    _searching = false;
                  });
                }
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildFoodsList() {
    final displayList = _searching ? _searchResults : _foods;

    if (_selectedCategoryId == null && !_searching) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Ionicons.fast_food_outline, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('Bir kategori seçin veya arama yapın'),
          ],
        ),
      );
    }

    if (_loadingFoods && !_searching) {
      return const Center(child: CircularProgressIndicator());
    }

    if (displayList.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Ionicons.search_circle_outline, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(_searching
                ? 'Arama sonucu bulunamadı'
                : 'Bu kategoride yemek bulunamadı'),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: displayList.length,
      itemBuilder: (context, index) {
        final food = displayList[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            title: Text(food['name'] ?? ''),
            subtitle: Text(
                '${(food['calories'] ?? 0).toStringAsFixed(1)} kcal / 100g'),
            trailing: IconButton(
              icon:
                  const Icon(Ionicons.add_circle_outline, color: Colors.green),
              onPressed: () => _openAddSheet(food),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yemek Ekle')),
      body: Column(
        children: [
          // Arama çubuğu
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                prefixIcon: const Icon(Ionicons.search_outline),
                hintText: 'Yemek ara...',
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Ionicons.close_circle_outline),
                        onPressed: () {
                          _searchController.clear();
                          _searchFoods('');
                        },
                      )
                    : null,
              ),
              onChanged: _searchFoods,
            ),
          ),
          // Kategori seçim bölümü
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text(
                    'Kategoriler',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 8),
                _buildCategoryChips(),
              ],
            ),
          ),
          // Yemek listesi
          Expanded(
            child: SingleChildScrollView(child: _buildFoodsList()),
          ),
        ],
      ),
    );
  }
}
