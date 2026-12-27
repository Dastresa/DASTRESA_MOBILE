import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../utils/solar_date.dart';

/// Displays today's Jalali date and refreshes at local midnight or app resume.
class TodaySolarDate extends StatefulWidget {
  const TodaySolarDate({super.key});

  @override
  State<TodaySolarDate> createState() => _TodaySolarDateState();
}

class _TodaySolarDateState extends State<TodaySolarDate>
    with WidgetsBindingObserver {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    final next = DateTime(_now.year, _now.month, _now.day + 1);
    _timer = Timer(
      next.difference(DateTime.now()) + const Duration(seconds: 1),
      _refresh,
    );
  }

  void _refresh() {
    if (!mounted) return;
    setState(() => _now = DateTime.now());
    _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(
        formatSolarDate(_now, weekday: true),
        textDirection: TextDirection.rtl,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
      );
}
