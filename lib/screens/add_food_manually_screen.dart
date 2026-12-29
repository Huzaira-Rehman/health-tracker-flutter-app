
import 'package:flutter/material.dart';
import '../utils/app_actions.dart';
import '../models/health_records.dart';
import '../repositories/health_repository.dart';
import '../utils/error_messages.dart';
import '../utils/app_themes.dart';

class AddFoodManuallyScreen extends StatefulWidget {
  final VoidCallback onBack;
  final String? initialMeal;

  const AddFoodManuallyScreen({
    super.key,
    required this.onBack,
    this.initialMeal,
  });

  @override
  State<AddFoodManuallyScreen> createState() =>
      _AddFoodManuallyScreenState();
}

class _AddFoodManuallyScreenState
    extends State<AddFoodManuallyScreen> {
  static const Color orange = Color(0xFFFF6538);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get muted => AppColors.dynamicMuted(const Color(0xFF7B8798));
  static Color get background => AppColors.dynamicBackground(const Color(0xFFF5F6F8));

  final TextEditingController _searchController =
  TextEditingController();

  final TextEditingController _foodController = TextEditingController();

  final TextEditingController _servingController = TextEditingController();

  final TextEditingController _caloriesController = TextEditingController();

  final TextEditingController _proteinController = TextEditingController();

  final TextEditingController _carbsController = TextEditingController();

  final TextEditingController _fatController = TextEditingController();

  final TextEditingController _fiberController = TextEditingController();

  bool _isSaving = false;

  String _selectedMeal = 'Lunch';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    if (widget.initialMeal != null && _meals.contains(widget.initialMeal)) {
      _selectedMeal = widget.initialMeal!;
    }
  }

  List<FoodEntry> _matchingPreviousMeals() {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return const [];
    final seen = <String>{};
    final matches = <FoodEntry>[];
    for (final entry in HealthRepository.instance.foodEntries) {
      final key = entry.name.trim().toLowerCase();
      if (key.contains(query) && seen.add(key)) {
        matches.add(entry);
        if (matches.length >= 5) break;
      }
    }
    return matches;
  }

  void _prefillFromEntry(FoodEntry entry) {
    setState(() {
      _foodController.text = entry.name;
      _servingController.text = entry.servingSize;
      _caloriesController.text = entry.calories.toString();
      _proteinController.text = entry.proteinG.toStringAsFixed(0);
      _carbsController.text = entry.carbsG.toStringAsFixed(0);
      _fatController.text = entry.fatG.toStringAsFixed(0);
      _fiberController.text = entry.fiberG.toStringAsFixed(0);
      if (_meals.contains(entry.mealType)) {
        _selectedMeal = entry.mealType;
      }
      _searchController.clear();
      _searchQuery = '';
    });
  }

  final List<String> _meals = [
    'Breakfast',
    'Lunch',
    'Dinner',
    'Snack',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    _foodController.dispose();
    _servingController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    _fiberController.dispose();
    super.dispose();
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.3,
            color: muted,
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: TextStyle(
            color: dark,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.dynamicCard,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 15,
            ),
            suffixIcon: Icon(
              Icons.chevron_right_rounded,
              color: muted,
              size: 19,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(
                color: Color(0xFFE9EBEF),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(
                color: orange,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _mealSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.dynamicDivider(const Color(0xFFF0F1F3)),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: _meals.map((meal) {
          final bool selected = _selectedMeal == meal;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedMeal = meal;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: selected
                      ? [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: 0.05,
                      ),
                      blurRadius: 7,
                      offset: const Offset(0, 2),
                    ),
                  ]
                      : [],
                ),
                child: Text(
                  meal,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: selected ? dark : muted,
                    fontSize: 11,
                    fontWeight: selected
                        ? FontWeight.w800
                        : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Future<void> _addFood() async {
    if (_isSaving) return;

    final name = _foodController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a food name'),
        ),
      );
      return;
    }

    final calories = int.tryParse(_caloriesController.text.trim()) ?? -1;
    if (calories < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter valid calories (0 or more)'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      await HealthRepository.instance.addFoodEntry(
        name: name,
        servingSize: _servingController.text.trim().isEmpty
            ? '1 serving'
            : _servingController.text.trim(),
        mealType: _selectedMeal,
        calories: calories,
        proteinG: double.tryParse(_proteinController.text.trim()) ?? 0,
        carbsG: double.tryParse(_carbsController.text.trim()) ?? 0,
        fatG: double.tryParse(_fatController.text.trim()) ?? 0,
        fiberG: double.tryParse(_fiberController.text.trim()) ?? 0,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Food added to ${_selectedMeal.toLowerCase()}'),
          backgroundColor: orange,
          duration: const Duration(seconds: 2),
        ),
      );
      widget.onBack();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorMessages.fromFirestore(error)),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Material(
                  color: AppColors.dynamicCard,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: widget.onBack,
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: dark,
                        size: 17,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MANUAL ENTRY',
                        style: TextStyle(
                          color: muted,
                          fontSize: 10,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Add food',
                        style: TextStyle(
                          color: dark,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () => AppActions.openNotifications?.call(),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.dynamicCard,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.notifications_none_rounded,
                      color: dark,
                      size: 23,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search previously logged foods',
                hintStyle: TextStyle(
                  color: muted,
                  fontSize: 12,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: muted,
                  size: 20,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.close_rounded, size: 18, color: muted),
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.dynamicCard,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 15,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: Color(0xFFE9EBEF),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: orange,
                  ),
                ),
              ),
            ),
            if (_searchQuery.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Builder(
                builder: (context) {
                  final matches = _matchingPreviousMeals();
                  if (matches.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.dynamicCard,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'No matching logged foods found. Enter details manually below.',
                        style: TextStyle(fontSize: 11, color: muted),
                      ),
                    );
                  }
                  return Container(
                    decoration: BoxDecoration(
                      color: AppColors.dynamicCard,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: matches.map((entry) {
                        return ListTile(
                          dense: true,
                          leading: const Icon(
                            Icons.history_rounded,
                            color: orange,
                            size: 18,
                          ),
                          title: Text(
                            entry.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: dark,
                            ),
                          ),
                          subtitle: Text(
                            '${entry.calories} kcal • ${entry.servingSize}',
                            style: TextStyle(fontSize: 11, color: muted),
                          ),
                          onTap: () => _prefillFromEntry(entry),
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
            ],
            const SizedBox(height: 21),
            Text(
              'Meal',
              style: TextStyle(
                color: dark,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            _mealSelector(),
            const SizedBox(height: 20),
            _field(
              label: 'Food name',
              controller: _foodController,
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: _field(
                    label: 'Serving size',
                    controller: _servingController,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _field(
                    label: 'Calories',
                    controller: _caloriesController,
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: _field(
                    label: 'Protein',
                    controller: _proteinController,
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _field(
                    label: 'Carbohydrates',
                    controller: _carbsController,
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: _field(
                    label: 'Fat',
                    controller: _fatController,
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _field(
                    label: 'Fiber',
                    controller: _fiberController,
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _addFood,
                style: ElevatedButton.styleFrom(
                  backgroundColor: orange,
                  foregroundColor: Colors.white,
                  elevation: 3,
                  shadowColor: orange.withValues(alpha: 0.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Add to ${_selectedMeal.toLowerCase()}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
