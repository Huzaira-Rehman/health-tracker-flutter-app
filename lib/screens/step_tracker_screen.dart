
import 'package:flutter/material.dart';
import '../utils/app_actions.dart';
import 'package:flutter/services.dart';
import '../models/step_data.dart';
import '../repositories/app_preferences_controller.dart';
import '../repositories/health_repository.dart';
import '../services/phone_step_sensor_service.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/health_calculations.dart';
import '../utils/unit_converter.dart';
import '../utils/app_themes.dart';

class StepTrackerScreen extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onOpenAnalytics;

  const StepTrackerScreen({
    super.key,
    required this.onBack,
    required this.onOpenAnalytics,
  });

  static const Color orange = Color(0xFFFF6538);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get secondaryText => AppColors.dynamicMuted(const Color(0xFF7B8798));

  Future<void> _showAddStepsDialog(BuildContext context) async {
    final amount = await showDialog<int>(
      context: context,
      builder: (context) => const _AddStepsDialog(),
    );

    if (!context.mounted || amount == null) return;

    try {
      await HealthRepository.instance.addSteps(amount);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${StepData.formatSteps(amount)} steps added successfully',
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorMessages.fromFirestore(error)),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Widget _trendBar(
      String day,
      double height, {
        bool selected = false,
      }) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            width: 22,
            height: height,
            decoration: BoxDecoration(
              color: selected
                  ? orange
                  : AppColors.dynamicDivider(const Color(0xFFF0F1F3)),
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            day,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statItem(String value, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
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
            color: secondaryText,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        HealthRepository.instance,
        AppPreferencesController.instance,
        PhoneStepSensorService.instance,
      ]),
      builder: (context, child) {
        final sensor = PhoneStepSensorService.instance;
        final isImperial = AppPreferencesController.instance.isImperial;
        final repo = HealthRepository.instance;
        final steps = repo.todaySteps;
        final goal = repo.goals.dailySteps > 0 ? repo.goals.dailySteps : 10000;
        final progress = (steps / goal).clamp(0.0, 1.0);
        final percentage = (steps / goal * 100).round();
        final distanceKm = HealthCalculations.stepsToKm(steps);
        final estCalories = HealthCalculations.stepsToEstimatedCalories(steps);
        final estMinutes = HealthCalculations.stepsToEstimatedMinutes(steps);
        final weeklyTotals = repo.dailyStepTotals(7);
        final maxWeekly = weeklyTotals.fold<int>(
          goal,
          (max, v) => v > max ? v : max,
        );
        const dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
        final recentDates = HealthDateUtils.recentDays(7);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  InkWell(
                    onTap: onBack,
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
                          HealthDateUtils.formatDateUpper(),
                          style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 2,
                            color: secondaryText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          "Today's steps",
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
                    child: Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(
                        Icons.notifications_none_rounded,
                        color: dark,
                        size: 24,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                height: 225,
                decoration: BoxDecoration(
                  color: AppColors.dynamicPeach(const Color(0xFFFFF4EF)),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Positioned(
                      top: 20,
                      left: 20,
                      child: Icon(
                        Icons.directions_walk_rounded,
                        color: orange,
                        size: 22,
                      ),
                    ),
                    SizedBox(
                      width: 175,
                      height: 175,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 11,
                        strokeCap: StrokeCap.round,
                        backgroundColor: AppColors.dynamicDivider(
                          const Color(0xFFECEEF0),
                        ),
                        valueColor:
                        const AlwaysStoppedAnimation<Color>(orange),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          StepData.formatSteps(steps),
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            color: dark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'of ${StepData.formatSteps(goal)} steps',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$percentage% completed',
                          style: const TextStyle(
                            fontSize: 11,
                            color: orange,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _statItem(
                    UnitConverter.formatDistance(distanceKm, imperial: isImperial),
                    'Distance',
                  ),
                  _statItem('$estCalories kcal', 'Est. burned'),
                  _statItem('$estMinutes min', 'Est. active'),
                ],
              ),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Your trend',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: dark,
                    ),
                  ),
                  InkWell(
                    onTap: onOpenAnalytics,
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 7,
                      ),
                      child: Text(
                        '7 days',
                        style: TextStyle(
                          fontSize: 12,
                          color: orange,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                height: 165,
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.dynamicCard,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(7, (i) {
                    final barHeight = maxWeekly > 0
                        ? (weeklyTotals[i] / maxWeekly * 100).clamp(6.0, 100.0)
                        : 6.0;
                    return _trendBar(
                      dayLetters[recentDates[i].weekday - 1],
                      barHeight,
                      selected: i == 6,
                    );
                  }),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.dynamicCard,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(
                      sensor.isListening
                          ? Icons.sensors_rounded
                          : Icons.sensors_off_rounded,
                      color: sensor.isListening ? orange : secondaryText,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sensor.isListening
                                ? 'Phone step sensor active'
                                : 'Phone step sensor off',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: dark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            sensor.statusMessage ??
                                'Uses your phone hardware sensor — no wearable needed.',
                            style: TextStyle(
                              fontSize: 11,
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (sensor.unsyncedSteps > 0)
                      TextButton(
                        onPressed: () async {
                          try {
                            final synced =
                                await sensor.syncUnsyncedToFirestore();
                            if (!context.mounted) return;
                            if (synced > 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '$synced sensor steps synced to your history.',
                                  ),
                                ),
                              );
                            }
                          } catch (error) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ErrorMessages.fromFirestore(error),
                                ),
                                backgroundColor: Colors.red.shade700,
                              ),
                            );
                          }
                        },
                        child: Text(
                          'Sync +${sensor.unsyncedSteps}',
                          style: const TextStyle(
                            color: orange,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    Switch(
                      value: sensor.isListening,
                      activeThumbColor: Colors.white,
                      activeTrackColor: orange,
                      onChanged: (enable) async {
                        if (enable) {
                          final ok = await sensor.start();
                          if (!context.mounted || ok) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                sensor.statusMessage ??
                                    'Could not enable phone step sensor.',
                              ),
                            ),
                          );
                        } else {
                          await sensor.stop();
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () => _showAddStepsDialog(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add steps'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AddStepsDialog extends StatefulWidget {
  const _AddStepsDialog();

  @override
  State<_AddStepsDialog> createState() => _AddStepsDialogState();
}

class _AddStepsDialogState extends State<_AddStepsDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  void _save() {
    final value = int.tryParse(_controller.text.trim());

    if (value == null || value <= 0 || value > 200000) {
      setState(() {
        _error = 'Enter a valid number of steps (1–200,000)';
      });
      return;
    }

    Navigator.pop(context, value);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add steps'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
        ],
        onChanged: (_) {
          if (_error != null) {
            setState(() {
              _error = null;
            });
          }
        },
        onSubmitted: (_) => _save(),
        decoration: InputDecoration(
          hintText: 'Enter number of steps',
          errorText: _error,
          border: const OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFF6538),
            foregroundColor: Colors.white,
          ),
          child: const Text('Add'),
        ),
      ],
    );
  }
}
