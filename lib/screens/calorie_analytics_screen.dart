import 'package:flutter/material.dart';
import '../utils/app_actions.dart';
import '../repositories/health_repository.dart';
import '../utils/date_utils.dart';
import '../utils/health_calculations.dart';
import '../utils/app_themes.dart';

class CalorieAnalyticsScreen extends StatelessWidget {
  final VoidCallback onBack;

  const CalorieAnalyticsScreen({
    super.key,
    required this.onBack,
  });

  static const Color orange = Color(0xFFFF6538);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get muted => AppColors.dynamicMuted(const Color(0xFF7B8798));
  static Color get background => AppColors.dynamicBackground(const Color(0xFFF5F6F8));

  Widget _stat(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: dark,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bar(double height, String day, bool active) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            width: 24,
            height: height,
            decoration: BoxDecoration(
              color: active
                  ? orange
                  : const Color(0xFFF0F1F3),
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            day,
            style: TextStyle(
              fontSize: 10,
              color: muted,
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
        final weekly = repo.dailyCalorieTotals(7);
        final avg = HealthCalculations.average(weekly).round();
        final consumedToday = repo.todayCaloriesConsumed;
        final burnedToday = repo.todayCaloriesBurned;
        final goal = repo.goals.dailyCalories > 0
            ? repo.goals.dailyCalories
            : 2000;
        final maxVal = weekly.fold<int>(goal, (m, v) => v > m ? v : m);
        const dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
        final recentDates = HealthDateUtils.recentDays(7);
        final daysLogged = weekly.where((c) => c > 0).length;

        return ColoredBox(
          color: background,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    InkWell(
                      onTap: onBack,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 40,
                        height: 40,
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
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LAST 7 DAYS',
                            style: TextStyle(
                              fontSize: 10,
                              letterSpacing: 1.6,
                              color: muted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Calorie analytics',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: dark,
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
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  height: 195,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4EF),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFFFE9DF),
                    ),
                  ),
                  child: Stack(
                    children: [
                      const Positioned(
                        top: 18,
                        left: 18,
                        child: Icon(
                          Icons.local_fire_department_outlined,
                          color: orange,
                          size: 23,
                        ),
                      ),
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              HealthDateUtils.formatCommaNumber(avg),
                              style: TextStyle(
                                fontSize: 38,
                                fontWeight: FontWeight.w800,
                                color: dark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'kcal daily average',
                              style: TextStyle(
                                fontSize: 12,
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _stat(
                      HealthDateUtils.formatCommaNumber(consumedToday),
                      'Consumed',
                    ),
                    Container(
                      height: 37,
                      width: 1,
                      color: const Color(0xFFE4E7EC),
                    ),
                    _stat(
                      HealthDateUtils.formatCommaNumber(burnedToday),
                      'Burned',
                    ),
                    Container(
                      height: 37,
                      width: 1,
                      color: const Color(0xFFE4E7EC),
                    ),
                    _stat(
                      HealthDateUtils.formatCommaNumber(goal),
                      'Goal',
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Your trend',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: dark,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Showing the last 7 days of logged calories.'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      child: const Text(
                        '7 days',
                        style: TextStyle(
                          fontSize: 11,
                          color: orange,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  height: 165,
                  padding: const EdgeInsets.fromLTRB(
                    12,
                    20,
                    12,
                    14,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.dynamicCard,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(7, (i) {
                      final h = maxVal > 0
                          ? (weekly[i] / maxVal * 105).clamp(6.0, 105.0)
                          : 6.0;
                      return _bar(
                        h,
                        dayLetters[recentDates[i].weekday - 1],
                        i == 6,
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 25),
                Text(
                  'Details',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: dark,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 15,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.dynamicCard,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 35,
                        height: 35,
                        decoration: BoxDecoration(
                          color: AppColors.dynamicPeach(const Color(0xFFFFF1EA)),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.local_fire_department_outlined,
                          color: orange,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Daily target',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: dark,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${HealthDateUtils.formatCommaNumber(goal)} kcal',
                              style: TextStyle(
                                fontSize: 11,
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '$daysLogged days logged',
                        style: TextStyle(
                          fontSize: 10,
                          color: muted,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: dark,
                        size: 20,
                      ),
                    ],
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
