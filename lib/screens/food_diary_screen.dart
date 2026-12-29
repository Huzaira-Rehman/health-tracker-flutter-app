import 'package:flutter/material.dart';
import '../models/health_records.dart';
import '../utils/app_actions.dart';
import '../repositories/health_repository.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/app_themes.dart';

class FoodDiaryScreen extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback? onSearchFood;
  final VoidCallback? onScanMeal;
  final VoidCallback? onEditMeals;

  const FoodDiaryScreen({
    super.key,
    required this.onBack,
    this.onSearchFood,
    this.onScanMeal,
    this.onEditMeals,
  });

  static const Color orange = Color(0xFFFF6538);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get muted => AppColors.dynamicMuted(const Color(0xFF7B8798));
  static Color get background => AppColors.dynamicBackground(const Color(0xFFF5F6F8));

  Widget _macro(String name, String amount, Color color) {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            name,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              amount,
              style: TextStyle(
                fontSize: 10,
                color: muted,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _mealCard({
    required String category,
    required String name,
    required String calories,
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    return Material(
      color: AppColors.dynamicCard,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 13,
          ),
          child: Row(
            children: [
              Container(
                width: 47,
                height: 47,
                decoration: BoxDecoration(
                  color: AppColors.dynamicPeach(const Color(0xFFFFF1EA)),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  color: orange,
                  size: 23,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.toUpperCase(),
                      style: TextStyle(
                        color: muted,
                        fontSize: 9,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      name,
                      style: TextStyle(
                        color: dark,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      calories,
                      style: TextStyle(
                        color: muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: dark,
                size: 21,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showEditMealSheet(BuildContext context, FoodEntry entry) async {
    final nameCtrl = TextEditingController(text: entry.name);
    final servingCtrl = TextEditingController(text: entry.servingSize);
    final caloriesCtrl = TextEditingController(text: entry.calories.toString());
    final proteinCtrl = TextEditingController(text: entry.proteinG.toString());
    final carbsCtrl = TextEditingController(text: entry.carbsG.toString());
    final fatCtrl = TextEditingController(text: entry.fatG.toString());
    var mealType = entry.mealType;
    if (!['Breakfast', 'Lunch', 'Dinner', 'Snack'].contains(mealType)) {
      mealType = 'Lunch';
    }
    var saving = false;
    String? errorText;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.dynamicCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            InputDecoration dec(String label) => InputDecoration(
                  labelText: label,
                  labelStyle: TextStyle(color: muted, fontSize: 12),
                  filled: true,
                  fillColor: background,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                );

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
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Edit meal entry',
                          style: TextStyle(
                            color: dark,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Delete entry',
                          onPressed: saving
                              ? null
                              : () async {
                                  setSheetState(() => saving = true);
                                  try {
                                    await HealthRepository.instance
                                        .deleteFoodEntry(entry.id);
                                    if (sheetCtx.mounted) {
                                      Navigator.of(sheetCtx).pop();
                                    }
                                  } catch (error) {
                                    setSheetState(() {
                                      saving = false;
                                      errorText =
                                          ErrorMessages.fromFirestore(error);
                                    });
                                  }
                                },
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.red.shade600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: nameCtrl,
                      style: TextStyle(color: dark, fontSize: 14),
                      decoration: dec('Food name'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: servingCtrl,
                            style: TextStyle(color: dark, fontSize: 14),
                            decoration: dec('Serving size'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: mealType,
                            dropdownColor: AppColors.dynamicCard,
                            style: TextStyle(color: dark, fontSize: 14),
                            decoration: dec('Meal'),
                            items: const ['Breakfast', 'Lunch', 'Dinner', 'Snack']
                                .map(
                                  (m) => DropdownMenuItem(
                                    value: m,
                                    child: Text(m),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setSheetState(() => mealType = value);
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
                      decoration: dec('Calories (kcal)'),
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
                    if (errorText != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorText!,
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
                        onPressed: saving
                            ? null
                            : () async {
                                final name = nameCtrl.text.trim();
                                final cal = int.tryParse(
                                  caloriesCtrl.text.trim(),
                                );
                                final p = double.tryParse(
                                      proteinCtrl.text.trim(),
                                    ) ??
                                    0;
                                final c = double.tryParse(
                                      carbsCtrl.text.trim(),
                                    ) ??
                                    0;
                                final f = double.tryParse(
                                      fatCtrl.text.trim(),
                                    ) ??
                                    0;
                                if (name.isEmpty) {
                                  setSheetState(
                                    () => errorText = 'Food name is required.',
                                  );
                                  return;
                                }
                                if (cal == null || cal < 0) {
                                  setSheetState(
                                    () => errorText =
                                        'Enter valid calories (0 or greater).',
                                  );
                                  return;
                                }
                                setSheetState(() {
                                  saving = true;
                                  errorText = null;
                                });
                                try {
                                  await HealthRepository.instance
                                      .updateFoodEntry(
                                    FoodEntry(
                                      id: entry.id,
                                      uid: entry.uid,
                                      name: name,
                                      servingSize: servingCtrl.text.trim(),
                                      mealType: mealType,
                                      calories: cal,
                                      proteinG: p < 0 ? 0 : p,
                                      carbsG: c < 0 ? 0 : c,
                                      fatG: f < 0 ? 0 : f,
                                      fiberG: entry.fiberG,
                                      sugarG: entry.sugarG,
                                      dateKey: entry.dateKey,
                                      recordedAt: entry.recordedAt,
                                      updatedAt: DateTime.now(),
                                    ),
                                  );
                                  if (sheetCtx.mounted) {
                                    Navigator.of(sheetCtx).pop();
                                  }
                                } catch (error) {
                                  setSheetState(() {
                                    saving = false;
                                    errorText =
                                        ErrorMessages.fromFirestore(error);
                                  });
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
                          saving ? 'Saving...' : 'Save changes',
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
    caloriesCtrl.dispose();
    proteinCtrl.dispose();
    carbsCtrl.dispose();
    fatCtrl.dispose();
  }

  Future<void> _showScanHistorySheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.dynamicCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return ListenableBuilder(
          listenable: HealthRepository.instance,
          builder: (_, _) {
            final history = HealthRepository.instance.foodAnalysisHistory;
            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(sheetContext).size.height * 0.72,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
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
                        'AI Scan History',
                        style: TextStyle(
                          color: dark,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Saved metadata from previous meal scans (no images stored).',
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                      const SizedBox(height: 14),
                      if (history.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Center(
                            child: Text(
                              'No AI scan history recorded yet.',
                              style: TextStyle(color: muted, fontSize: 12),
                            ),
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: history.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 9),
                            itemBuilder: (_, index) {
                              final item = history[index];
                              final title = item.itemNames.isNotEmpty
                                  ? item.itemNames.join(', ')
                                  : '${item.itemCount} scanned item${item.itemCount == 1 ? '' : 's'}';
                              final dateLabel =
                                  HealthDateUtils.formatNotificationDateTime(
                                    item.createdAt,
                                  );
                              return Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.dynamicBackground(
                                    const Color(0xFFF5F6F8),
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: dark,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${item.mealType} · ${item.totalCalories} kcal · P ${item.totalProteinG.round()}g C ${item.totalCarbsG.round()}g F ${item.totalFatG.round()}g',
                                            style: TextStyle(
                                              color: muted,
                                              fontSize: 11,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            item.isUncertain
                                                ? '$dateLabel · Estimate flagged uncertain'
                                                : dateLabel,
                                            style: TextStyle(
                                              color: muted,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () async {
                                        try {
                                          await HealthRepository.instance
                                              .deleteFoodAnalysisHistory(
                                                item.id,
                                              );
                                        } catch (error) {
                                          if (!sheetContext.mounted) return;
                                          ScaffoldMessenger.of(
                                            sheetContext,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                ErrorMessages.fromFirestore(
                                                  error,
                                                ),
                                              ),
                                            ),
                                          );
                                        }
                                      },
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        color: muted,
                                        size: 20,
                                      ),
                                      tooltip: 'Delete history item',
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  IconData _mealIcon(String category) {
    switch (category.toLowerCase()) {
      case 'breakfast':
        return Icons.breakfast_dining_outlined;
      case 'lunch':
        return Icons.rice_bowl_outlined;
      case 'dinner':
        return Icons.dinner_dining_outlined;
      default:
        return Icons.apple_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: HealthRepository.instance,
      builder: (context, _) {
        final repo = HealthRepository.instance;
        final todayKey = HealthDateUtils.todayKey;
        final meals = repo.foodEntriesForDate(todayKey);
        final consumed = repo.caloriesConsumedForDate(todayKey);
        final goal = repo.goals.dailyCalories > 0
            ? repo.goals.dailyCalories
            : 2000;
        final remaining = (goal - consumed).clamp(0, goal);
        final progress = (consumed / goal).clamp(0.0, 1.0);
        final p = repo.proteinForDate(todayKey).round();
        final c = repo.carbsForDate(todayKey).round();
        final f = repo.fatForDate(todayKey).round();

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
                        onTap: onBack,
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
                            HealthDateUtils.formatDateUpper(),
                            style: TextStyle(
                              color: muted,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Food diary',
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
                const SizedBox(height: 21),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 19,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.dynamicPeach(const Color(0xFFFFF4EF)),
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(
                      color: AppColors.dynamicDivider(const Color(0xFFFFEAE1)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CONSUMED',
                              style: TextStyle(
                                color: muted,
                                fontSize: 10,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              HealthDateUtils.formatCommaNumber(consumed),
                              style: TextStyle(
                                color: dark,
                                fontSize: 34,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'of ${HealthDateUtils.formatCommaNumber(goal)} kcal',
                              style: TextStyle(
                                color: muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 98,
                        height: 98,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 91,
                              height: 91,
                              child: CircularProgressIndicator(
                                value: progress,
                                strokeWidth: 8,
                                backgroundColor: AppColors.dynamicDivider(
                                  const Color(0xFFE9EDF1),
                                ),
                                valueColor:
                                const AlwaysStoppedAnimation<Color>(
                                  orange,
                                ),
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  HealthDateUtils.formatCommaNumber(remaining),
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: dark,
                                  ),
                                ),
                                Text(
                                  'remaining',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: muted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    _macro(
                      'P',
                      '${p}g / ${repo.goals.dailyProteinG.round()}g',
                      const Color(0xFFBA7893),
                    ),
                    Container(
                      width: 1,
                      height: 17,
                      color: AppColors.dynamicDivider(const Color(0xFFE3E6EA)),
                    ),
                    _macro(
                      'C',
                      '${c}g / ${repo.goals.dailyCarbsG.round()}g',
                      const Color(0xFFB88A69),
                    ),
                    Container(
                      width: 1,
                      height: 17,
                      color: AppColors.dynamicDivider(const Color(0xFFE3E6EA)),
                    ),
                    _macro(
                      'F',
                      '${f}g / ${repo.goals.dailyFatG.round()}g',
                      orange,
                    ),
                  ],
                ),
                const SizedBox(height: 29),
                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Meals',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: dark,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () => _showScanHistorySheet(context),
                          child: Text(
                            'Scan history',
                            style: TextStyle(
                              color: muted,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: onEditMeals,
                          child: const Text(
                            'Add',
                            style: TextStyle(
                              color: orange,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (meals.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.dynamicCard,
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Text(
                      'No meals recorded today yet. Use "Search food" to add a meal.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  )
                else
                  for (var i = 0; i < meals.length; i++) ...[
                    Dismissible(
                      key: ValueKey(meals[i].id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(
                          color: Colors.red.shade400,
                          borderRadius: BorderRadius.circular(17),
                        ),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.white,
                        ),
                      ),
                      onDismissed: (_) async {
                        try {
                          await repo.deleteFoodEntry(meals[i].id);
                        } catch (error) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(ErrorMessages.fromFirestore(error)),
                            ),
                          );
                        }
                      },
                      child: _mealCard(
                        category: meals[i].mealType,
                        name: meals[i].name,
                        calories: '${meals[i].calories} kcal',
                        icon: _mealIcon(meals[i].mealType),
                        onTap: () => _showEditMealSheet(context, meals[i]),
                      ),
                    ),
                    if (i < meals.length - 1) const SizedBox(height: 9),
                  ],
                const SizedBox(height: 23),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onSearchFood,
                        icon: const Icon(
                          Icons.search_rounded,
                          size: 19,
                        ),
                        label: const Text('Search food'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: dark,
                          minimumSize: const Size(0, 51),
                          side: BorderSide(
                            color: AppColors.dynamicDivider(
                              const Color(0xFFE1E4E8),
                            ),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: onScanMeal,
                        icon: const Icon(
                          Icons.camera_alt_outlined,
                          size: 19,
                        ),
                        label: const Text('Scan meal'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: orange,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 51),
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
