
import 'package:flutter/material.dart';
import '../utils/app_themes.dart';

class RecordSleepSheet extends StatefulWidget {
  final void Function(
      TimeOfDay bedtime,
      TimeOfDay wakeUpTime,
      double duration,
      ) onSave;

  const RecordSleepSheet({
    super.key,
    required this.onSave,
  });

  @override
  State<RecordSleepSheet> createState() =>
      _RecordSleepSheetState();
}

class _RecordSleepSheetState extends State<RecordSleepSheet> {
  static const Color orange = Color(0xFFFF6538);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get muted => AppColors.dynamicMuted(const Color(0xFF7B8798));
  static Color get background => AppColors.dynamicBackground(const Color(0xFFF7F8FA));

  TimeOfDay bedtime = const TimeOfDay(hour: 23, minute: 8);
  TimeOfDay wakeUpTime = const TimeOfDay(hour: 6, minute: 40);

  double get duration {
    final start = bedtime.hour * 60 + bedtime.minute;
    var end = wakeUpTime.hour * 60 + wakeUpTime.minute;

    if (end <= start) {
      end += 24 * 60;
    }

    return (end - start) / 60;
  }

  String formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0
        ? 12
        : time.hourOfPeriod;

    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'am' : 'pm';

    return '${hour.toString().padLeft(2, '0')}:$minute $period';
  }

  Future<void> selectTime(bool isBedtime) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: isBedtime ? bedtime : wakeUpTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: orange,
              onPrimary: Colors.white,
              onSurface: dark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (!mounted || selected == null) return;

    setState(() {
      if (isBedtime) {
        bedtime = selected;
      } else {
        wakeUpTime = selected;
      }
    });
  }

  Widget timeField({
    required String label,
    required TimeOfDay time,
    required bool isBedtime,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 3, bottom: 8),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                color: muted,
              ),
            ),
          ),
          InkWell(
            onTap: () => selectTime(isBedtime),
            borderRadius: BorderRadius.circular(15),
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
              ),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: AppColors.dynamicDivider(const Color(0xFFE8EAEE)),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      formatTime(time),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: dark,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.access_time_rounded,
                    size: 15,
                    color: dark,
                  ),
                  const SizedBox(width: 7),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: dark,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget durationField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 3, bottom: 8),
          child: Text(
            'DURATION (HOURS)',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
              color: muted,
            ),
          ),
        ),
        Container(
          width: double.infinity,
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: AppColors.dynamicDivider(const Color(0xFFE8EAEE)),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  duration.toStringAsFixed(2),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: dark,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 17,
                color: dark,
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        18,
        9,
        18,
        MediaQuery.of(context).viewPadding.bottom + 20,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE1E3E7),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HEALTH TRACKER',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.3,
                          color: muted,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Record sleep',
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
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 35,
                    height: 35,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0EA),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 19,
                      color: dark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 17),
            const Divider(
              height: 1,
              color: Color(0xFFE9EAED),
            ),
            const SizedBox(height: 19),
            Row(
              children: [
                timeField(
                  label: 'BEDTIME',
                  time: bedtime,
                  isBedtime: true,
                ),
                const SizedBox(width: 10),
                timeField(
                  label: 'WAKE-UP TIME',
                  time: wakeUpTime,
                  isBedtime: false,
                ),
              ],
            ),
            const SizedBox(height: 16),
            durationField(),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 47,
              child: ElevatedButton(
                onPressed: () {
                  widget.onSave(
                    bedtime,
                    wakeUpTime,
                    duration,
                  );
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: orange,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: const Text(
                  'Save',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
