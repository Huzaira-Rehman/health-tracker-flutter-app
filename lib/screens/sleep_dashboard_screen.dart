
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../utils/app_actions.dart';
import '../repositories/health_repository.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import 'record_sleep_sheet.dart';
import '../utils/app_themes.dart';

class SleepDashboardScreen extends StatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onOpenAnalytics;
  final VoidCallback? onRecordSleep;

  const SleepDashboardScreen({
    super.key,
    required this.onBack,
    required this.onOpenAnalytics,
    this.onRecordSleep,
  });

  @override
  State<SleepDashboardScreen> createState() =>
      _SleepDashboardScreenState();
}

class _SleepDashboardScreenState
    extends State<SleepDashboardScreen> {
  static const Color orange = Color(0xFFFF6538);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get muted => AppColors.dynamicMuted(const Color(0xFF7B8798));
  static Color get background => AppColors.dynamicBackground(const Color(0xFFF5F6F8));
  static Color get peach => AppColors.dynamicPeach(const Color(0xFFFFF5EF));

  String _formatTime(TimeOfDay time) {
    final hours = time.hour.toString().padLeft(2, '0');
    final minutes = time.minute.toString().padLeft(2, '0');
    return '$hours:$minutes';
  }

  String _formatDuration(double hours) {
    final totalMinutes = (hours * 60).round();
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    return '${h}h ${m}m';
  }

  void _openRecordSleep() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return RecordSleepSheet(
          onSave: (bedtime, wakeUpTime, duration) async {
            try {
              await HealthRepository.instance.saveSleep(
                bedtimeHour: bedtime.hour,
                bedtimeMinute: bedtime.minute,
                wakeHour: wakeUpTime.hour,
                wakeMinute: wakeUpTime.minute,
              );
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Sleep recorded successfully'),
                  backgroundColor: orange,
                ),
              );
            } catch (error) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(ErrorMessages.fromFirestore(error)),
                  backgroundColor: Colors.red.shade700,
                ),
              );
            }
          },
        );
      },
    );
  }

  Widget _header() {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.dynamicCard,
            borderRadius: BorderRadius.circular(12),
          ),
          child: IconButton(
            onPressed: widget.onBack,
            icon: Icon(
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
                'LAST NIGHT',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.6,
                  color: muted,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Sleep',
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
    final latest = HealthRepository.instance.latestSleep;
    final goal = HealthRepository.instance.goals.dailySleepHours;
    final duration = latest?.durationHours ?? 0.0;
    final goalLabel = goal == goal.roundToDouble()
        ? '${goal.toInt()} hour goal'
        : '${goal.toStringAsFixed(1)} hour goal';

    return Container(
      height: 215,
      width: double.infinity,
      decoration: BoxDecoration(
        color: peach,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFFFEAE1),
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            top: 19,
            left: 20,
            child: Icon(
              Icons.nightlight_outlined,
              color: orange,
              size: 22,
            ),
          ),
          Center(
            child: SizedBox(
              height: 174,
              width: 174,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    height: 174,
                    width: 174,
                    child: CircularProgressIndicator(
                      value: goal > 0 ? (duration / goal).clamp(0.0, 1.0) : 0.0,
                      strokeWidth: 10,
                      strokeCap: StrokeCap.butt,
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
                        latest == null ? '0h 0m' : _formatDuration(duration),
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          color: dark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'of $goalLabel',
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
              fontSize: 14,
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
        ? ((latest.durationHours / goal) * 100).round().clamp(0, 100).toString()
        : '--';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        children: [
          _stat(
            latest == null
                ? '--:--'
                : _formatTime(
                    TimeOfDay(
                      hour: latest.bedtimeHour,
                      minute: latest.bedtimeMinute,
                    ),
                  ),
            'Bedtime',
          ),
          Container(
            height: 34,
            width: 1,
            color: AppColors.dynamicDivider(const Color(0xFFE5E7EB)),
          ),
          _stat(
            latest == null
                ? '--:--'
                : _formatTime(
                    TimeOfDay(
                      hour: latest.wakeHour,
                      minute: latest.wakeMinute,
                    ),
                  ),
            'Wake-up',
          ),
          Container(
            height: 34,
            width: 1,
            color: AppColors.dynamicDivider(const Color(0xFFE5E7EB)),
          ),
          _stat(pct == '--' ? '--' : '$pct%', 'Goal met'),
        ],
      ),
    );
  }

  Widget _trend() {
    final weeklySleep = HealthRepository.instance.dailySleepTotals(7);
    final hasData = weeklySleep.any((h) => h > 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Your trend',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: dark,
              ),
            ),
            InkWell(
              onTap: widget.onOpenAnalytics,
              child: const Text(
                '7 days',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: orange,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        Container(
          width: double.infinity,
          height: 146,
          padding: const EdgeInsets.fromLTRB(
            12,
            16,
            12,
            10,
          ),
          decoration: BoxDecoration(
            color: AppColors.dynamicCard,
            borderRadius: BorderRadius.circular(19),
          ),
          child: Column(
            children: [
              Expanded(
                child: hasData
                    ? CustomPaint(
                        painter: _SleepTrendPainter(weeklySleep),
                        child: const SizedBox(
                          width: double.infinity,
                        ),
                      )
                    : Center(
                        child: Text(
                          'Record sleep to view your 7-day trend',
                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                      ),
              ),
              const SizedBox(height: 7),
              Row(
                mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
                children: () {
                  final recentDates = HealthDateUtils.recentDays(7);
                  const shortDays = [
                    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
                  ];
                  return [0, 2, 4, 6].map((idx) {
                    return Text(
                      shortDays[recentDates[idx].weekday - 1],
                      style: TextStyle(
                        fontSize: 9,
                        color: muted,
                      ),
                    );
                  }).toList();
                }(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _detailRow({
    required String title,
    required String subtitle,
    required String value,
  }) {
    return Container(
      height: 65,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      color: Colors.white,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.dynamicPeach(const Color(0xFFFFF3ED)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.nightlight_outlined,
              size: 18,
              color: orange,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: dark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 10,
                    color: muted,
                  ),
                ),
              ],
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 10,
              color: muted,
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.chevron_right_rounded,
            size: 19,
            color: muted,
          ),
        ],
      ),
    );
  }

  Widget _details() {
    final latest = HealthRepository.instance.latestSleep;
    final count = HealthRepository.instance.sleepRecords.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Details',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: dark,
          ),
        ),
        const SizedBox(height: 13),
        ClipRRect(
          borderRadius: BorderRadius.circular(17),
          child: Column(
            children: [
              _detailRow(
                title: 'Last recorded',
                subtitle: latest == null
                    ? 'No sleep entries yet'
                    : HealthDateUtils.formatShortDate(latest.recordedAt),
                value: latest == null
                    ? '--'
                    : _formatDuration(latest.durationHours),
              ),
              const Divider(
                height: 1,
                color: Color(0xFFF0F1F3),
              ),
              _detailRow(
                title: 'Logged nights',
                subtitle: '$count total records',
                value: 'Saved',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _recordSleepButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton.icon(
        onPressed: _openRecordSleep,
        style: ElevatedButton.styleFrom(
          backgroundColor: orange,
          foregroundColor: Colors.white,
          elevation: 2,
          shadowColor: orange.withValues(alpha: 0.20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        icon: const Icon(
          Icons.add_rounded,
          size: 21,
        ),
        label: const Text(
          'Record sleep',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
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
            padding: const EdgeInsets.fromLTRB(
              13,
              16,
              13,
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
                _trend(),
                const SizedBox(height: 22),
                _details(),
                const SizedBox(height: 17),
                _recordSleepButton(),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SleepTrendPainter extends CustomPainter {
  final List<double> values;

  const _SleepTrendPainter(this.values);

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final maxVal = values.reduce((a, b) => a > b ? a : b);
    if (maxVal <= 0) return;

    final points = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? size.width / 2
          : size.width * i / (values.length - 1);
      final normalized = (values[i] / maxVal).clamp(0.0, 1.0);
      final y = size.height * (0.88 - normalized * 0.72);
      points.add(Offset(x, y));
    }

    final path = Path()..moveTo(points[0].dx, points[0].dy);
    for (int i = 0; i < points.length - 1; i++) {
      final current = points[i];
      final next = points[i + 1];
      final midX = (current.dx + next.dx) / 2;
      path.cubicTo(midX, current.dy, midX, next.dy, next.dx, next.dy);
    }

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFB98391).withValues(alpha: 0.20),
          const Color(0xFFB98391).withValues(alpha: 0.01),
        ],
      ).createShader(
        Rect.fromLTWH(
          0,
          0,
          size.width,
          size.height,
        ),
      );

    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = const Color(0xFFB98391)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, linePaint);

    final marker = points.last;

    canvas.drawCircle(
      marker,
      5,
      Paint()..color = Colors.white,
    );

    canvas.drawCircle(
      marker,
      3.4,
      Paint()
        ..color = const Color(0xFFB98391)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _SleepTrendPainter oldDelegate) {
    return !listEquals(oldDelegate.values, values);
  }
}
