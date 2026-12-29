
import 'package:flutter/material.dart';
import '../repositories/app_preferences_controller.dart';
import '../repositories/health_repository.dart';
import '../utils/unit_converter.dart';
import '../utils/date_utils.dart';
import '../utils/app_themes.dart';

class HealthCalendarScreen extends StatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onOpenSteps;
  final VoidCallback onOpenWater;
  final VoidCallback onOpenSleep;
  final VoidCallback onOpenWorkouts;
  final VoidCallback onOpenNutrition;

  const HealthCalendarScreen({
    super.key,
    required this.onBack,
    required this.onOpenSteps,
    required this.onOpenWater,
    required this.onOpenSleep,
    required this.onOpenWorkouts,
    required this.onOpenNutrition,
  });

  @override
  State<HealthCalendarScreen> createState() =>
      _HealthCalendarScreenState();
}

class _HealthCalendarScreenState extends State<HealthCalendarScreen> {
  static const Color orange = Color(0xFFFF663B);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get grey => AppColors.dynamicMuted(const Color(0xFF84909D));
  static Color get background => AppColors.dynamicBackground(const Color(0xFFF7F8FA));
  static Color get peach => AppColors.dynamicPeach(const Color(0xFFFFF1EB));

  late DateTime selectedDate;
  late DateTime displayedMonth;

  final List<String> monthNames = const [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  final List<String> weekDays = const [
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
    'S',
  ];

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    selectedDate = DateTime(today.year, today.month, today.day);
    displayedMonth = DateTime(today.year, today.month);
  }

  DateTime normalize(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year &&
        a.month == b.month &&
        a.day == b.day;
  }

  bool isFuture(DateTime date) {
    return normalize(date).isAfter(normalize(DateTime.now()));
  }

  bool hasRealActivity(DateTime date) {
    if (isFuture(date)) return false;
    final key = HealthDateUtils.dateKey(date);
    return HealthRepository.instance.activeDateKeys.contains(key);
  }

  void changeMonth(int amount) {
    setState(() {
      displayedMonth = DateTime(
        displayedMonth.year,
        displayedMonth.month + amount,
      );
      selectedDate = DateTime(
        displayedMonth.year,
        displayedMonth.month,
        1,
      );
    });
  }

  void selectDate(DateTime date) {
    setState(() {
      selectedDate = date;
    });
  }

  String formattedDate(DateTime date) {
    return '${date.day} ${monthNames[date.month - 1]} ${date.year}';
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: orange,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget header() {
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
                'YOUR HEALTH JOURNEY',
                style: TextStyle(
                  color: grey,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Health calendar',
                style: TextStyle(
                  color: dark,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 39,
          height: 39,
          decoration: BoxDecoration(
            color: AppColors.dynamicCard,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.calendar_month_outlined,
            color: orange,
            size: 21,
          ),
        ),
      ],
    );
  }

  Widget calendarCard() {
    final firstDay = DateTime(
      displayedMonth.year,
      displayedMonth.month,
      1,
    );

    final daysInMonth = DateTime(
      displayedMonth.year,
      displayedMonth.month + 1,
      0,
    ).day;

    final leadingDays = firstDay.weekday - 1;
    final totalCells = ((leadingDays + daysInMonth + 6) ~/ 7) * 7;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 17, 14, 18),
      decoration: BoxDecoration(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: AppColors.dynamicDivider(const Color(0xFFEEF0F2)),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => changeMonth(-1),
                icon: Icon(
                  Icons.chevron_left_rounded,
                  color: dark,
                ),
              ),
              Expanded(
                child: Text(
                  '${monthNames[displayedMonth.month - 1]} ${displayedMonth.year}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: dark,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => changeMonth(1),
                icon: Icon(
                  Icons.chevron_right_rounded,
                  color: dark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: weekDays.map((day) {
              return Expanded(
                child: Center(
                  child: Text(
                    day,
                    style: TextStyle(
                      color: grey,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            itemCount: totalCells,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 5,
              crossAxisSpacing: 3,
              childAspectRatio: 0.88,
            ),
            itemBuilder: (context, index) {
              final day = index - leadingDays + 1;

              if (day < 1 || day > daysInMonth) {
                return const SizedBox.shrink();
              }

              final date = DateTime(
                displayedMonth.year,
                displayedMonth.month,
                day,
              );

              final selected = isSameDay(date, selectedDate);
              final today = isSameDay(date, DateTime.now());
              final activity = hasRealActivity(date);

              return InkWell(
                onTap: () => selectDate(date),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected
                        ? orange
                        : today
                        ? peach
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$day',
                        style: TextStyle(
                          color: selected
                              ? Colors.white
                              : isFuture(date)
                              ? grey.withValues(alpha: 0.5)
                              : dark,
                          fontSize: 12,
                          fontWeight: selected || today
                              ? FontWeight.w800
                              : FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          color: activity
                              ? selected
                              ? Colors.white
                              : orange
                              : Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: orange,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                'Activity recorded',
                style: TextStyle(
                  color: grey,
                  fontSize: 10,
                ),
              ),
              const SizedBox(width: 17),
              Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  color: peach,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 7),
              Text(
                'Today',
                style: TextStyle(
                  color: grey,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget summaryCard() {
    final isSelectedToday = isSameDay(
      selectedDate,
      DateTime.now(),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: peach,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: AppColors.dynamicCard,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.favorite_outline_rounded,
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
                  isSelectedToday
                      ? "Today's health summary"
                      : 'Daily health summary',
                  style: TextStyle(
                    color: dark,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  formattedDate(selectedDate),
                  style: TextStyle(
                    color: grey,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget activityTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
    required double progress,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: AppColors.dynamicDivider(const Color(0xFFEEF0F2)),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: peach,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: orange,
                    size: 21,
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
                        subtitle,
                        style: TextStyle(
                          color: grey,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 9),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 4,
                          backgroundColor:
                          const Color(0xFFF0F1F3),
                          color: orange,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  color: grey,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget dailyActivities() {
    if (isFuture(selectedDate)) {
      return emptyState(
        'No activities yet',
        'This date is in the future.',
      );
    }

    if (!hasRealActivity(selectedDate)) {
      return emptyState(
        'No activities recorded',
        'No health records were saved for this date.',
      );
    }

    final repo = HealthRepository.instance;
    final key = HealthDateUtils.dateKey(selectedDate);
    final steps = repo.stepsForDate(key);
    final stepGoal = repo.goals.dailySteps > 0 ? repo.goals.dailySteps : 10000;
    final waterMl = repo.waterMlForDate(key);
    final waterGoalMl =
        repo.goals.dailyWaterMl > 0 ? repo.goals.dailyWaterMl : 2500;
    final sleep = repo.sleepForDate(key);
    final sleepHours = sleep?.durationHours ?? 0.0;
    final sleepGoal =
        repo.goals.dailySleepHours > 0 ? repo.goals.dailySleepHours : 8.0;
    final workouts = repo.workouts.where((w) => w.dateKey == key).toList();
    final calories = repo.caloriesConsumedForDate(key);
    final calorieGoal =
        repo.goals.dailyCalories > 0 ? repo.goals.dailyCalories : 2000;

    return Column(
      children: [
        activityTile(
          title: 'Steps',
          subtitle:
              '${HealthDateUtils.formatCommaNumber(steps)} / ${HealthDateUtils.formatCommaNumber(stepGoal)} steps',
          icon: Icons.directions_walk_rounded,
          progress: (steps / stepGoal).clamp(0.0, 1.0),
          onTap: widget.onOpenSteps,
        ),
        activityTile(
          title: 'Water intake',
          subtitle:
              '${UnitConverter.formatWater(waterMl, imperial: AppPreferencesController.instance.isImperial)} / ${UnitConverter.formatWater(waterGoalMl, imperial: AppPreferencesController.instance.isImperial)}',
          icon: Icons.water_drop_outlined,
          progress: (waterMl / waterGoalMl).clamp(0.0, 1.0),
          onTap: widget.onOpenWater,
        ),
        activityTile(
          title: 'Sleep',
          subtitle:
              '${sleepHours > 0 ? HealthDateUtils.formatDurationHours(sleepHours) : '0h 00m'} / ${sleepGoal.toStringAsFixed(0)}h',
          icon: Icons.nightlight_round,
          progress: (sleepHours / sleepGoal).clamp(0.0, 1.0),
          onTap: widget.onOpenSleep,
        ),
        activityTile(
          title: 'Workout',
          subtitle: workouts.isEmpty
              ? 'No workout logged'
              : workouts.first.title,
          icon: Icons.fitness_center_rounded,
          progress: workouts.isEmpty ? 0.0 : 1.0,
          onTap: widget.onOpenWorkouts,
        ),
        activityTile(
          title: 'Nutrition',
          subtitle:
              '${HealthDateUtils.formatCommaNumber(calories)} / ${HealthDateUtils.formatCommaNumber(calorieGoal)} kcal',
          icon: Icons.restaurant_outlined,
          progress: (calories / calorieGoal).clamp(0.0, 1.0),
          onTap: widget.onOpenNutrition,
        ),
      ],
    );
  }

  Widget emptyState(String title, String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 35,
        horizontal: 20,
      ),
      decoration: BoxDecoration(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.event_note_outlined,
            size: 38,
            color: orange,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              color: dark,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: grey,
              fontSize: 11,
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
                      header(),
                      const SizedBox(height: 20),
                      calendarCard(),
                      const SizedBox(height: 18),
                      summaryCard(),
                      const SizedBox(height: 20),
                      Text(
                        'Daily activities',
                        style: TextStyle(
                          color: dark,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      dailyActivities(),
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
