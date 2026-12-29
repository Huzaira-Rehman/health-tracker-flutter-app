
import 'package:flutter/material.dart';
import '../utils/app_actions.dart';
import '../repositories/health_repository.dart';
import '../utils/date_utils.dart';
import '../utils/health_calculations.dart';
import '../utils/app_themes.dart';

class SleepAnalyticsScreen extends StatelessWidget {
  final VoidCallback onBack;

  const SleepAnalyticsScreen({
    super.key,
    required this.onBack,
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
                'LAST 7 NIGHTS',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 1.5,
                  color: muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Sleep analytics',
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

  Widget _summaryCard() {
    final avg = HealthCalculations.average(
      HealthRepository.instance.dailySleepTotals(7),
    );
    return Container(
      width: double.infinity,
      height: 215,
      decoration: BoxDecoration(
        color: AppColors.dynamicPeach(const Color(0xFFFFF4EE)),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.dynamicPeach(const Color(0xFFFFE9DD)),
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            left: 20,
            top: 20,
            child: Icon(
              Icons.nightlight_round,
              color: orange,
              size: 22,
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  avg > 0 ? HealthDateUtils.formatDurationHours(avg) : '0h 00m',
                  style: TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w800,
                    color: dark,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'average sleep',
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
    );
  }

  Widget _stat(String value, String label) {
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
          const SizedBox(height: 4),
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
    final latest = HealthRepository.instance.latestSleep;
    final goal = HealthRepository.instance.goals.dailySleepHours;
    final pct = (latest != null && goal > 0)
        ? '${((latest.durationHours / goal) * 100).round().clamp(0, 100)}%'
        : '--';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Row(
        children: [
          _stat(
            latest == null
                ? '--:--'
                : HealthDateUtils.format24Hour(
                    latest.bedtimeHour,
                    latest.bedtimeMinute,
                  ),
            'Bedtime',
          ),
          Container(
            height: 42,
            width: 1,
            color: AppColors.dynamicDivider(const Color(0xFFE7E9ED)),
          ),
          _stat(
            latest == null
                ? '--:--'
                : HealthDateUtils.format24Hour(
                    latest.wakeHour,
                    latest.wakeMinute,
                  ),
            'Wake up',
          ),
          Container(
            height: 42,
            width: 1,
            color: AppColors.dynamicDivider(const Color(0xFFE7E9ED)),
          ),
          _stat(pct, 'Goal met'),
        ],
      ),
    );
  }

  Widget _trendChart() {
    final raw = HealthRepository.instance.dailySleepTotals(7);
    final goal = HealthRepository.instance.goals.dailySleepHours > 0
        ? HealthRepository.instance.goals.dailySleepHours
        : 8.0;
    final values = raw.map((h) => h <= 0 ? 0.0 : (h / goal).clamp(0.05, 1.0)).toList();
    const dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final recentDates = HealthDateUtils.recentDays(7);

    return Container(
      width: double.infinity,
      height: 180,
      padding: const EdgeInsets.fromLTRB(
        17,
        22,
        17,
        16,
      ),
      decoration: BoxDecoration(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.dynamicDivider(const Color(0xFFF0F1F3)),
        ),
      ),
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
                      heightFactor: values[index],
                      child: Container(
                        width: 23,
                        decoration: BoxDecoration(
                          color: index == 6
                              ? orange
                              : const Color(0xFFF0F1F3),
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 11),
                Text(
                  dayLetters[recentDates[index].weekday - 1],
                  style: TextStyle(
                    fontSize: 10,
                    color: muted,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _detailTile({
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 15,
      ),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Color(0xFFF0F1F3),
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 37,
            height: 37,
            decoration: BoxDecoration(
              color: AppColors.dynamicPeach(const Color(0xFFFFF1EA)),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.nightlight_round,
              size: 19,
              color: orange,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: dark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: muted,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: dark,
            size: 20,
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
        final records = HealthRepository.instance.sleepRecords;
        final avgBedtime = records.isEmpty
            ? 'No records yet'
            : HealthDateUtils.format12Hour(
                records.first.bedtimeHour,
                records.first.bedtimeMinute,
              );
        final avgWake = records.isEmpty
            ? 'No records yet'
            : HealthDateUtils.format12Hour(
                records.first.wakeHour,
                records.first.wakeMinute,
              );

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
                const SizedBox(height: 24),
                _summaryCard(),
                _statistics(),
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
                    Text(
                      '7 days',
                      style: TextStyle(
                        fontSize: 12,
                        color: orange,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _trendChart(),
                const SizedBox(height: 25),
                Text(
                  'Details',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: dark,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.dynamicCard,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      _detailTile(
                        title: 'Latest bedtime',
                        subtitle: avgBedtime,
                      ),
                      _detailTile(
                        title: 'Latest wake time',
                        subtitle: avgWake,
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
