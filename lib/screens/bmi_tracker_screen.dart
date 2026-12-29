
import 'package:flutter/material.dart';
import '../utils/app_actions.dart';
import '../repositories/app_preferences_controller.dart';
import '../repositories/health_repository.dart';
import '../utils/unit_converter.dart';
import '../utils/error_messages.dart';
import '../utils/health_calculations.dart';
import '../utils/app_themes.dart';

class BmiTrackerScreen extends StatefulWidget {
  final VoidCallback onBack;

  const BmiTrackerScreen({
    super.key,
    required this.onBack,
  });

  @override
  State<BmiTrackerScreen> createState() => _BmiTrackerScreenState();
}

class _BmiTrackerScreenState extends State<BmiTrackerScreen> {
  static const Color orange = Color(0xFFFF663B);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get muted => AppColors.dynamicMuted(const Color(0xFF7C8796));
  static Color get background => AppColors.dynamicBackground(const Color(0xFFF6F7F9));

  double? get height => HealthRepository.instance.heightCm;
  double? get weight => HealthRepository.instance.latestWeightKg;

  List<double> get bmiHistory {
    final h = height;
    if (h == null || h <= 0) return const [];
    return HealthRepository.instance.weightReadings
        .take(7)
        .toList()
        .reversed
        .map(
          (r) => HealthCalculations.calculateBmi(
            heightCm: h,
            weightKg: r.value,
          ),
        )
        .whereType<double>()
        .toList();
  }

  double? get bmi => HealthCalculations.calculateBmi(
    heightCm: height,
    weightKg: weight,
  );

  String get bmiCategory {
    final value = bmi;
    if (value == null) return 'Add height & weight';
    return HealthCalculations.bmiCategoryLabel(value);
  }

  Future<void> _showEditMeasurements() async {
    final result = await showDialog<Map<String, double>>(
      context: context,
      builder: (context) => _BmiEditDialog(
        initialHeight: height ?? 165,
        initialWeight: weight ?? 62,
      ),
    );
    if (!mounted || result == null) return;

    try {
      await HealthRepository.instance.updateHeightAndWeight(
        heightCm: result['height']!,
        weightKg: result['weight']!,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Measurements updated successfully!'),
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
    }
  }

  Widget _header() {
    return Row(
      children: [
        InkWell(
          onTap: widget.onBack,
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
              size: 18,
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
                'BODY MEASUREMENTS',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 1.5,
                  color: muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'BMI',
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
            width: 42,
            height: 42,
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

  Widget _bmiCard() {
    return Container(
      width: double.infinity,
      height: 205,
      decoration: BoxDecoration(
        color: AppColors.dynamicPeach(const Color(0xFFFFF4EE)),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFFFE8DB),
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            top: 20,
            left: 20,
            child: Icon(
              Icons.monitor_weight_outlined,
              color: orange,
              size: 23,
            ),
          ),
          Center(
            child: SizedBox(
              width: 155,
              height: 155,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 145,
                    height: 145,
                    child: CircularProgressIndicator(
                      value: bmi == null ? 0.0 : (bmi! / 35).clamp(0.0, 1.0),
                      strokeWidth: 11,
                      strokeCap: StrokeCap.round,
                      backgroundColor: const Color(0xFFE9EAEE),
                      valueColor:
                      const AlwaysStoppedAnimation<Color>(orange),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        bmi == null ? '--' : bmi!.toStringAsFixed(1),
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: dark,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        bmiCategory,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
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

  Widget _statItem(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: dark,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: TextStyle(
              color: muted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statistics() {
    final imperial = AppPreferencesController.instance.isImperial;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        children: [
          _statItem(
            height == null
                ? '--'
                : UnitConverter.formatHeight(height!, imperial: imperial),
            'Height',
          ),
          Container(
            height: 35,
            width: 1,
            color: AppColors.dynamicDivider(const Color(0xFFE5E7EB)),
          ),
          _statItem(
            weight == null
                ? '--'
                : UnitConverter.formatWeight(weight!, imperial: imperial),
            'Weight',
          ),
          Container(
            height: 35,
            width: 1,
            color: AppColors.dynamicDivider(const Color(0xFFE5E7EB)),
          ),
          _statItem(
            '18.5–24.9',
            'Reference',
          ),
        ],
      ),
    );
  }

  Widget _trendChart() {
    return Container(
      height: 165,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 15, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(20),
      ),
      child: CustomPaint(
        painter: _BmiChartPainter(
          values: List<double>.from(bmiHistory),
        ),
        child: Padding(
          padding: EdgeInsets.only(
            left: 3,
            right: 3,
            bottom: 2,
          ),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Mon',
                  style: TextStyle(fontSize: 10, color: muted),
                ),
                Text(
                  'Wed',
                  style: TextStyle(fontSize: 10, color: muted),
                ),
                Text(
                  'Fri',
                  style: TextStyle(fontSize: 10, color: muted),
                ),
                Text(
                  'Sun',
                  style: TextStyle(fontSize: 10, color: muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _informationCard() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.dynamicCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: orange,
            size: 19,
          ),
          SizedBox(width: 11),
          Expanded(
            child: Text(
              'BMI is a general measurement for tracking. '
                  'It does not describe your overall health.',
              style: TextStyle(
                color: muted,
                fontSize: 12,
                height: 1.5,
              ),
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(),
                const SizedBox(height: 22),
                _bmiCard(),
                _statistics(),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Your trend',
                      style: TextStyle(
                        color: dark,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${bmiHistory.length} logs',
                      style: const TextStyle(
                        color: orange,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                _trendChart(),
                const SizedBox(height: 22),
                _informationCard(),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _showEditMeasurements,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text(
                      'Update measurements',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: orange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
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
}

class _BmiEditDialog extends StatefulWidget {
  final double initialHeight;
  final double initialWeight;

  const _BmiEditDialog({
    required this.initialHeight,
    required this.initialWeight,
  });

  @override
  State<_BmiEditDialog> createState() => _BmiEditDialogState();
}

class _BmiEditDialogState extends State<_BmiEditDialog> {
  static const Color orange = Color(0xFFFF663B);

  late final TextEditingController heightController;
  late final TextEditingController weightController;

  String? errorMessage;

  @override
  void initState() {
    super.initState();

    heightController = TextEditingController(
      text: widget.initialHeight.toStringAsFixed(0),
    );

    weightController = TextEditingController(
      text: widget.initialWeight.toStringAsFixed(1),
    );
  }

  @override
  void dispose() {
    heightController.dispose();
    weightController.dispose();
    super.dispose();
  }

  void _save() {
    final newHeight = double.tryParse(
      heightController.text.trim(),
    );

    final newWeight = double.tryParse(
      weightController.text.trim(),
    );

    if (newHeight == null ||
        newWeight == null ||
        !newHeight.isFinite ||
        !newWeight.isFinite ||
        newHeight <= 0 ||
        newWeight <= 0) {
      setState(() {
        errorMessage = 'Please enter valid height and weight.';
      });
      return;
    }

    Navigator.of(context).pop({
      'height': newHeight,
      'weight': newWeight,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.dynamicCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: const Text(
        'Update measurements',
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: Color(0xFF263344),
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: heightController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Height',
                suffixText: 'cm',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: weightController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Weight',
                suffixText: 'kg',
                border: OutlineInputBorder(),
              ),
            ),
            if (errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                errorMessage!,
                style: const TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                ),
              ),
            ],
          ],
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
            backgroundColor: orange,
            foregroundColor: Colors.white,
          ),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _BmiChartPainter extends CustomPainter {
  final List<double> values;

  _BmiChartPainter({
    required this.values,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    final minimum = values.reduce(
          (a, b) => a < b ? a : b,
    );

    final maximum = values.reduce(
          (a, b) => a > b ? a : b,
    );

    final range = (maximum - minimum).abs() < 0.1
        ? 1.0
        : maximum - minimum;

    final points = <Offset>[];

    for (int i = 0; i < values.length; i++) {
      final x = 12 + i * (size.width - 24) / (values.length - 1);
      final normalized = (values[i] - minimum) / range;
      final y = 95 - normalized * 65;

      points.add(Offset(x, y));
    }

    final path = Path()
      ..moveTo(points.first.dx, points.first.dy);

    for (int i = 1; i < points.length; i++) {
      final previous = points[i - 1];
      final current = points[i];

      final middleX = (previous.dx + current.dx) / 2;

      path.cubicTo(
        middleX,
        previous.dy,
        middleX,
        current.dy,
        current.dx,
        current.dy,
      );
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFB77C87)
        ..strokeWidth = 2.3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    final marker = points.last;

    canvas.drawCircle(
      marker,
      4,
      Paint()..color = Colors.white,
    );

    canvas.drawCircle(
      marker,
      4,
      Paint()
        ..color = const Color(0xFFB77C87)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _BmiChartPainter oldDelegate) {
    if (oldDelegate.values.length != values.length) return true;

    for (int i = 0; i < values.length; i++) {
      if (oldDelegate.values[i] != values[i]) return true;
    }

    return false;
  }
}
