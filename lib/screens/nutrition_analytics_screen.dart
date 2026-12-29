
import 'package:flutter/material.dart';
import '../repositories/health_repository.dart';
import '../utils/date_utils.dart';
import '../utils/health_calculations.dart';
import '../utils/app_themes.dart';

class NutritionAnalyticsScreen extends StatefulWidget {
  final VoidCallback onBack;

  const NutritionAnalyticsScreen({
    super.key,
    required this.onBack,
  });

  @override
  State<NutritionAnalyticsScreen> createState() =>
      _NutritionAnalyticsScreenState();
}

class _NutritionAnalyticsScreenState
    extends State<NutritionAnalyticsScreen> {
  static const Color orange = Color(0xFFFF6538);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get muted => AppColors.dynamicMuted(const Color(0xFF7B8798));
  static Color get background => AppColors.dynamicBackground(const Color(0xFFF5F6F8));

  String _selectedPeriod = 'Week';

  List<String> get _weekDayLabels {
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return HealthDateUtils.recentDays(7)
        .map((d) => letters[d.weekday - 1])
        .toList();
  }

  List<double> get _calories {
    final repo = HealthRepository.instance;
    if (_selectedPeriod == 'Week') {
      return repo.dailyCalorieTotals(7).map((e) => e.toDouble()).toList();
    }
    if (_selectedPeriod == 'Month') {
      final raw = repo.dailyCalorieTotals(28);
      return List.generate(7, (i) {
        final slice = raw.sublist(i * 4, i * 4 + 4);
        return HealthCalculations.average(slice);
      });
    }
    final raw = repo.dailyCalorieTotals(365);
    return List.generate(12, (i) {
      final start = (i * raw.length ~/ 12).clamp(0, raw.length - 1);
      final end = ((i + 1) * raw.length ~/ 12).clamp(start + 1, raw.length);
      return HealthCalculations.average(raw.sublist(start, end));
    });
  }

  double get _averageCalories => HealthCalculations.average(_calories);

  List<Widget> _buildRealInsights() {
    final repo = HealthRepository.instance;
    final avg = _averageCalories;
    final goal = repo.goals.dailyCalories > 0 ? repo.goals.dailyCalories : 2000;
    final todayProtein = repo.proteinForDate(HealthDateUtils.todayKey);
    final proteinGoal = repo.goals.dailyProteinG > 0 ? repo.goals.dailyProteinG : 100.0;
    final mealCount = repo.foodEntries.length;

    if (mealCount == 0) {
      return [
        _insightCard(
          icon: Icons.restaurant_outlined,
          title: 'No meals logged yet',
          description:
              'Add meals in your food diary to see personalized calorie and macro summaries.',
          color: muted,
        ),
      ];
    }

    final diffPct = (((avg - goal) / goal) * 100).round();
    final calorieDesc = avg <= 0
        ? 'No calories logged during this period.'
        : (diffPct.abs() <= 10
            ? 'Your period average (${avg.round()} kcal) is within 10% of your $goal kcal target.'
            : (diffPct < 0
                ? 'Your period average (${avg.round()} kcal) is ${diffPct.abs()}% below your $goal kcal target.'
                : 'Your period average (${avg.round()} kcal) is $diffPct% above your $goal kcal target.'));

    final proteinDesc = todayProtein <= 0
        ? 'No protein logged today yet (target: ${proteinGoal.round()} g).'
        : 'Today: ${todayProtein.round()} g of ${proteinGoal.round()} g protein logged.';

    return [
      _insightCard(
        icon: Icons.local_fire_department_outlined,
        title: 'Calorie summary ($_selectedPeriod)',
        description: calorieDesc,
        color: orange,
      ),
      _insightCard(
        icon: Icons.fitness_center_rounded,
        title: 'Daily protein progress',
        description: proteinDesc,
        color: const Color(0xFF49A788),
      ),
      _insightCard(
        icon: Icons.check_circle_outline_rounded,
        title: 'Total logged meals',
        description: '$mealCount meal${mealCount == 1 ? '' : 's'} saved to your food diary.',
        color: const Color(0xFFB87794),
      ),
    ];
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: dark,
        fontSize: 17,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _periodSelector() {
    return Row(
      children: ['Week', 'Month', 'Year'].map((period) {
        final selected = _selectedPeriod == period;

        return Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _selectedPeriod = period;
              });
            },
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: selected ? orange : Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                period,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected ? Colors.white : muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _calorieChart() {
    final rawMax = _calories.fold<double>(0, (a, b) => a > b ? a : b);
    final maxValue = rawMax <= 0 ? 1.0 : rawMax;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Calories consumed',
            style: TextStyle(
              color: muted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _averageCalories.toStringAsFixed(0),
                style: TextStyle(
                  color: dark,
                  fontSize: 29,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Padding(
                padding: EdgeInsets.only(left: 6, bottom: 5),
                child: Text(
                  'kcal avg.',
                  style: TextStyle(
                    color: muted,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 175,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(_calories.length, (index) {
                final barHeight =
                    (_calories[index] / maxValue) * 135;

                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        height: barHeight,
                        width: _selectedPeriod == 'Year' ? 12 : 21,
                        decoration: BoxDecoration(
                          color: index == _calories.length - 1
                              ? orange
                              : const Color(0xFFFFD9CC),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _selectedPeriod == 'Week'
                            ? _weekDayLabels[index]
                            : (_selectedPeriod == 'Month'
                                ? 'B${index + 1}'
                                : 'M${index + 1}'),
                        style: TextStyle(
                          color: muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _macroRow({
    required String title,
    required String amount,
    required double progress,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: dark,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                amount,
                style: TextStyle(
                  color: muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              backgroundColor: const Color(0xFFF0F1F3),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _macroCard() {
    final repo = HealthRepository.instance;
    final key = HealthDateUtils.todayKey;
    final p = repo.proteinForDate(key);
    final c = repo.carbsForDate(key);
    final f = repo.fatForDate(key);
    final pGoal = repo.goals.dailyProteinG > 0 ? repo.goals.dailyProteinG : 100;
    final cGoal = repo.goals.dailyCarbsG > 0 ? repo.goals.dailyCarbsG : 250;
    final fGoal = repo.goals.dailyFatG > 0 ? repo.goals.dailyFatG : 65;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Daily macro intake',
            style: TextStyle(
              color: dark,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 22),
          _macroRow(
            title: 'Protein',
            amount: '${p.round()} / ${pGoal.round()} g',
            progress: (p / pGoal).clamp(0.0, 1.0),
            color: const Color(0xFFB87794),
          ),
          _macroRow(
            title: 'Carbohydrates',
            amount: '${c.round()} / ${cGoal.round()} g',
            progress: (c / cGoal).clamp(0.0, 1.0),
            color: const Color(0xFFC49A6C),
          ),
          _macroRow(
            title: 'Fat',
            amount: '${f.round()} / ${fGoal.round()} g',
            progress: (f / fGoal).clamp(0.0, 1.0),
            color: orange,
          ),
        ],
      ),
    );
  }

  Widget _insightCard({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: color,
              size: 22,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: dark,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: TextStyle(
                    color: muted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: HealthRepository.instance,
      builder: (context, _) {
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
                        'YOUR NUTRITION',
                        style: TextStyle(
                          color: muted,
                          fontSize: 10,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Nutrition analytics',
                        style: TextStyle(
                          color: dark,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.more_horiz_rounded,
                  color: dark,
                ),
              ],
            ),
            const SizedBox(height: 24),
            _periodSelector(),
            const SizedBox(height: 24),
            _sectionTitle('Calorie overview'),
            const SizedBox(height: 12),
            _calorieChart(),
            const SizedBox(height: 25),
            _sectionTitle('Macronutrients'),
            const SizedBox(height: 12),
            _macroCard(),
            const SizedBox(height: 25),
            _sectionTitle('Nutrition insights'),
            const SizedBox(height: 12),
            ..._buildRealInsights(),
          ],
        ),
      ),
        );
      },
    );
  }
}
