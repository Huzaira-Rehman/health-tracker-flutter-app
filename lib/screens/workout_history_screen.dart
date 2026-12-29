
import 'package:flutter/material.dart';
import '../repositories/health_repository.dart';
import '../utils/date_utils.dart';
import '../utils/app_themes.dart';

class WorkoutHistoryScreen extends StatefulWidget {
  final VoidCallback onBack;

  const WorkoutHistoryScreen({
    super.key,
    required this.onBack,
  });

  @override
  State<WorkoutHistoryScreen> createState() =>
      _WorkoutHistoryScreenState();
}

class _WorkoutHistoryScreenState extends State<WorkoutHistoryScreen> {
  static const Color orange = Color(0xFFFF663B);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get muted => AppColors.dynamicMuted(const Color(0xFF7C8796));
  static Color get background => AppColors.dynamicBackground(const Color(0xFFF6F7F9));

  String selectedFilter = 'All';

  List<_WorkoutRecord> get workouts {
    return HealthRepository.instance.workouts.map((w) {
      final icon = w.category == 'Walking'
          ? Icons.directions_walk_rounded
          : (w.category == 'Mobility'
              ? Icons.self_improvement_rounded
              : Icons.fitness_center_rounded);
      return _WorkoutRecord(
        id: w.id,
        title: w.title,
        date: HealthDateUtils.formatShortDate(w.startedAt),
        duration: w.durationMinutes,
        calories: w.caloriesBurned ?? 0,
        category: w.category,
        imageUrl: '',
        icon: icon,
      );
    }).toList();
  }

  List<_WorkoutRecord> get filteredWorkouts {
    if (selectedFilter == 'All') {
      return workouts;
    }

    return workouts
        .where((workout) => workout.category == selectedFilter)
        .toList();
  }

  int get totalMinutes {
    return filteredWorkouts.fold(
      0,
      (sum, workout) => sum + workout.duration,
    );
  }

  int get totalCalories {
    return filteredWorkouts.fold(
      0,
      (sum, workout) => sum + workout.calories,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: HealthRepository.instance,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: background,
          body: SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 25),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSummaryCard(),
                        const SizedBox(height: 24),
                        _buildSectionTitle(
                          'Weekly Activity',
                          'Last 7 days',
                        ),
                        const SizedBox(height: 14),
                        _buildWeeklyChart(),
                        const SizedBox(height: 26),
                        _buildSectionTitle(
                          'Workout History',
                          '${filteredWorkouts.length} sessions',
                        ),
                        const SizedBox(height: 16),
                        _buildFilters(),
                        const SizedBox(height: 17),
                        if (filteredWorkouts.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppColors.dynamicCard,
                              borderRadius: BorderRadius.circular(19),
                            ),
                            child: Text(
                              'No workout sessions logged yet.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: muted, fontSize: 12),
                            ),
                          )
                        else
                          ...filteredWorkouts.map(
                            (workout) => _buildWorkoutCard(workout),
                          ),
                      ],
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

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 15, 20, 15),
      child: Row(
        children: [
          InkWell(
            onTap: widget.onBack,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                color: AppColors.dynamicCard,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.arrow_back_ios_new,
                color: dark,
                size: 18,
              ),
            ),
          ),
          Expanded(
            child: Text(
              'Workout History',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: dark,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 42),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFFF663B),
            Color(0xFFFF9169),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.insights_rounded,
                color: Colors.white,
                size: 21,
              ),
              SizedBox(width: 9),
              Text(
                'Your Workout Summary',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Keep moving, you are doing great!',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _summaryStat(
                  '${filteredWorkouts.length}',
                  'Workouts',
                  Icons.fitness_center_rounded,
                ),
              ),
              Container(
                height: 45,
                width: 1,
                color: Colors.white24,
              ),
              Expanded(
                child: _summaryStat(
                  '$totalMinutes',
                  'Minutes',
                  Icons.timer_outlined,
                ),
              ),
              Container(
                height: 45,
                width: 1,
                color: Colors.white24,
              ),
              Expanded(
                child: _summaryStat(
                  '$totalCalories',
                  'Kcal',
                  Icons.local_fire_department_outlined,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryStat(
      String value,
      String label,
      IconData icon,
      ) {
    return Column(
      children: [
        Icon(
          icon,
          color: Colors.white,
          size: 19,
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 23,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.85),
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(
      String title,
      String subtitle,
      ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            color: dark,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          subtitle,
          style: TextStyle(
            color: muted,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyChart() {
    final recentDates = HealthDateUtils.recentDays(7);
    const weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final days = recentDates.map((d) => weekdayLetters[d.weekday - 1]).toList();
    final minutes = recentDates.map((date) {
      final key = HealthDateUtils.dateKey(date);
      return HealthRepository.instance.workouts
          .where((w) => w.dateKey == key)
          .fold<int>(0, (sum, w) => sum + w.durationMinutes)
          .toDouble();
    }).toList();
    final maxMinutes = minutes.fold<double>(0.0, (m, v) => v > m ? v : m);
    final hasData = maxMinutes > 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
      decoration: BoxDecoration(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Activity Overview',
            style: TextStyle(
              color: dark,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasData
                ? 'Workout minutes per day'
                : 'No workouts logged in the last 7 days',
            style: TextStyle(
              color: muted,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 145,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(
                7,
                    (index) => Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: maxMinutes > 0
                                ? (minutes[index] / maxMinutes).clamp(0.0, 1.0)
                                : 0.0,
                            child: Container(
                              width: 24,
                              decoration: BoxDecoration(
                                color: index == 6
                                    ? orange
                                    : const Color(0xFFFFD9C9),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        days[index],
                        style: TextStyle(
                          color: index == 6 ? orange : muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    final filters = [
      'All',
      'Strength',
      'Walking',
      'Mobility',
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final isSelected = selectedFilter == filter;

          return Padding(
            padding: const EdgeInsets.only(right: 9),
            child: InkWell(
              onTap: () {
                setState(() {
                  selectedFilter = filter;
                });
              },
              borderRadius: BorderRadius.circular(25),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 17,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? orange : Colors.white,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    color: isSelected ? Colors.white : muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildWorkoutCard(_WorkoutRecord workout) {
    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      decoration: BoxDecoration(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(19),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showWorkoutDetails(workout),
          borderRadius: BorderRadius.circular(19),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Image.network(
                    workout.imageUrl,
                    height: 77,
                    width: 77,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        height: 77,
                        width: 77,
                        color: AppColors.dynamicPeach(const Color(0xFFFFE9DD)),
                        child: Icon(
                          workout.icon,
                          color: orange,
                          size: 31,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        workout.title,
                        style: TextStyle(
                          color: dark,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        workout.date,
                        style: TextStyle(
                          color: muted,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            color: orange,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${workout.duration} min',
                            style: TextStyle(
                              color: muted,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(width: 13),
                          const Icon(
                            Icons.local_fire_department_outlined,
                            color: orange,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${workout.calories} kcal',
                            style: TextStyle(
                              color: muted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showWorkoutDetails(_WorkoutRecord workout) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
          decoration: BoxDecoration(
            color: AppColors.dynamicCard,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(28),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE1E4E8),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 22),
                CircleAvatar(
                  radius: 32,
                  backgroundColor: const Color(0xFFFFEEE7),
                  child: Icon(
                    workout.icon,
                    color: orange,
                    size: 29,
                  ),
                ),
                const SizedBox(height: 15),
                Text(
                  workout.title,
                  style: TextStyle(
                    color: dark,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  workout.date,
                  style: TextStyle(
                    color: muted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 23),
                Row(
                  children: [
                    Expanded(
                      child: _detailStat(
                        Icons.timer_outlined,
                        '${workout.duration} min',
                        'Duration',
                      ),
                    ),
                    Expanded(
                      child: _detailStat(
                        Icons.local_fire_department_outlined,
                        '${workout.calories} kcal',
                        'Calories',
                      ),
                    ),
                    Expanded(
                      child: _detailStat(
                        Icons.check_circle_outline,
                        'Completed',
                        'Status',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 23),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: orange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () async {
                    Navigator.pop(context);
                    try {
                      await HealthRepository.instance.deleteWorkout(workout.id);
                    } catch (_) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(
                          content: Text('Could not delete workout record.'),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Delete workout'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailStat(
      IconData icon,
      String value,
      String label,
      ) {
    return Column(
      children: [
        Icon(
          icon,
          color: orange,
          size: 22,
        ),
        const SizedBox(height: 9),
        Text(
          value,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: dark,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: TextStyle(
            color: muted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _WorkoutRecord {
  final String id;
  final String title;
  final String date;
  final int duration;
  final int calories;
  final String category;
  final String imageUrl;
  final IconData icon;

  const _WorkoutRecord({
    required this.id,
    required this.title,
    required this.date,
    required this.duration,
    required this.calories,
    required this.category,
    required this.imageUrl,
    required this.icon,
  });
}
