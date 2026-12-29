
import 'package:flutter/material.dart';
import '../utils/app_actions.dart';
import '../repositories/health_repository.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/app_themes.dart';

class MoodTrackerScreen extends StatefulWidget {
  final VoidCallback onBack;

  const MoodTrackerScreen({
    super.key,
    required this.onBack,
  });

  @override
  State<MoodTrackerScreen> createState() =>
      _MoodTrackerScreenState();
}

class _MoodTrackerScreenState extends State<MoodTrackerScreen> {
  static const Color orange = Color(0xFFFF663B);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get muted => AppColors.dynamicMuted(const Color(0xFF7C8796));
  static Color get background => AppColors.dynamicBackground(const Color(0xFFF6F7F9));

  int selectedMood = 3;

  final List<String> moods = [
    'Great',
    'Good',
    'Okay',
    'Low',
    'Bad',
  ];

  final List<String> emojis = [
    '😄',
    '🙂',
    '😐',
    '😔',
    '😣',
  ];

  final List<String> factors = [
    'Rested',
    'Productive',
    'Social',
    'Stressed',
    'Low energy',
    'Active',
  ];

  final Set<String> selectedFactors = {};

  final TextEditingController noteController =
  TextEditingController();

  final List<String> days = [
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
    'S',
  ];

  bool _isSaving = false;

  List<int> _weeklyMoodValues() {
    final records = HealthRepository.instance.moodRecords;
    final byDate = {for (final r in records) r.dateKey: r.moodValue};
    return HealthDateUtils.recentDays(7).map((d) {
      final key = HealthDateUtils.dateKey(d);
      return byDate[key] ?? 0;
    }).toList();
  }

  Future<void> saveMood() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await HealthRepository.instance.saveMood(
        moodValue: selectedMood,
        label: moods[selectedMood - 1],
        factors: selectedFactors.toList(),
        notes: noteController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mood check-in saved successfully!'),
          backgroundColor: orange,
          behavior: SnackBarBehavior.floating,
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
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    noteController.dispose();
    super.dispose();
  }

  Widget moodOption(int index) {
    bool isSelected = selectedMood == index + 1;

    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            selectedMood = index + 1;
          });
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(
            vertical: 11,
            horizontal: 2,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFFFFEEE7)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? orange
                  : Colors.transparent,
            ),
          ),
          child: Column(
            children: [
              Text(
                emojis[index],
                style: const TextStyle(fontSize: 27),
              ),
              const SizedBox(height: 7),
              Text(
                moods[index],
                style: TextStyle(
                  color: isSelected ? orange : muted,
                  fontSize: 10,
                  fontWeight: isSelected
                      ? FontWeight.w800
                      : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget factorChip(String factor) {
    bool isSelected = selectedFactors.contains(factor);

    return InkWell(
      onTap: () {
        setState(() {
          if (isSelected) {
            selectedFactors.remove(factor);
          } else {
            selectedFactors.add(factor);
          }
        });
      },
      borderRadius: BorderRadius.circular(25),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFFFEEE7)
              : Colors.white,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: isSelected
                ? orange
                : const Color(0xFFE9EBEF),
          ),
        ),
        child: Text(
          factor,
          style: TextStyle(
            color: isSelected ? orange : dark,
            fontSize: 11,
            fontWeight: isSelected
                ? FontWeight.w800
                : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget weeklyChart() {
    final weeklyMoods = _weeklyMoodValues();
    final recentDates = HealthDateUtils.recentDays(7);
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 20, 15, 13),
      decoration: BoxDecoration(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(18),
      ),
      child: SizedBox(
        height: 135,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(7, (index) {
            final mood = weeklyMoods[index];
            // Invert scale properly: 1 (Great) is tallest, 5 (Bad) is shortest.
            final double height = mood == 0 ? 8.0 : 20 + ((6 - mood) * 14.0);
            final isToday = index == 6;

            return Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    width: 24,
                    height: height,
                    decoration: BoxDecoration(
                      color: mood == 0
                          ? const Color(0xFFF0F1F3)
                          : (isToday ? orange : const Color(0xFFFF976F)),
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    days[recentDates[index].weekday - 1],
                    style: TextStyle(
                      color: isToday ? orange : muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: dark,
        fontSize: 14,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: HealthRepository.instance,
      builder: (context, _) {
        final latest = HealthRepository.instance.moodRecords.isNotEmpty
            ? HealthRepository.instance.moodRecords.first
            : null;
        final lastSavedMood = latest?.moodValue.clamp(1, 5);
        final lastSavedNote = latest?.notes;

        return ColoredBox(
          color: background,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    InkWell(
                      onTap: widget.onBack,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.dynamicCard,
                          borderRadius:
                          BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: dark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            'HOW ARE YOU FEELING?',
                            style: TextStyle(
                              color: muted,
                              fontSize: 10,
                              letterSpacing: 1.4,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Mood check-in',
                            style: TextStyle(
                              color: dark,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => AppActions.openNotifications?.call(),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.dynamicCard,
                          borderRadius:
                          BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.notifications_none_rounded,
                          color: dark,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 35),
                Center(
                  child: Text(
                    'Take a quiet moment.\nHow do you feel right now?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: dark,
                      fontSize: 21,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: List.generate(
                    5,
                        (index) => moodOption(index),
                  ),
                ),
                const SizedBox(height: 29),
                sectionTitle(
                  'Anything influencing your mood?',
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 9,
                  children: factors
                      .map((factor) => factorChip(factor))
                      .toList(),
                ),
                const SizedBox(height: 25),
                Text(
                  'A SHORT NOTE (OPTIONAL)',
                  style: TextStyle(
                    color: muted,
                    fontSize: 10,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'How was your day?',
                    hintStyle: TextStyle(
                      color: muted,
                      fontSize: 12,
                    ),
                    filled: true,
                    fillColor: AppColors.dynamicCard,
                    contentPadding:
                    const EdgeInsets.all(16),
                    enabledBorder: OutlineInputBorder(
                      borderRadius:
                      BorderRadius.circular(15),
                      borderSide: const BorderSide(
                        color: Color(0xFFE9EBEF),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius:
                      BorderRadius.circular(15),
                      borderSide: const BorderSide(
                        color: orange,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 17),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : saveMood,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: orange,
                      foregroundColor: Colors.white,
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(15),
                      ),
                    ),
                    child: const Text(
                      'Save check-in',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                if (lastSavedMood != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0E8),
                      borderRadius:
                      BorderRadius.circular(13),
                    ),
                    child: Row(
                      children: [
                        Text(
                          emojis[lastSavedMood - 1],
                          style: const TextStyle(fontSize: 23),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Latest check-in: ${moods[lastSavedMood - 1]}'
                                '${lastSavedNote != null && lastSavedNote.isNotEmpty ? '\n$lastSavedNote' : ''}',
                            style: TextStyle(
                              color: dark,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
                  children: [
                    sectionTitle('This week'),
                    const Text(
                      'Mood trend',
                      style: TextStyle(
                        color: orange,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                weeklyChart(),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: muted,
                      size: 17,
                    ),
                    SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'Your mood check-ins help you reflect '
                            'on how you feel over time.',
                        style: TextStyle(
                          color: muted,
                          fontSize: 11,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
