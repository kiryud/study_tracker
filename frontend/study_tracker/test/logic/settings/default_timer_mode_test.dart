import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import '../../helpers/app_harness.dart';

void main() {
  testWidgets('AZ-6 기본 모드: 카운트업으로 두면 다시 켤 때 스톱워치 칸', (t) async {
    var h = await AppHarness.launch(t);
    expect(h.st.trackerStartMode, TrackerStartMode.pomodoro);
    h.n.updateTimerSettings(startMode: .countup);
    h.n.selectMainTab(.tracker);
    h.n.setTrackerSubTab(.pomo);
    await AppHarness.settle(t);
    h = await h.relaunch();
    expect(h.st.trackerStartMode, TrackerStartMode.countup);
    expect(h.st.trackerSubTab, TrackerSubTab.stopwatch);
    h.n.updateTimerSettings(startMode: .countdown);
    await AppHarness.settle(t);
    h = await h.relaunch();
    expect(h.st.trackerSubTab, TrackerSubTab.pomo);
    expect(h.st.pomoView, PomoView.countdown);
    await h.dispose();
  });
}
