
import 'package:flutter/material.dart';
import '../models/health_records.dart';
import '../repositories/app_preferences_controller.dart';
import '../repositories/health_repository.dart';
import '../utils/unit_converter.dart';
import '../utils/app_themes.dart';

class VitalsDashboardScreen extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onOpenHeartRate;
  final VoidCallback onOpenBloodPressure;
  final VoidCallback onOpenBloodGlucose;
  final VoidCallback onOpenBloodOxygen;
  final VoidCallback onOpenBodyTemperature;

  const VitalsDashboardScreen({
    super.key,
    required this.onBack,
    required this.onOpenHeartRate,
    required this.onOpenBloodPressure,
    required this.onOpenBloodGlucose,
    required this.onOpenBloodOxygen,
    required this.onOpenBodyTemperature,
  });

  static const Color orange = Color(0xFFFF663B);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get muted => AppColors.dynamicMuted(const Color(0xFF7B8798));
  static Color get background => AppColors.dynamicBackground(const Color(0xFFF6F7F9));
  static Color get peach => AppColors.dynamicPeach(const Color(0xFFFFF2EC));

  Widget vitalCard({
    required String title,
    required String value,
    required String unit,
    required String status,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: AppColors.dynamicCard,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: AppColors.dynamicDivider(const Color(0xFFF0F1F3)),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: peach,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: orange,
                    size: 22,
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.arrow_outward_rounded,
                  size: 18,
                  color: muted,
                ),
              ],
            ),
            const SizedBox(height: 17),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: muted,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      color: dark,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    unit,
                    style: TextStyle(
                      fontSize: 11,
                      color: muted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 9,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: peach,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                status,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: orange,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget quickAction({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),
        decoration: BoxDecoration(
          color: AppColors.dynamicCard,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          children: [
            Icon(icon, color: orange, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: dark,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: orange,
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
        final hr = repo.latestVital(VitalType.heartRate);
        final bp = repo.latestVital(VitalType.bloodPressure);
        final glucose = repo.latestVital(VitalType.bloodGlucose);
        final oxygen = repo.latestVital(VitalType.bloodOxygen);
        final temp = repo.latestVital(VitalType.bodyTemperature);

        return ColoredBox(
          color: background,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 15, 20, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    InkWell(
                      onTap: onBack,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 42,
                        height: 42,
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
                            'HEALTH MONITORING',
                            style: TextStyle(
                              fontSize: 10,
                              letterSpacing: 1.3,
                              fontWeight: FontWeight.w700,
                              color: muted,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Vitals Dashboard',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: dark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.monitor_heart_outlined,
                      color: orange,
                      size: 26,
                    ),
                  ],
                ),
                const SizedBox(height: 23),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: peach,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.favorite_rounded,
                        color: orange,
                        size: 37,
                      ),
                      SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your Health Vitals',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: dark,
                              ),
                            ),
                            SizedBox(height: 7),
                            Text(
                              'Monitor your important health measurements in one place.',
                              style: TextStyle(
                                fontSize: 11,
                                color: muted,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 25),
                Text(
                  'Vital Measurements',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: dark,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: vitalCard(
                        title: 'Heart Rate',
                        value: hr != null ? '${hr.value.round()}' : '--',
                        unit: 'bpm',
                        status: hr != null ? 'Recorded' : 'No data',
                        icon: Icons.favorite_border_rounded,
                        onTap: onOpenHeartRate,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: vitalCard(
                        title: 'Blood Pressure',
                        value: bp != null
                            ? '${bp.value.round()}/${(bp.secondaryValue ?? 0).round()}'
                            : '--/--',
                        unit: 'mmHg',
                        status: bp != null ? 'Recorded' : 'No data',
                        icon: Icons.monitor_heart_outlined,
                        onTap: onOpenBloodPressure,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: vitalCard(
                        title: 'Blood Glucose',
                        value: glucose != null
                            ? '${glucose.value.round()}'
                            : '--',
                        unit: 'mg/dL',
                        status: glucose != null
                            ? (glucose.context ?? 'Recorded')
                            : 'No data',
                        icon: Icons.bloodtype_outlined,
                        onTap: onOpenBloodGlucose,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: vitalCard(
                        title: 'Blood Oxygen',
                        value: oxygen != null
                            ? '${oxygen.value.round()}'
                            : '--',
                        unit: '%',
                        status: oxygen != null ? 'Recorded' : 'No data',
                        icon: Icons.air_rounded,
                        onTap: onOpenBloodOxygen,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: vitalCard(
                        title: 'Temperature',
                        value: temp != null
                            ? (AppPreferencesController.instance.isImperial
                                ? UnitConverter.celsiusToFahrenheit(temp.value)
                                    .toStringAsFixed(1)
                                : temp.value.toStringAsFixed(1))
                            : '--',
                        unit: AppPreferencesController.instance.isImperial
                            ? '°F'
                            : '°C',
                        status: temp != null ? 'Recorded' : 'No data',
                        icon: Icons.thermostat_rounded,
                        onTap: onOpenBodyTemperature,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(child: SizedBox()),
                  ],
                ),
                const SizedBox(height: 25),
                Text(
                  'Quick Access',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: dark,
                  ),
                ),
                const SizedBox(height: 13),
                quickAction(
                  title: 'Check Heart Rate',
                  icon: Icons.favorite_outline_rounded,
                  onTap: onOpenHeartRate,
                ),
                const SizedBox(height: 10),
                quickAction(
                  title: 'Record Blood Pressure',
                  icon: Icons.monitor_heart_outlined,
                  onTap: onOpenBloodPressure,
                ),
                const SizedBox(height: 10),
                quickAction(
                  title: 'Record Blood Glucose',
                  icon: Icons.bloodtype_outlined,
                  onTap: onOpenBloodGlucose,
                ),
                const SizedBox(height: 10),
                quickAction(
                  title: 'Record Blood Oxygen',
                  icon: Icons.air_rounded,
                  onTap: onOpenBloodOxygen,
                ),
                const SizedBox(height: 10),
                quickAction(
                  title: 'Record Temperature',
                  icon: Icons.thermostat_rounded,
                  onTap: onOpenBodyTemperature,
                ),
                const SizedBox(height: 20),
                Text(
                  'Displayed values are user-entered records, not medical diagnoses.',
                  style: TextStyle(
                    fontSize: 11,
                    color: muted,
                    height: 1.5,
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
