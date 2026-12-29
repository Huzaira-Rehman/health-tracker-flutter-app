
import 'package:flutter/material.dart';

import '../repositories/app_preferences_controller.dart';
import '../repositories/health_repository.dart';
import '../utils/unit_converter.dart';
import '../utils/date_utils.dart';
import '../utils/health_calculations.dart';
import '../utils/app_themes.dart';

class WeeklyHealthReportScreen extends StatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onOpenSteps;
  final VoidCallback onOpenWater;
  final VoidCallback onOpenSleep;
  final VoidCallback onOpenNutrition;

  const WeeklyHealthReportScreen({
    super.key,
    required this.onBack,
    required this.onOpenSteps,
    required this.onOpenWater,
    required this.onOpenSleep,
    required this.onOpenNutrition,
  });

  @override
  State<WeeklyHealthReportScreen> createState() =>
      _WeeklyHealthReportScreenState();
}

class _WeeklyHealthReportScreenState
    extends State<WeeklyHealthReportScreen> {
  static const Color orange = Color(0xFFFF663B);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get muted => AppColors.dynamicMuted(const Color(0xFF7B8798));
  static Color get background => AppColors.dynamicBackground(const Color(0xFFF6F7F9));
  static Color get peach => AppColors.dynamicPeach(const Color(0xFFFFF1EA));

  int selectedWeek = 0;

  String get weekLabel {
    if (selectedWeek == 0) return 'This week';
    if (selectedWeek == 1) return 'Last week';
    return '2 weeks ago';
  }

  List<DateTime> _weekDates() {
    final end = HealthDateUtils.startOfLocalDay(DateTime.now())
        .subtract(Duration(days: selectedWeek * 7));
    return HealthDateUtils.recentDays(7, end: end);
  }

  void changeWeek(int value) {
    setState(() {
      selectedWeek = value;
    });
  }

  Widget buildHeader() {
    return Row(
      children: [
        InkWell(
          onTap: widget.onBack,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.dynamicCard,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 17,
              color: dark,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'YOUR PROGRESS',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w700,
                  color: muted,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Weekly health report',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: dark,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.dynamicCard,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.calendar_month_outlined,
            color: orange,
          ),
        ),
      ],
    );
  }

  Widget buildWeekSelector() {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: List.generate(3, (index) {
          final labels = [
            'This week',
            'Last week',
            '2 weeks ago',
          ];

          final isSelected = selectedWeek == index;

          return Expanded(
            child: InkWell(
              onTap: () => changeWeek(index),
              borderRadius: BorderRadius.circular(11),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? orange
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  labels[index],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isSelected
                        ? Colors.white
                        : muted,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget buildOverviewCard(int score, bool hasData) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: peach,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.dynamicPeach(const Color(0xFFFFE4D8)),
        ),
      ),
      child: Column(
        children: [
          const Text(
            'YOUR WEEKLY WELLNESS',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
              color: orange,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: 155,
            height: 155,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 145,
                  height: 145,
                  child: CircularProgressIndicator(
                    value: score / 100,
                    strokeWidth: 11,
                    strokeCap: StrokeCap.round,
                    backgroundColor:
                    const Color(0xFFFFDCCB),
                    valueColor:
                    const AlwaysStoppedAnimation<Color>(
                      orange,
                    ),
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$score',
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        color: dark,
                      ),
                    ),
                    Text(
                      'out of 100',
                      style: TextStyle(
                        fontSize: 12,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 17),
          Text(
            hasData
                ? 'Keep building healthy habits!'
                : 'No activity logged yet',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: dark,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            hasData
                ? 'Calculated from your saved steps, hydration, sleep, and nutrition logs.'
                : 'Log your daily activities to generate your weekly report.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: dark,
      ),
    );
  }

  Widget buildProgressChart(List<double> values, List<String> days) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: AppColors.dynamicDivider(const Color(0xFFF0F1F3)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Daily activity',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: dark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            weekLabel,
            style: TextStyle(
              fontSize: 11,
              color: muted,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 155,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (index) {
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: values[index].clamp(0.0, 1.0),
                            child: Container(
                              width: 21,
                              decoration: BoxDecoration(
                                color: index == 6
                                    ? orange
                                    : const Color(0xFFFFC6B0),
                                borderRadius:
                                BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        days[index],
                        style: TextStyle(
                          fontSize: 11,
                          color: muted,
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

  Widget buildMetricCard({
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
    required double progress,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: AppColors.dynamicCard,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: AppColors.dynamicDivider(const Color(0xFFF0F1F3)),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: peach,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    icon,
                    color: orange,
                    size: 19,
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.arrow_outward_rounded,
                  color: orange,
                  size: 17,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: muted,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: dark,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 10,
                color: muted,
              ),
            ),
            const SizedBox(height: 13),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor:
                const Color(0xFFF0F1F3),
                valueColor:
                const AlwaysStoppedAnimation<Color>(
                  orange,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildHighlights(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: peach,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.auto_awesome_rounded,
            color: orange,
            size: 23,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Weekly highlight',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: dark,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.6,
                    color: muted,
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
        final repo = HealthRepository.instance;
        final goals = repo.goals;
        final dates = _weekDates();
        const weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
        final dayLabels = dates.map((d) => weekdayLetters[d.weekday - 1]).toList();

        var totalSteps = 0;
        var waterLoggedDays = 0;
        var totalWaterMl = 0;
        var sleepLoggedDays = 0;
        var totalSleepHours = 0.0;
        var nutritionGoalsAchieved = 0;
        var loggedDays = 0;

        final dailyScores = <double>[];
        for (final date in dates) {
          final key = HealthDateUtils.dateKey(date);
          final steps = repo.stepsForDate(key);
          final water = repo.waterMlForDate(key);
          final sleep = repo.sleepForDate(key)?.durationHours ?? 0.0;
          final calories = repo.caloriesConsumedForDate(key);

          totalSteps += steps;
          if (water > 0) {
            waterLoggedDays++;
            totalWaterMl += water;
          }
          if (sleep > 0) {
            sleepLoggedDays++;
            totalSleepHours += sleep;
          }
          if (calories > 0 &&
              goals.dailyCalories > 0 &&
              calories >= goals.dailyCalories * 0.8 &&
              calories <= goals.dailyCalories * 1.15) {
            nutritionGoalsAchieved++;
          }
          final dayScore = HealthCalculations.calculateDailyWellnessScore(
            steps: steps,
            stepGoal: goals.dailySteps,
            waterMl: water,
            waterGoalMl: goals.dailyWaterMl,
            sleepHours: sleep,
            sleepGoalHours: goals.dailySleepHours,
            caloriesConsumed: calories,
            calorieGoal: goals.dailyCalories,
          );
          if (dayScore > 0) loggedDays++;
          dailyScores.add(dayScore / 100.0);
        }

        final avgScore = loggedDays > 0
            ? ((dailyScores.reduce((a, b) => a + b) / loggedDays) * 100).round()
            : 0;
        final avgWaterMl =
            waterLoggedDays > 0 ? totalWaterMl / waterLoggedDays : 0.0;
        final avgSleepHours =
            sleepLoggedDays > 0 ? totalSleepHours / sleepLoggedDays : 0.0;
        final hasData = loggedDays > 0;

        final stepProgress = goals.dailySteps > 0
            ? (totalSteps / (goals.dailySteps * 7)).clamp(0.0, 1.0)
            : 0.0;
        final waterProgress = goals.dailyWaterMl > 0
            ? (avgWaterMl / goals.dailyWaterMl).clamp(0.0, 1.0)
            : 0.0;
        final sleepProgress = goals.dailySleepHours > 0
            ? (avgSleepHours / goals.dailySleepHours).clamp(0.0, 1.0)
            : 0.0;
        final nutritionProgress =
            (nutritionGoalsAchieved / 7.0).clamp(0.0, 1.0);

        final highlightMessage = hasData
            ? 'You logged activity on $loggedDays of 7 days with ${HealthDateUtils.formatCommaNumber(totalSteps)} total steps. Keep tracking consistently!'
            : 'No records logged for $weekLabel yet. Start adding steps, water, sleep, or meals to see your highlights.';

        return ColoredBox(
          color: background,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              20, 16, 20, 32,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildHeader(),
                const SizedBox(height: 23),
                buildWeekSelector(),
                const SizedBox(height: 19),
                buildOverviewCard(avgScore, hasData),
                const SizedBox(height: 26),
                buildSectionTitle('Weekly progress'),
                const SizedBox(height: 13),
                buildProgressChart(dailyScores, dayLabels),
                const SizedBox(height: 25),
                buildSectionTitle('Your health summary'),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: buildMetricCard(
                        icon: Icons.directions_walk_rounded,
                        title: 'Movement',
                        value: HealthDateUtils.formatCommaNumber(totalSteps),
                        subtitle: 'Total steps',
                        progress: stepProgress,
                        onTap: widget.onOpenSteps,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: buildMetricCard(
                        icon: Icons.water_drop_outlined,
                        title: 'Hydration',
                        value: UnitConverter.formatWater(
                          avgWaterMl.round(),
                          imperial: AppPreferencesController.instance.isImperial,
                        ),
                        subtitle: 'Daily average',
                        progress: waterProgress,
                        onTap: widget.onOpenWater,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: buildMetricCard(
                        icon: Icons.nightlight_outlined,
                        title: 'Sleep',
                        value: HealthDateUtils.formatDurationHours(avgSleepHours),
                        subtitle: 'Daily average',
                        progress: sleepProgress,
                        onTap: widget.onOpenSleep,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: buildMetricCard(
                        icon: Icons.restaurant_outlined,
                        title: 'Nutrition',
                        value: '$nutritionGoalsAchieved goals',
                        subtitle: 'Goals achieved',
                        progress: nutritionProgress,
                        onTap: widget.onOpenNutrition,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                buildSectionTitle('Your highlights'),
                const SizedBox(height: 13),
                buildHighlights(highlightMessage),
                const SizedBox(height: 18),
                Text(
                  'Summary averages are calculated from your saved Firestore records for each 7-day window.',
                  style: TextStyle(
                    fontSize: 11,
                    color: muted,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
