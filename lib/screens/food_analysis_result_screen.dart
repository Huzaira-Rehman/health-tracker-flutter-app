
import 'dart:io';
import 'package:flutter/material.dart';
import '../repositories/auth_repository.dart';
import '../repositories/health_repository.dart';
import '../services/food_recognition_service.dart';
import '../utils/app_actions.dart';
import '../utils/error_messages.dart';
import '../utils/app_themes.dart';

class FoodAnalysisResultScreen extends StatefulWidget {
  final String photoPath;
  final VoidCallback onBack;
  final VoidCallback onAddToDiary;
  final ValueChanged<String>? onAddToDiaryWithMeal;

  const FoodAnalysisResultScreen({
    super.key,
    required this.photoPath,
    required this.onBack,
    required this.onAddToDiary,
    this.onAddToDiaryWithMeal,
  });

  @override
  State<FoodAnalysisResultScreen> createState() =>
      _FoodAnalysisResultScreenState();
}

class _FoodAnalysisResultScreenState extends State<FoodAnalysisResultScreen> {
  static const Color orange = Color(0xFFFF6538);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get muted => AppColors.dynamicMuted(const Color(0xFF7B8798));
  static Color get background =>
      AppColors.dynamicBackground(const Color(0xFFF5F6F8));

  String _selectedMeal = 'Lunch';
  bool _isAnalyzing = false;
  bool _isSaving = false;
  FoodRecognitionResult? _result;
  List<RecognizedFoodItem> _items = [];
  final Set<int> _savedItemIndices = {};
  String? _errorMessage;

  final List<String> _meals = [
    'Breakfast',
    'Lunch',
    'Dinner',
    'Snack',
  ];

  @override
  void initState() {
    super.initState();
    _analyzePhoto();
  }

  FoodRecognitionResult? get _activeSummary {
    if (_items.isEmpty) return null;
    return FoodRecognitionResult(
      items: _items,
      isUncertain: _result?.isUncertain ?? false,
      uncertaintyReason: _result?.uncertaintyReason,
      notes: _result?.notes,
      source: _result?.source,
    );
  }

  bool get _hasSavableItems => _items.any((item) => item.calories != null);

  Future<void> _analyzePhoto() async {
    if (!FoodRecognitionService.isConfigured) {
      setState(() {
        _isAnalyzing = false;
        _result = null;
        _items = [];
        _savedItemIndices.clear();
        _errorMessage =
            'Add a free Google AI Studio Gemini API key in Settings → AI Food Scanner (no billing needed), or tap "Add item" below to log manually.';
      });
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _errorMessage = null;
      _savedItemIndices.clear();
    });

    try {
      final token = FoodRecognitionService.hasBackendEndpoint
          ? await AuthRepository.instance.currentUser?.getIdToken()
          : null;
      final result = await FoodRecognitionService.analyzeImage(
        widget.photoPath,
        idToken: token,
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _items = List<RecognizedFoodItem>.from(result.items);
        _isAnalyzing = false;
        if (result.items.isEmpty) {
          _errorMessage =
              result.uncertaintyReason ??
              'No food items could be clearly identified. Try retaking in better lighting or add items manually.';
        }
      });
    } on FoodRecognitionException catch (e) {
      if (!mounted) return;
      setState(() {
        _result = null;
        _items = [];
        _errorMessage = e.message;
        _isAnalyzing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _result = null;
        _items = [];
        _errorMessage =
            'Could not analyze this photo. Retry or add meal details manually below.';
        _isAnalyzing = false;
      });
    }
  }

  Future<void> _showItemEditor({int? index}) async {
    final existing = index != null ? _items[index] : null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final servingCtrl = TextEditingController(
      text: existing?.servingSize ?? '1 serving',
    );
    final gramsCtrl = TextEditingController(
      text: existing?.estimatedGrams != null
          ? _formatNum(existing!.estimatedGrams!)
          : '',
    );
    final caloriesCtrl = TextEditingController(
      text: existing?.calories?.toString() ?? '',
    );
    final proteinCtrl = TextEditingController(
      text: existing?.proteinG != null ? _formatNum(existing!.proteinG!) : '',
    );
    final carbsCtrl = TextEditingController(
      text: existing?.carbsG != null ? _formatNum(existing!.carbsG!) : '',
    );
    final fatCtrl = TextEditingController(
      text: existing?.fatG != null ? _formatNum(existing!.fatG!) : '',
    );
    final fiberCtrl = TextEditingController(
      text: existing?.fiberG != null ? _formatNum(existing!.fiberG!) : '',
    );
    final sugarCtrl = TextEditingController(
      text: existing?.sugarG != null ? _formatNum(existing!.sugarG!) : '',
    );
    String? formError;

    final saved = await showModalBottomSheet<RecognizedFoodItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.dynamicCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            InputDecoration dec(String label, {String? hint}) =>
                InputDecoration(
                  labelText: label,
                  hintText: hint,
                  labelStyle: TextStyle(color: muted, fontSize: 12),
                  filled: true,
                  fillColor: AppColors.dynamicBackground(
                    const Color(0xFFF5F6F8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                );

            double? parseOptionalDouble(String raw) {
              final text = raw.trim();
              if (text.isEmpty) return null;
              final value = double.tryParse(text);
              if (value == null || value < 0 || !value.isFinite) {
                throw const FormatException('Macros must be valid numbers >= 0.');
              }
              return value;
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                18,
                20,
                MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.dynamicDivider(
                            const Color(0xFFDFE3E8),
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      existing == null ? 'Add food item' : 'Edit food item',
                      style: TextStyle(
                        color: dark,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Adjust values so they match your actual portion.',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: nameCtrl,
                      style: TextStyle(color: dark, fontSize: 14),
                      decoration: dec('Food name *', hint: 'e.g. Grilled chicken'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: servingCtrl,
                            style: TextStyle(color: dark, fontSize: 14),
                            decoration: dec('Serving size', hint: 'e.g. 1 cup'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: gramsCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: TextStyle(color: dark, fontSize: 14),
                            decoration: dec('Portion (g)', hint: 'e.g. 180'),
                            onChanged: (raw) {
                              final base = existing?.estimatedGrams;
                              final parsed = double.tryParse(raw.trim());
                              if (base != null &&
                                  base > 0 &&
                                  parsed != null &&
                                  parsed > 0 &&
                                  existing != null) {
                                final scaled = existing.scaledToGrams(parsed);
                                if (scaled.calories != null) {
                                  caloriesCtrl.text =
                                      scaled.calories.toString();
                                }
                                if (scaled.proteinG != null) {
                                  proteinCtrl.text =
                                      _formatNum(scaled.proteinG!);
                                }
                                if (scaled.carbsG != null) {
                                  carbsCtrl.text = _formatNum(scaled.carbsG!);
                                }
                                if (scaled.fatG != null) {
                                  fatCtrl.text = _formatNum(scaled.fatG!);
                                }
                                if (scaled.fiberG != null) {
                                  fiberCtrl.text = _formatNum(scaled.fiberG!);
                                }
                                if (scaled.sugarG != null) {
                                  sugarCtrl.text = _formatNum(scaled.sugarG!);
                                }
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: caloriesCtrl,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: dark, fontSize: 14),
                      decoration: dec('Calories (kcal) *'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: proteinCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: TextStyle(color: dark, fontSize: 14),
                            decoration: dec('Protein (g)'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: carbsCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: TextStyle(color: dark, fontSize: 14),
                            decoration: dec('Carbs (g)'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: fatCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: TextStyle(color: dark, fontSize: 14),
                            decoration: dec('Fat (g)'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: fiberCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: TextStyle(color: dark, fontSize: 14),
                            decoration: dec('Fiber (g)'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: sugarCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: TextStyle(color: dark, fontSize: 14),
                            decoration: dec('Sugar (g)'),
                          ),
                        ),
                      ],
                    ),
                    if (formError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        formError!,
                        style: TextStyle(
                          color: Colors.red.shade600,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          final name = nameCtrl.text.trim();
                          final caloriesText = caloriesCtrl.text.trim();
                          final calories = int.tryParse(caloriesText);
                          if (name.isEmpty) {
                            setSheetState(
                              () => formError = 'Please enter a food name.',
                            );
                            return;
                          }
                          if (calories == null || calories < 0) {
                            setSheetState(
                              () => formError =
                                  'Enter valid calories (0 or greater).',
                            );
                            return;
                          }
                          try {
                            final parsedGrams =
                                parseOptionalDouble(gramsCtrl.text);
                            final item = RecognizedFoodItem(
                              name: name,
                              servingSize: servingCtrl.text.trim().isEmpty
                                  ? '1 serving'
                                  : servingCtrl.text.trim(),
                              estimatedGrams:
                                  parsedGrams ?? existing?.estimatedGrams,
                              cookingMethod: existing?.cookingMethod,
                              ingredients: existing?.ingredients ?? const [],
                              confidence: existing?.confidence,
                              calories: calories,
                              proteinG: parseOptionalDouble(proteinCtrl.text),
                              carbsG: parseOptionalDouble(carbsCtrl.text),
                              fatG: parseOptionalDouble(fatCtrl.text),
                              fiberG: parseOptionalDouble(fiberCtrl.text),
                              sugarG: parseOptionalDouble(sugarCtrl.text),
                              nutritionSource: existing?.nutritionSource,
                            );
                            Navigator.of(sheetCtx).pop(item);
                          } on FormatException catch (e) {
                            setSheetState(() => formError = e.message);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: orange,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          existing == null ? 'Add item' : 'Update item',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    nameCtrl.dispose();
    servingCtrl.dispose();
    gramsCtrl.dispose();
    caloriesCtrl.dispose();
    proteinCtrl.dispose();
    carbsCtrl.dispose();
    fatCtrl.dispose();
    fiberCtrl.dispose();
    sugarCtrl.dispose();

    if (saved == null || !mounted) return;
    setState(() {
      if (index != null) {
        _items[index] = saved;
        _savedItemIndices.remove(index);
      } else {
        _items.add(saved);
      }
      _errorMessage = null;
    });
  }

  void _removeItem(int index) {
    setState(() {
      _items.removeAt(index);
      _savedItemIndices.clear();
    });
  }

  Future<void> _onPrimaryAction() async {
    if (_hasSavableItems && !_isSaving) {
      final missingCalories = _items.where((i) => i.calories == null).toList();
      if (missingCalories.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please edit "${missingCalories.first.name}" to enter calories before saving.',
            ),
            backgroundColor: Colors.red.shade700,
          ),
        );
        return;
      }

      setState(() => _isSaving = true);
      var newlySaved = 0;
      try {
        for (var i = 0; i < _items.length; i++) {
          if (_savedItemIndices.contains(i)) continue;
          final item = _items[i];
          await HealthRepository.instance.addFoodEntry(
            name: item.name,
            servingSize:
                item.servingSize.isEmpty ? '1 serving' : item.servingSize,
            mealType: _selectedMeal,
            calories: item.calories!,
            proteinG: item.proteinG ?? 0,
            carbsG: item.carbsG ?? 0,
            fatG: item.fatG ?? 0,
            fiberG: item.fiberG ?? 0,
            sugarG: item.sugarG ?? 0,
          );
          _savedItemIndices.add(i);
          newlySaved++;
        }
        if (_result != null && newlySaved > 0) {
          final summary = _activeSummary;
          if (summary != null) {
            try {
              await HealthRepository.instance.saveFoodAnalysisHistory(
                mealType: _selectedMeal,
                itemCount: _items.length,
                totalCalories: summary.totalCalories ?? 0,
                totalProteinG: summary.totalProteinG ?? 0,
                totalCarbsG: summary.totalCarbsG ?? 0,
                totalFatG: summary.totalFatG ?? 0,
                itemNames: _items.map((e) => e.name).toList(),
                isUncertain: _result!.isUncertain,
                source: _result!.source,
              );
            } catch (error) {
              // Do not fail meal logging if optional scan history write fails.
              debugPrint(
                '[FoodAnalysis] History save failed: ${ErrorMessages.fromFirestore(error)}',
              );
            }
          }
        }
        if (!mounted) return;
        final label = _items.length == 1
            ? '${_items.first.name} saved to $_selectedMeal.'
            : '$newlySaved items saved to $_selectedMeal.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(label),
            backgroundColor: orange,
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
        if (mounted) setState(() => _isSaving = false);
      }
      return;
    }

    if (widget.onAddToDiaryWithMeal != null) {
      widget.onAddToDiaryWithMeal!(_selectedMeal);
    } else {
      widget.onAddToDiary();
    }
  }

  String _formatNum(double value) {
    if (value == value.roundToDouble()) return value.round().toString();
    return value.toStringAsFixed(1);
  }

  Widget _nutritionCard({
    required String title,
    required String amount,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 17,
          horizontal: 8,
        ),
        decoration: BoxDecoration(
          color: AppColors.dynamicCard,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 23),
            const SizedBox(height: 10),
            Text(
              amount,
              style: TextStyle(
                color: dark,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              title,
              style: TextStyle(
                color: muted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(
    String title,
    String value,
    IconData icon,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Icon(icon, size: 20, color: orange),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: dark,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: muted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  void _scaleItem(int index, double multiplier) {
    setState(() {
      _items[index] = _items[index].scaledBy(multiplier);
      _savedItemIndices.remove(index);
    });
  }

  Widget _portionChip(String label, VoidCallback? onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.dynamicPeach(const Color(0xFFFFF1EA)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: orange,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _recognizedItemCard(int index, RecognizedFoodItem item) {
    final subtitleParts = <String>[];
    if (item.servingSize.isNotEmpty) subtitleParts.add(item.servingSize);
    if (item.estimatedGrams != null) {
      subtitleParts.add('~${item.estimatedGrams!.round()} g');
    }
    if (item.cookingMethod != null) subtitleParts.add(item.cookingMethod!);

    final macros = <String>[];
    if (item.proteinG != null) macros.add('P ${_formatNum(item.proteinG!)}g');
    if (item.carbsG != null) macros.add('C ${_formatNum(item.carbsG!)}g');
    if (item.fatG != null) macros.add('F ${_formatNum(item.fatG!)}g');

    final conf = item.confidence;
    final confColor = conf == 'high'
        ? const Color(0xFF2E7D32)
        : conf == 'medium'
            ? const Color(0xFFB26A00)
            : orange;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.name,
                        style: TextStyle(
                          color: dark,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (conf != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: confColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          conf,
                          style: TextStyle(
                            color: confColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (subtitleParts.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitleParts.join(' • '),
                    style: TextStyle(color: muted, fontSize: 11),
                  ),
                ],
                const SizedBox(height: 5),
                Text(
                  [
                    item.calories != null
                        ? '${item.calories} kcal'
                        : 'Calories needed',
                    ...macros,
                  ].join('  •  '),
                  style: TextStyle(
                    color: item.calories != null ? dark : orange,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (item.ingredients.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Ingredients: ${item.ingredients.join(', ')}',
                    style: TextStyle(color: muted, fontSize: 10),
                  ),
                ],
                if (item.nutritionSource != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    item.nutritionSource!,
                    style: TextStyle(
                      color: muted.withValues(alpha: 0.85),
                      fontSize: 10,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                if (item.calories != null) ...[
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Text(
                        'Portion: ',
                        style: TextStyle(color: muted, fontSize: 10),
                      ),
                      _portionChip(
                        '0.5×',
                        _isSaving ? null : () => _scaleItem(index, 0.5),
                      ),
                      _portionChip(
                        '1.5×',
                        _isSaving ? null : () => _scaleItem(index, 1.5),
                      ),
                      _portionChip(
                        '2×',
                        _isSaving ? null : () => _scaleItem(index, 2.0),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            onPressed: _isSaving ? null : () => _showItemEditor(index: index),
            icon: Icon(Icons.edit_outlined, size: 19, color: dark),
            tooltip: 'Edit item',
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            onPressed: _isSaving ? null : () => _removeItem(index),
            icon: Icon(Icons.close_rounded, size: 19, color: muted),
            tooltip: 'Remove item',
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  Widget _mealSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.dynamicDivider(const Color(0xFFEDEFF2)),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: _meals.map((meal) {
          final selected = _selectedMeal == meal;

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
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.dynamicCard
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  meal,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: selected ? dark : muted,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = _activeSummary;
    final hasUncertainBanner = _result?.isUncertain == true;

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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MEAL SCAN',
                        style: TextStyle(
                          color: muted,
                          fontSize: 10,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Food analysis',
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
            const SizedBox(height: 20),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                height: 210,
                width: double.infinity,
                child: Image.file(
                  File(widget.photoPath),
                  fit: BoxFit.cover,
                  errorBuilder: (
                    context,
                    error,
                    stackTrace,
                  ) {
                    return Container(
                      color: AppColors.dynamicPeach(const Color(0xFFFFEDE5)),
                      child: const Icon(
                        Icons.restaurant_rounded,
                        color: orange,
                        size: 55,
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: AppColors.dynamicPeach(const Color(0xFFFFF4EF)),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Icon(
                    _isAnalyzing
                        ? Icons.hourglass_top_rounded
                        : (hasUncertainBanner
                            ? Icons.info_outline_rounded
                            : Icons.auto_awesome_rounded),
                    color: orange,
                    size: 23,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isAnalyzing
                              ? 'Analyzing meal photo...'
                              : (summary != null
                                  ? summary.foodName
                                  : (FoodRecognitionService.isConfigured
                                      ? 'Could not analyze meal photo'
                                      : 'Recognition service required')),
                          style: TextStyle(
                            color: dark,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isAnalyzing
                              ? (FoodRecognitionService.hasBackendEndpoint
                                  ? 'Sending photo to configured food analysis backend.'
                                  : 'Analyzing meal photo with ${FoodRecognitionService.geminiModelLabel} (free tier).')
                              : (summary != null
                                  ? (hasUncertainBanner &&
                                          _result?.uncertaintyReason != null
                                      ? '${_result!.uncertaintyReason!} Nutrition values are visual estimates only — review before saving.'
                                      : 'Estimated values from ${_result?.source ?? 'manual review'}. Not medically exact — edit items if needed.')
                                  : (_errorMessage ??
                                      'External food AI is not configured — add items manually below.')),
                          style: TextStyle(
                            color: muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!_isAnalyzing && FoodRecognitionService.isConfigured)
                    IconButton(
                      onPressed: _analyzePhoto,
                      icon: const Icon(Icons.refresh_rounded, color: orange),
                      tooltip: 'Retry analysis',
                    ),
                ],
              ),
            ),
            const SizedBox(height: 21),
            Text(
              'Estimated total calories',
              style: TextStyle(
                color: muted,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 5),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  summary?.calories != null ? '${summary!.calories}' : '—',
                  style: TextStyle(
                    color: dark,
                    fontSize: 39,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(
                    left: 6,
                    bottom: 9,
                  ),
                  child: Text(
                    'kcal',
                    style: TextStyle(
                      color: muted,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 17),
            Row(
              children: [
                _nutritionCard(
                  title: 'Protein',
                  amount: summary?.proteinG != null
                      ? '${summary!.proteinG!.round()} g'
                      : '— g',
                  icon: Icons.fitness_center_rounded,
                  color: const Color(0xFFB87794),
                ),
                const SizedBox(width: 10),
                _nutritionCard(
                  title: 'Carbs',
                  amount: summary?.carbsG != null
                      ? '${summary!.carbsG!.round()} g'
                      : '— g',
                  icon: Icons.grain_rounded,
                  color: const Color(0xFFC49A6C),
                ),
                const SizedBox(width: 10),
                _nutritionCard(
                  title: 'Fat',
                  amount: summary?.fatG != null
                      ? '${summary!.fatG!.round()} g'
                      : '— g',
                  icon: Icons.water_drop_outlined,
                  color: orange,
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Identified items',
                  style: TextStyle(
                    color: dark,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextButton.icon(
                  onPressed: _isSaving ? null : () => _showItemEditor(),
                  icon: const Icon(Icons.add_rounded, size: 17, color: orange),
                  label: const Text(
                    'Add item',
                    style: TextStyle(
                      color: orange,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (_items.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.dynamicCard,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  _isAnalyzing
                      ? 'Waiting for food recognition results...'
                      : 'No items listed yet. Tap "Add item" to enter food manually, or use the button below to open full manual entry.',
                  style: TextStyle(color: muted, fontSize: 12),
                ),
              )
            else
              for (var i = 0; i < _items.length; i++)
                _recognizedItemCard(i, _items[i]),
            const SizedBox(height: 20),
            Text(
              'Nutrition details',
              style: TextStyle(
                color: dark,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: AppColors.dynamicCard,
                borderRadius: BorderRadius.circular(17),
              ),
              child: Column(
                children: [
                  _detailRow(
                    'Serving size',
                    (summary?.servingSize.isNotEmpty ?? false)
                        ? summary!.servingSize
                        : 'Enter manually',
                    Icons.restaurant_outlined,
                  ),
                  Divider(
                    height: 1,
                    color: AppColors.dynamicDivider(const Color(0xFFF0F1F3)),
                  ),
                  _detailRow(
                    'Fiber',
                    summary?.fiberG != null
                        ? '${summary!.fiberG!.round()} g'
                        : '—',
                    Icons.eco_outlined,
                  ),
                  Divider(
                    height: 1,
                    color: AppColors.dynamicDivider(const Color(0xFFF0F1F3)),
                  ),
                  _detailRow(
                    'Sugar',
                    summary?.sugarG != null
                        ? '${summary!.sugarG!.round()} g'
                        : '—',
                    Icons.local_cafe_outlined,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Add to meal',
              style: TextStyle(
                color: dark,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            _mealSelector(),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _onPrimaryAction,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.add_rounded),
                label: Text(
                  _isSaving
                      ? 'Saving...'
                      : (_hasSavableItems
                          ? (_items.length > 1
                              ? 'Save ${_items.length} items to ${_selectedMeal.toLowerCase()}'
                              : 'Save to ${_selectedMeal.toLowerCase()}')
                          : 'Add to ${_selectedMeal.toLowerCase()}'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: orange,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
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
