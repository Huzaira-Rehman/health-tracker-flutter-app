
import 'package:flutter/material.dart';
import '../repositories/health_repository.dart';
import '../utils/error_messages.dart';
import '../utils/app_themes.dart';

class BloodOxygenScreen extends StatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onOpenAnalytics;

  const BloodOxygenScreen({
    super.key,
    required this.onBack,
    required this.onOpenAnalytics,
  });

  @override
  State<BloodOxygenScreen> createState() => _BloodOxygenScreenState();
}

class _BloodOxygenScreenState extends State<BloodOxygenScreen> {
  static const orange = Color(0xFFFF663B);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get muted => AppColors.dynamicMuted(const Color(0xFF7B8798));
  static Color get background => AppColors.dynamicBackground(const Color(0xFFF6F7F9));
  static Color get peach => AppColors.dynamicPeach(const Color(0xFFFFF2EC));

  final controller = TextEditingController(text: '98');

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> saveReading() async {
    final value = int.tryParse(controller.text.trim());

    if (value == null || value < 1 || value > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid SpO₂ value from 1 to 100.'),
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();

    try {
      await HealthRepository.instance.addOxygen(value);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Oxygen reading saved successfully!'),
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
  }

  String getStatus(int value) {
    if (value >= 95) return 'Typical range';
    if (value >= 90) return 'Below typical range';
    return 'Low reading';
  }

  Widget panel(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(18),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: HealthRepository.instance,
      builder: (context, _) {
        final saved = HealthRepository.instance.oxygenReadings;
        final latest = saved.isEmpty ? null : saved.first.value.round();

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
                        'Blood Oxygen',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: dark,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: widget.onOpenAnalytics,
                      icon: const Icon(Icons.insights_rounded, color: orange),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: peach,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.air_rounded,
                        color: orange,
                        size: 40,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'LATEST OXYGEN READING',
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1,
                          fontWeight: FontWeight.w700,
                          color: orange,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        latest == null ? '--%' : '$latest%',
                        style: TextStyle(
                          fontSize: 52,
                          fontWeight: FontWeight.w900,
                          color: dark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        latest == null
                            ? 'No reading recorded'
                            : getStatus(latest),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Log your oxygen level',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: dark,
                  ),
                ),
                const SizedBox(height: 12),
                panel(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SpO₂ Percentage (%)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: dark,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: controller,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          hintText: 'Enter oxygen percentage',
                          prefixIcon: const Icon(
                            Icons.monitor_heart_outlined,
                            color: orange,
                          ),
                          filled: true,
                          fillColor: background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: saveReading,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: orange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.all(16),
                          ),
                          child: const Text('Save Oxygen Reading'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Recent readings',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: dark,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: widget.onOpenAnalytics,
                      child: const Text(
                        'View Analytics',
                        style: TextStyle(color: orange),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                panel(
                  saved.isEmpty
                      ? Text(
                    'No readings yet. Save your first reading above.',
                    style: TextStyle(color: muted),
                  )
                      : Column(
                    children: saved.map((item) {
                      final date = item.recordedAt;
                      final value = item.value.round();

                      return Dismissible(
                        key: ValueKey(item.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 16),
                          color: Colors.red.shade50,
                          child: Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.red.shade700,
                          ),
                        ),
                        onDismissed: (_) {
                          HealthRepository.instance.deleteVital(item.id);
                        },
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.air_rounded,
                            color: orange,
                          ),
                          title: Text(
                            '$value% SpO₂',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            '${date.day}/${date.month}/${date.year}  '
                                '${date.hour.toString().padLeft(2, '0')}:'
                                '${date.minute.toString().padLeft(2, '0')}',
                          ),
                          trailing: Text(
                            getStatus(value),
                            style: TextStyle(
                              fontSize: 11,
                              color: muted,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'SpO₂ values are manually entered. A low reading, especially with symptoms, needs medical assessment. This app does not diagnose conditions.',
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
