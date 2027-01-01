import CoreNFC
import Flutter

/// One reader session per chip: iOS shows its own sheet for it. The session
/// calls back on the main queue, so everything here stays on one thread.
public final class ChipReaderPlugin: NSObject, FlutterPlugin, NFCTagReaderSessionDelegate {
  private let channel: FlutterMethodChannel
  private var session: NFCTagReaderSession?
  private var done = ""
  private var unfit = ""

  private init(channel: FlutterMethodChannel) {
    self.channel = channel
    super.init()
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "kadenz_scanner/chips", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(ChipReaderPlugin(channel: channel), channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "radio":
      result(Self.mayRead ? "ready" : "none")
    case "ask":
      let texts = call.arguments as? [String: String] ?? [:]
      ask(hint: texts["hint"] ?? "", done: texts["done"] ?? "", unfit: texts["unfit"] ?? "")
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// A build without the entitlement cannot read: iOS ends every session of it
  /// at once. The app cannot look its entitlements up, so the build says it in
  /// its Info.plist.
  private static var mayRead: Bool {
    NFCTagReaderSession.readingAvailable
      && Bundle.main.object(forInfoDictionaryKey: "KadenzReadsChips") as? Bool == true
  }

  private func ask(hint: String, done: String, unfit: String) {
    guard Self.mayRead, session == nil,
      let session = NFCTagReaderSession(pollingOption: .iso14443, delegate: self, queue: .main)
    else { return }
    self.session = session
    self.done = done
    self.unfit = unfit
    session.alertMessage = hint
    session.begin()
  }

  public func tagReaderSessionDidBecomeActive(_ session: NFCTagReaderSession) {}

  public func tagReaderSession(_ session: NFCTagReaderSession, didDetect tags: [NFCTag]) {
    guard session === self.session, let first = tags.first else { return }
    guard tags.count == 1 else {
      // Two at once: nobody can say which one was meant.
      session.restartPolling()
      return
    }
    self.session = nil
    guard let number = Self.number(of: first) else {
      session.invalidate(errorMessage: unfit)
      channel.invokeMethod("tap", arguments: nil)
      return
    }
    session.alertMessage = done
    session.invalidate()
    channel.invokeMethod("tap", arguments: FlutterStandardTypedData(bytes: number))
  }

  /// NTAG21x and MIFARE Ultralight: seven bytes from NXP. Bank cards, identity
  /// cards and phones belong to other families.
  private static func number(of tag: NFCTag) -> Data? {
    guard case let .miFare(chip) = tag, chip.mifareFamily == .ultralight else { return nil }
    let number = chip.identifier
    guard number.count == 7, number.first == 0x04 else { return nil }
    return number
  }

  public func tagReaderSession(
    _ session: NFCTagReaderSession, didInvalidateWithError error: Error
  ) {
    // A session that has read its chip is no longer the current one.
    guard session === self.session else { return }
    self.session = nil
  }
}
