
import 'package:flutter/material.dart';
import '../utils/app_actions.dart';
import '../repositories/health_repository.dart';
import '../utils/date_utils.dart';
import '../utils/app_themes.dart';

class CalorieDashboardScreen extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback? onOpenAnalytics;
  final VoidCallback? onAddFood;
  final VoidCallback? onOpenFoodDiary;

  const CalorieDashboardScreen({
    super.key,
    required this.onBack,
    this.onOpenAnalytics,
    this.onAddFood,
    this.onOpenFoodDiary,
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
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _meal(
      String name,
      String description,
      String calories,
      ) {
    return InkWell(
      onTap: onOpenFoodDiary,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 14,
        ),
        color: Colors.white,
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.dynamicPeach(const Color(0xFFFFF1EA)),
                borderRadius: BorderRadius.circular(12),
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
                    name,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: dark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 11,
                      color: muted,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              calories,
              style: TextStyle(
                fontSize: 11,
                color: muted,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              size: 19,
              color: dark,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: HealthRepository.instance,
      builder: (context, _) {
        final repo = HealthRepository.instance;
        final consumed = repo.todayCaloriesConsumed;
        final burned = repo.todayCaloriesBurned;
        final goal = repo.goals.dailyCalories > 0
            ? repo.goals.dailyCalories
            : 2000;
        final remaining = (goal - consumed).clamp(0, goal);
        final progress = (consumed / goal).clamp(0.0, 1.0);
        final todayMeals = repo.foodEntriesForDate(HealthDateUtils.todayKey);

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
                            "TODAY'S ENERGY",
                            style: TextStyle(
                              fontSize: 10,
                              letterSpacing: 1.8,
                              color: muted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Calories',
                            style: TextStyle(
                              fontSize: 22,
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
                          size: 23,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                InkWell(
                  onTap: onOpenAnalytics,
                  borderRadius: BorderRadius.circular(22),
                  child: Container(
                    height: 205,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF4EF),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const Positioned(
                          left: 19,
                          top: 19,
                          child: Icon(
                            Icons.local_fire_department_outlined,
                            color: orange,
                            size: 23,
                          ),
                        ),
                        SizedBox(
                          width: 156,
                          height: 156,
                          child: CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 11,
                            backgroundColor:
                            const Color(0xFFE9EDF1),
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
                                fontSize: 31,
                                fontWeight: FontWeight.w800,
                                color: dark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'kcal remaining',
                              style: TextStyle(
                                fontSize: 11,
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _stat(
                      HealthDateUtils.formatCommaNumber(consumed),
                      'Consumed',
                    ),
                    Container(
                      height: 38,
                      width: 1,
                      color: const Color(0xFFE4E7EC),
                    ),
                    _stat(
                      HealthDateUtils.formatCommaNumber(burned),
                      'Burned',
                    ),
                    Container(
                      height: 38,
                      width: 1,
                      color: const Color(0xFFE4E7EC),
                    ),
                    _stat(
                      HealthDateUtils.formatCommaNumber(goal),
                      'Goal',
                    ),
                  ],
                ),
                const SizedBox(height: 29),
                Text(
                  "Today's meals",
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: dark,
                  ),
                ),
                const SizedBox(height: 13),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: todayMeals.isEmpty
                      ? Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          color: Colors.white,
                          child: Text(
                            'No meals logged today yet. Tap "Add food" to record a meal.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: muted),
                          ),
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < todayMeals.length; i++) ...[
                              _meal(
                                todayMeals[i].mealType,
                                todayMeals[i].name,
                                '${todayMeals[i].calories} kcal',
                              ),
                              if (i < todayMeals.length - 1)
                                const Divider(
                                  height: 1,
                                  indent: 62,
                                  color: Color(0xFFF0F1F3),
                                ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: 21),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: onAddFood,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text(
                      'Add food',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: orange,
                      foregroundColor: Colors.white,
                      elevation: 3,
                      shadowColor:
                      orange.withValues(alpha: 0.25),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(14),
                      ),
                    ),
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
