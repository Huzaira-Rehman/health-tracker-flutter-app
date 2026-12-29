
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/health_records.dart';
import '../repositories/health_repository.dart';
import '../utils/date_utils.dart';
import '../utils/app_themes.dart';

class OxygenAnalyticsScreen extends StatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onOpenTracker;

  const OxygenAnalyticsScreen({
    super.key,
    required this.onBack,
    required this.onOpenTracker,
  });

  @override
  State<OxygenAnalyticsScreen> createState() =>
      _OxygenAnalyticsScreenState();
}

class _OxygenAnalyticsScreenState extends State<OxygenAnalyticsScreen> {
  static const orange = Color(0xFFFF663B);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get muted => AppColors.dynamicMuted(const Color(0xFF7B8798));
  static Color get background => AppColors.dynamicBackground(const Color(0xFFF6F7F9));
  static Color get peach => AppColors.dynamicPeach(const Color(0xFFFFF2EC));

  String period = '7 days';

  List<VitalRecord> _filteredReadings(List<VitalRecord> all) {
    final days = period == '7 days' ? 7 : 30;
    final cutoff = HealthDateUtils.startOfLocalDay(DateTime.now())
        .subtract(Duration(days: days - 1));
    final list = all
        .where((r) => !r.recordedAt.toLocal().isBefore(cutoff))
        .toList();
    list.sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    return list;
  }

  Widget statistic(String title, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 16,
          horizontal: 8,
        ),
        decoration: BoxDecoration(
          color: AppColors.dynamicCard,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            Icon(icon, color: orange, size: 21),
            const SizedBox(height: 9),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: dark,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                color: muted,
              ),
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
        final filtered =
            _filteredReadings(HealthRepository.instance.oxygenReadings);
        final values = filtered.map((r) => r.value).toList();
        final hasData = values.isNotEmpty;
        final average =
            hasData ? values.reduce((a, b) => a + b) / values.length : 0.0;
        final minimum =
            hasData ? values.reduce((a, b) => a < b ? a : b) : 0.0;
        final maximum =
            hasData ? values.reduce((a, b) => a > b ? a : b) : 0.0;

        return ColoredBox(
          color: background,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: widget.onBack,
                      icon: const Icon(Icons.arrow_back_ios_new_rounded),
                    ),
                    Expanded(
                      child: Text(
                        'Oxygen Analytics',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: dark,
                        ),
                      ),
                    ),
                    const Icon(Icons.insights_rounded, color: orange),
                  ],
                ),
                const SizedBox(height: 22),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: peach,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.air_rounded,
                        color: orange,
                        size: 35,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'AVERAGE BLOOD OXYGEN',
                        style: TextStyle(
                          fontSize: 11,
                          color: orange,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        hasData ? '${average.toStringAsFixed(1)}%' : '--',
                        style: TextStyle(
                          fontSize: 43,
                          fontWeight: FontWeight.w900,
                          color: dark,
                        ),
                      ),
                      Text(
                        hasData
                            ? 'From ${values.length} saved reading${values.length == 1 ? '' : 's'}'
                            : 'No SpO₂ readings logged in this period',
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 19),
                Row(
                  children: [
                    statistic(
                      'Average',
                      hasData ? '${average.toStringAsFixed(1)}%' : '--',
                      Icons.favorite_outline,
                    ),
                    const SizedBox(width: 10),
                    statistic(
                      'Minimum',
                      hasData ? '${minimum.toStringAsFixed(0)}%' : '--',
                      Icons.south_rounded,
                    ),
                    const SizedBox(width: 10),
                    statistic(
                      'Maximum',
                      hasData ? '${maximum.toStringAsFixed(0)}%' : '--',
                      Icons.north_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 27),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Oxygen trend',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: dark,
                        ),
                      ),
                    ),
                    DropdownButton<String>(
                      value: period,
                      underline: const SizedBox(),
                      dropdownColor: AppColors.dynamicCard,
                      items: ['7 days', '30 days'].map((item) {
                        return DropdownMenuItem(
                          value: item,
                          child: Text(
                            item,
                            style: const TextStyle(
                              color: orange,
                              fontSize: 12,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => period = value);
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.dynamicCard,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 180,
                        child: hasData
                            ? CustomPaint(
                                size: const Size(double.infinity, 180),
                                painter: OxygenChartPainter(values),
                              )
                            : Center(
                                child: Text(
                                  'Log SpO₂ readings to see your trend',
                                  style: TextStyle(color: muted, fontSize: 12),
                                ),
                              ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: (period == '7 days'
                                ? ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                                : ['Week 1', 'Week 2', 'Week 3', 'Week 4'])
                            .map(
                              (day) => Text(
                                day,
                                style: TextStyle(
                                  color: muted,
                                  fontSize: 10,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 25),
                Text(
                  'Recent trend values',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: dark,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.dynamicCard,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: hasData
                      ? Column(
                          children: filtered.reversed.take(5).map((record) {
                            return ListTile(
                              leading: const Icon(
                                Icons.air_rounded,
                                color: orange,
                              ),
                              title: Text(
                                HealthDateUtils.formatShortDate(record.recordedAt),
                              ),
                              subtitle: Text(
                                HealthDateUtils.formatRelativeTime(record.recordedAt),
                                style: TextStyle(fontSize: 11, color: muted),
                              ),
                              trailing: Text(
                                '${record.value.toStringAsFixed(0)}%',
                                style: TextStyle(
                                  color: dark,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            );
                          }).toList(),
                        )
                      : Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(
                            child: Text(
                              'No saved blood oxygen readings yet.',
                              style: TextStyle(color: muted, fontSize: 12),
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: widget.onOpenTracker,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Open Oxygen Tracker'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Values shown are from your manually saved readings and are for personal recordkeeping only.',
                  style: TextStyle(fontSize: 11, color: muted),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class OxygenChartPainter extends CustomPainter {
  final List<double> values;

  OxygenChartPainter(this.values);

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = const Color(0xFFF0F1F3)
      ..strokeWidth = 1;

    for (int i = 1; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        grid,
      );
    }

    if (values.isEmpty) return;

    final rawMin = values.reduce((a, b) => a < b ? a : b);
    final rawMax = values.reduce((a, b) => a > b ? a : b);
    final minVal = (rawMin - 2).clamp(50.0, 98.0);
    final maxVal = (rawMax + 1).clamp(minVal + 2, 100.0);
    final range = (maxVal - minVal).clamp(1.0, 100.0);

    final path = Path();

    for (int i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? size.width / 2
          : size.width * i / (values.length - 1);

      final normalized =
      ((values[i] - minVal) / range).clamp(0.0, 1.0);

      final y = size.height -
          normalized * (size.height - 25) -
          12;

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }

      canvas.drawCircle(
        Offset(x, y),
        3,
        Paint()..color = const Color(0xFFFF663B),
      );
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFFF663B)
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant OxygenChartPainter oldDelegate) {
    return !listEquals(oldDelegate.values, values);
  }
}
