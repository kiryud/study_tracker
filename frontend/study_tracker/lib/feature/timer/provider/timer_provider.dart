import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../service/timer_service.dart';

final timerServiceProvider = Provider<TimerService>((ref) {
  return const TimerService();
});
