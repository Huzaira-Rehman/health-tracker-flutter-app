
import 'package:flutter/material.dart';
import '../utils/app_actions.dart';
import '../repositories/health_repository.dart';
import '../utils/date_utils.dart';
import '../utils/app_themes.dart';

class WorkoutDashboardScreen extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onStartWorkout;
  final VoidCallback onOpenHistory;

  const WorkoutDashboardScreen({
    super.key,
    required this.onBack,
    required this.onStartWorkout,
    required this.onOpenHistory,
  });

  static const Color orange = Color(0xFFFF6538);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get muted => AppColors.dynamicMuted(const Color(0xFF7B8798));
  static Color get background => AppColors.dynamicBackground(const Color(0xFFF5F6F8));

  Widget _header() {
    return Row(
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'THIS WEEK',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 1.6,
                  color: muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Workouts',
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
            ),
          ),
        ),
      ],
    );
  }

  Widget _progressCard() {
    final repo = HealthRepository.instance;
    final count = repo.workoutsThisWeek();
    final goal = repo.goals.weeklyWorkouts > 0 ? repo.goals.weeklyWorkouts : 4;
    final progress = (count / goal).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      height: 215,
      decoration: BoxDecoration(
        color: AppColors.dynamicPeach(const Color(0xFFFFF4EE)),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFFFEAE0),
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            top: 18,
            left: 20,
            child: Icon(
              Icons.fitness_center_rounded,
              size: 22,
              color: orange,
            ),
          ),
          Center(
            child: SizedBox(
              width: 174,
              height: 174,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 174,
                    height: 174,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 10,
                      strokeCap: StrokeCap.round,
                      backgroundColor: const Color(0xFFE9EDF1),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        orange,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: dark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'of $goal workouts',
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
          ),
        ],
      ),
    );
  }

  Widget _statItem(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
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

  Widget _statistics() {
    final repo = HealthRepository.instance;
    final weekStart = HealthDateUtils.startOfWeek(DateTime.now());
    final weekWorkouts = repo.workouts
        .where((w) => !w.startedAt.toLocal().isBefore(weekStart))
        .toList();
    final totalMin = weekWorkouts.fold(0, (s, w) => s + w.durationMinutes);
    final totalKcal =
        weekWorkouts.fold(0, (s, w) => s + (w.caloriesBurned ?? 0));
    final streak = repo.currentStreakDays;

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 20,
      ),
      child: Row(
        children: [
          _statItem('$totalMin min', 'Duration'),
          Container(
            height: 32,
            width: 1,
            color: AppColors.dynamicDivider(const Color(0xFFE5E7EB)),
          ),
          _statItem('$totalKcal kcal', 'Burned'),
          Container(
            height: 32,
            width: 1,
            color: AppColors.dynamicDivider(const Color(0xFFE5E7EB)),
          ),
          _statItem('$streak days', 'Streak'),
        ],
      ),
    );
  }

  Widget _workoutItem({
    required String date,
    required String workout,
    required String details,
  }) {
    return Material(
      color: AppColors.dynamicCard,
      child: InkWell(
        onTap: onOpenHistory,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 14,
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.dynamicPeach(const Color(0xFFFFF1EA)),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.fitness_center_rounded,
                  color: orange,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      date,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: dark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      workout,
                      style: TextStyle(
                        fontSize: 11,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                details,
                style: TextStyle(
                  fontSize: 10,
                  color: muted,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: muted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _details() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Details',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: dark,
              ),
            ),
            TextButton.icon(
              onPressed: onOpenHistory,
              icon: const Icon(
                Icons.history_rounded,
                size: 18,
              ),
              label: const Text(
                'View History',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: orange,
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        ClipRRect(
          borderRadius: BorderRadius.circular(17),
          child: Builder(
            builder: (context) {
              final recent = HealthRepository.instance.workouts.take(3).toList();
              if (recent.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  color: Colors.white,
                  child: Text(
                    'No workouts recorded yet. Start a workout to log your progress.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < recent.length; i++) ...[
                    _workoutItem(
                      date: HealthDateUtils.formatShortDate(recent[i].startedAt),
                      workout: recent[i].title,
                      details: recent[i].caloriesBurned != null
                          ? '${recent[i].durationMinutes} min · ${recent[i].caloriesBurned} kcal'
                          : '${recent[i].durationMinutes} min',
                    ),
                    if (i < recent.length - 1)
                      const Divider(
                        height: 1,
                        color: Color(0xFFF0F1F3),
                      ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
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
            padding: const EdgeInsets.fromLTRB(
              20,
              16,
              20,
              28,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(),
                const SizedBox(height: 22),
                _progressCard(),
                _statistics(),
                const SizedBox(height: 6),
                _details(),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: onStartWorkout,
                    icon: const Icon(
                      Icons.add_rounded,
                      size: 21,
                    ),
                    label: const Text(
                      'Start a workout',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: orange,
                      foregroundColor: Colors.white,
                      elevation: 3,
                      shadowColor: orange.withValues(alpha: 0.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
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
