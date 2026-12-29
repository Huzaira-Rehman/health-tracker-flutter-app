
import 'package:flutter/material.dart';
import '../utils/app_actions.dart';
import '../repositories/app_preferences_controller.dart';
import '../repositories/health_repository.dart';
import '../utils/unit_converter.dart';
import '../utils/app_themes.dart';

class StreaksAchievementsScreen extends StatefulWidget {
  final VoidCallback onBack;

  const StreaksAchievementsScreen({
    super.key,
    required this.onBack,
  });

  @override
  State<StreaksAchievementsScreen> createState() =>
      _StreaksAchievementsScreenState();
}

class _StreaksAchievementsScreenState
    extends State<StreaksAchievementsScreen> {
  static const Color orange = Color(0xFFFF663B);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get grey => AppColors.dynamicMuted(const Color(0xFF87909C));
  static Color get background => AppColors.dynamicBackground(const Color(0xFFF7F8FA));

  List<_Achievement> get achievements {
    final repo = HealthRepository.instance;
    final stepMet = repo.todaySteps >= repo.goals.dailySteps && repo.todaySteps > 0;
    final waterMet =
        repo.todayWaterMl >= repo.goals.dailyWaterMl && repo.todayWaterMl > 0;
    final workoutCount = repo.workouts.length;
    final sleepMet =
        repo.todaySleepHours >= repo.goals.dailySleepHours &&
        repo.todaySleepHours > 0;
    final mealCount = repo.foodEntries.length;

    return [
      _Achievement(
        title: 'Step starter',
        subtitle: stepMet ? 'Goal reached' : 'Keep walking',
        value: stepMet ? '✓' : '—',
        description:
            'Reach your daily step target (${repo.goals.dailySteps} steps) to unlock this badge.',
        icon: Icons.directions_walk_rounded,
        unlocked: stepMet,
      ),
      _Achievement(
        title: 'Hydration glow',
        subtitle: waterMet ? 'Goal reached' : 'Goal in progress',
        value: waterMet ? '✓' : '—',
        description:
            'Reach your daily water target (${UnitConverter.formatWater(repo.goals.dailyWaterMl, imperial: AppPreferencesController.instance.isImperial)}) to earn this badge.',
        icon: Icons.water_drop_outlined,
        unlocked: waterMet,
      ),
      _Achievement(
        title: 'Move with me',
        subtitle: '$workoutCount workout${workoutCount == 1 ? '' : 's'}',
        value: workoutCount > 0 ? '$workoutCount' : '—',
        description: workoutCount > 0
            ? 'You have completed $workoutCount workout session${workoutCount == 1 ? '' : 's'}. Keep up your movement routine!'
            : 'Complete your first workout session to unlock this badge.',
        icon: Icons.fitness_center_rounded,
        unlocked: workoutCount > 0,
      ),
      _Achievement(
        title: 'Deep rest',
        subtitle: sleepMet ? 'Goal reached' : 'Goal in progress',
        value: sleepMet ? '✓' : '—',
        description:
            'Meet your sleep goal (${repo.goals.dailySleepHours.toStringAsFixed(1)}h) to unlock your rest achievement.',
        icon: Icons.nightlight_round,
        unlocked: sleepMet,
      ),
      _Achievement(
        title: 'Mindful meals',
        subtitle: '$mealCount meal${mealCount == 1 ? '' : 's'}',
        value: mealCount > 0 ? '$mealCount' : '—',
        description: mealCount > 0
            ? 'You have logged $mealCount meal${mealCount == 1 ? '' : 's'}. Continue tracking your nutrition.'
            : 'Log your first meal to unlock this badge.',
        icon: Icons.restaurant_outlined,
        unlocked: mealCount > 0,
      ),
    ];
  }

  void showBadgeDetails(_Achievement achievement) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.dynamicCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE4E6E9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 25),
                _badgeIcon(achievement, 85),
                const SizedBox(height: 17),
                Text(
                  achievement.title,
                  style: TextStyle(
                    color: dark,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  achievement.unlocked
                      ? 'Achievement earned'
                      : 'Achievement in progress',
                  style: const TextStyle(
                    color: orange,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 15),
                Text(
                  achievement.description,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: grey,
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 47,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: orange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: const Text(
                      'Got it',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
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

  Widget _header() {
    return Row(
      children: [
        InkWell(
          onTap: widget.onBack,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: AppColors.dynamicCard,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.chevron_left_rounded,
              color: dark,
              size: 23,
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'YOUR MILESTONES',
                style: TextStyle(
                  color: grey,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Achievements',
                style: TextStyle(
                  color: dark,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: () => AppActions.openNotifications?.call(),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: AppColors.dynamicCard,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.notifications_none_rounded,
                  color: dark,
                  size: 21,
                ),
                if (HealthRepository.instance.unreadNotificationCount > 0)
                  Positioned(
                    top: 8,
                    right: 9,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: orange,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _streakCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 22,
      ),
      decoration: BoxDecoration(
        color: AppColors.dynamicPeach(const Color(0xFFFFF4EE)),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFFFE9DF),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: AppColors.dynamicCard.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(17),
            ),
            child: Icon(
              Icons.auto_awesome_rounded,
              color: dark,
              size: 26,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'PERSONAL BEST',
            style: TextStyle(
              color: grey,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            "You're on a ${HealthRepository.instance.currentStreakDays} day streak.",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: dark,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Consistency looks beautiful on you.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: grey,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _badgeIcon(
      _Achievement achievement,
      double size,
      ) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: achievement.unlocked
              ? [
            const Color(0xFFFF774F),
            const Color(0xFFFFD5C4),
          ]
              : [
            const Color(0xFFFFB199),
            const Color(0xFFFFE6DC),
          ],
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Center(
        child: Text(
          achievement.value,
          style: TextStyle(
            color: achievement.unlocked ? dark : grey,
            fontSize: size * 0.34,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _achievementCard(_Achievement achievement) {
    return Material(
      color: AppColors.dynamicCard,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => showBadgeDetails(achievement),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 145,
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 13,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.dynamicDivider(const Color(0xFFEDF0F2)),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _badgeIcon(achievement, 59),
              const SizedBox(height: 10),
              Text(
                achievement.title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: dark,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                achievement.subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: grey,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _achievementsGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GridView.builder(
          itemCount: achievements.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate:
          const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: 145,
          ),
          itemBuilder: (context, index) {
            return _achievementCard(achievements[index]);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: HealthRepository.instance,
      builder: (context, _) {
        return ColoredBox(
          color: background,
          child: SafeArea(
            top: false,
            bottom: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 25),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _header(),
                      const SizedBox(height: 19),
                      _streakCard(),
                      const SizedBox(height: 22),
                      Text(
                        'Earned badges',
                        style: TextStyle(
                          color: dark,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 13),
                      _achievementsGrid(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Achievement {
  final String title;
  final String subtitle;
  final String value;
  final String description;
  final IconData icon;
  final bool unlocked;

  const _Achievement({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.description,
    required this.icon,
    required this.unlocked,
  });
}
