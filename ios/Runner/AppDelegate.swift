import CoreHaptics
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let purrHaptics = PurrHapticsController()
  private var hapticsChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "little_purr/haptics",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    hapticsChannel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "setTexture" {
        guard let values = call.arguments as? [String: Any],
          let intensity = values["intensity"] as? NSNumber,
          let sharpness = values["sharpness"] as? NSNumber,
          intensity.doubleValue.isFinite, sharpness.doubleValue.isFinite else {
          result(FlutterError(code: "bad_arguments", message: "Expected finite texture values", details: nil))
          return
        }
        do {
          try self?.purrHaptics.setTexture(intensity: intensity.floatValue, sharpness: sharpness.floatValue)
          result(true)
        } catch {
          result(FlutterError(code: "haptics_unavailable", message: error.localizedDescription, details: nil))
        }
        return
      }
      if call.method == "setIntensity" {
        guard let value = call.arguments as? NSNumber, value.doubleValue.isFinite else {
          result(FlutterError(code: "bad_arguments", message: "Expected a finite number", details: nil))
          return
        }
        do {
          try self?.purrHaptics.setIntensity(value.floatValue)
          result(true)
        } catch {
          result(FlutterError(code: "haptics_unavailable", message: error.localizedDescription, details: nil))
        }
        return
      }
      guard call.method == "setActive" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let active = call.arguments as? Bool else {
        result(FlutterError(code: "bad_arguments", message: "Expected a Boolean", details: nil))
        return
      }
      guard let self = self else { result(false); return }
      do {
        result(try self.purrHaptics.setActive(active))
      } catch {
        result(FlutterError(code: "haptics_unavailable", message: error.localizedDescription, details: nil))
      }
    }
  }
}

/// One continuous event with live intensity/sharpness for the layered touch mix.
/// Kept in this file so the existing Runner target compiles it automatically.
private final class PurrHapticsController: NSObject {
  private var engine: CHHapticEngine?
  private var player: CHHapticAdvancedPatternPlayer?
  private var wantsActive = false
  private var isPlaying = false
  private var intensity: Float = 0.5
  private var textureIntensity: Float = 0.23
  private var sharpness: Float = 0

  func setIntensity(_ value: Float) throws {
    intensity = min(1, max(0, value))
    if isPlaying { try applyTexture() }
  }

  func setTexture(intensity: Float, sharpness: Float) throws {
    textureIntensity = min(1, max(0, intensity))
    self.sharpness = min(1, max(0, sharpness))
    guard wantsActive, UIApplication.shared.applicationState == .active else { return }
    // Recover an interrupted engine only while the same contact is still wanted.
    if isPlaying { try applyTexture() } else { try startIfNeeded() }
  }

  private func applyTexture() throws {
    try player?.sendParameters([
      CHHapticDynamicParameter(parameterID: .hapticIntensityControl,
        value: intensity * textureIntensity, relativeTime: 0),
      CHHapticDynamicParameter(parameterID: .hapticSharpnessControl,
        value: sharpness, relativeTime: 0)
    ], atTime: CHHapticTimeImmediate)
  }

  override init() {
    super.init()
    NotificationCenter.default.addObserver(self, selector: #selector(suspend),
      name: UIApplication.willResignActiveNotification, object: nil)
    NotificationCenter.default.addObserver(self, selector: #selector(suspend),
      name: UIApplication.didEnterBackgroundNotification, object: nil)
  }

  func setActive(_ active: Bool) throws -> Bool {
    if !active {
      suspend()
      return true
    }
    guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
      UIApplication.shared.applicationState == .active else { return false }
    wantsActive = true
    do {
      try startIfNeeded()
      return true
    } catch {
      suspend()
      throw error
    }
  }

  private func startIfNeeded() throws {
    if isPlaying { return }
    if engine == nil {
      let newEngine = try CHHapticEngine()
      newEngine.playsHapticsOnly = true
      newEngine.isAutoShutdownEnabled = true
      newEngine.stoppedHandler = { [weak self] _ in
        DispatchQueue.main.async {
          self?.player = nil
          self?.isPlaying = false
        }
      }
      newEngine.resetHandler = { [weak self] in
        DispatchQueue.main.async {
          guard let self = self else { return }
          self.player = nil
          self.isPlaying = false
          if self.wantsActive && UIApplication.shared.applicationState == .active {
            do { try self.startIfNeeded() } catch { self.suspend() }
          }
        }
      }
      engine = newEngine
    }
    guard let engine = engine else { return }
    try engine.start()
    if player == nil {
      let event = CHHapticEvent(eventType: .hapticContinuous, parameters: [
        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.0),
        CHHapticEventParameter(parameterID: .attackTime, value: 0.02)
      ], relativeTime: 0, duration: 30)
      let pattern = try CHHapticPattern(events: [event], parameters: [])
      let newPlayer = try engine.makeAdvancedPlayer(with: pattern)
      // Core Haptics limits each continuous event to 30 seconds. Native looping
      // sustains longer touches without a Dart timer or repeatedly firing taps.
      newPlayer.loopEnabled = true
      newPlayer.loopEnd = 30
      player = newPlayer
    }
    try player?.start(atTime: CHHapticTimeImmediate)
    // The short attack keeps startup soft while applying the initial mix.
    try applyTexture()
    isPlaying = true
  }

  @objc private func suspend() {
    wantsActive = false
    try? player?.stop(atTime: CHHapticTimeImmediate)
    isPlaying = false
  }

  deinit {
    NotificationCenter.default.removeObserver(self)
    try? player?.stop(atTime: CHHapticTimeImmediate)
    engine?.stop(completionHandler: nil)
  }
}
