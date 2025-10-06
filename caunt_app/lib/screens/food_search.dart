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

    if (!unitList.contains('adet')) unitList.add('adet');
    if (!unitList.contains('gram')) unitList.add('gram');
    if (!unitList.contains('kase')) unitList.add('kase');
    if (!unitList.contains('bardak')) unitList.add('bardak');

    String selectedUnit = unitList.first;
    final quantityController = TextEditingController(text: '1');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
                left: 24,
                right: 24,
                top: 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green[50],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Ionicons.restaurant,
                          color: Colors.green[700],
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              food['name'],
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${(food['calories'] ?? 0).toStringAsFixed(1)} kcal / 100g',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Birim Seçin',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedUnit,
                        isExpanded: true,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        borderRadius: BorderRadius.circular(12),
                        items: unitList
                            .map((u) => DropdownMenuItem(
                                  value: u,
                                  child: Text(u),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setModalState(() => selectedUnit = v);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Miktar',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: quantityController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.grey[50],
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
                        borderSide: BorderSide(color: Colors.green[700]!),
                      ),
                      contentPadding: const EdgeInsets.all(16),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green[700],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () async {
                        final quantity = double.tryParse(
                                quantityController.text.replaceAll(',', '.')) ??
                            1.0;

                        if (quantity <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                                  const Text('Geçerli bir miktar giriniz.'),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          );
                          return;
                        }

                        final today =
                            DateFormat('yyyy-MM-dd').format(DateTime.now());
                        final userId = await UserSession.getUserId();

                        if (userId == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Kullanıcı bulunamadı'),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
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
                            SnackBar(
                              content: Row(
                                children: [
                                  Icon(Ionicons.checkmark_circle,
                                      color: Colors.white),
                                  const SizedBox(width: 12),
                                  const Text('Besin eklendi'),
                                ],
                              ),
                              backgroundColor: Colors.green[700],
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Hata: $e'),
                              backgroundColor: Colors.red[700],
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          );
                        }
                      },
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Ionicons.add_circle_outline),
                          SizedBox(width: 8),
                          Text(
                            'Ekle',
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
          },
        );
      },
    );
  }

  Widget _buildCategoryChips() {
    if (_loadingCategories) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_categories.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Henüz hiç yemek eklenmemiş',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ),
      );
    }

    return SizedBox(
      height: 50,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          final isSelected = _selectedCategoryId == category['id'];

          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: FilterChip(
              label: Text(category['name']),
              selected: isSelected,
              selectedColor: Colors.green[100],
              checkmarkColor: Colors.green[700],
              backgroundColor: Colors.grey[100],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected ? Colors.green[700]! : Colors.transparent,
                ),
              ),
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
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Ionicons.fast_food_outline, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Bir kategori seçin veya arama yapın',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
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
            Icon(Ionicons.search_circle_outline,
                size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              _searching
                  ? 'Arama sonucu bulunamadı'
                  : 'Bu kategoride yemek bulunamadı',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: displayList.length,
      itemBuilder: (context, index) {
        final food = displayList[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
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
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(12),
              ),
              child:
                  Icon(Ionicons.restaurant, color: Colors.green[700], size: 24),
            ),
            title: Text(
              food['name'] ?? '',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  Icon(Ionicons.flame, size: 14, color: Colors.orange[700]),
                  const SizedBox(width: 4),
                  Text(
                    '${(food['calories'] ?? 0).toStringAsFixed(1)} kcal / 100g',
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                ],
              ),
            ),
            trailing: Container(
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(10),
              ),
              child: IconButton(
                icon: Icon(Ionicons.add_circle, color: Colors.green[700]),
                onPressed: () => _openAddSheet(food),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Yemek Ekle',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                hintText: 'Yemek ara...',
                hintStyle: TextStyle(color: Colors.grey[400]),
                prefixIcon:
                    Icon(Ionicons.search_outline, color: Colors.grey[600]),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Ionicons.close_circle,
                            color: Colors.grey[600]),
                        onPressed: () {
                          _searchController.clear();
                          _searchFoods('');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
              onChanged: _searchFoods,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text(
                    'Kategoriler',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _buildCategoryChips(),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(child: _buildFoodsList()),
          ),
        ],
      ),
    );
  }
}
