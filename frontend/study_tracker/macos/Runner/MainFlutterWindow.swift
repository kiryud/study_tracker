import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    FlutterMethodChannel(
      name: ClockChannel.name,
      binaryMessenger: flutterViewController.engine.binaryMessenger
    ).setMethodCallHandler { call, result in
      call.method == "read" ? result(ClockChannel.read()) : result(FlutterMethodNotImplemented)
    }

    super.awakeFromNib()
  }
}

/// 측정 시계: 단조 시계(mach_continuous_time, 기기가 잠든 시간 포함)와
/// 부팅 식별값(kern.bootsessionuuid). iOS·macOS가 함께 쓴다.
enum ClockChannel {
  static let name = "study_tracker/clock"

  static func read() -> [String: Any] {
    var info = mach_timebase_info_data_t()
    mach_timebase_info(&info)
    let nanos = Double(mach_continuous_time()) * Double(info.numer) / Double(info.denom)
    return [
      "monoMs": Int64(nanos / 1_000_000),
      "bootKind": "exact",
      "bootValue": bootSessionUuid(),
    ]
  }

  private static func bootSessionUuid() -> String {
    var size = 0
    guard sysctlbyname("kern.bootsessionuuid", nil, &size, nil, 0) == 0, size > 0 else {
      return "boot-\(Int64(Date().timeIntervalSince1970 - ProcessInfo.processInfo.systemUptime))"
    }
    var buf = [CChar](repeating: 0, count: size)
    guard sysctlbyname("kern.bootsessionuuid", &buf, &size, nil, 0) == 0 else {
      return "boot-\(Int64(Date().timeIntervalSince1970 - ProcessInfo.processInfo.systemUptime))"
    }
    return String(cString: buf)
  }
}
