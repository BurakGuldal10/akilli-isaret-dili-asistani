import CoreGraphics
import Flutter
import ImageIO
import UIKit
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "HandLandmarkerChannel") {
      HandLandmarkerChannel.register(with: registrar.messenger())
    }
  }
}

class SceneDelegate: FlutterSceneDelegate {}

/// Apple Vision tabanlı, MediaPipe 0..20 eklem sırasıyla uyumlu cihaz içi el algılayıcı.
final class HandLandmarkerChannel {
  private static let channelName = "com.tidasistani.app/hand_landmarker"
  private static let workerQueue = DispatchQueue(
    label: "com.tidasistani.app.hand_landmarker",
    qos: .userInitiated
  )

  private static let orderedJoints: [VNHumanHandPoseObservation.JointName] = [
    .wrist,
    .thumbCMC, .thumbMP, .thumbIP, .thumbTip,
    .indexMCP, .indexPIP, .indexDIP, .indexTip,
    .middleMCP, .middlePIP, .middleDIP, .middleTip,
    .ringMCP, .ringPIP, .ringDIP, .ringTip,
    .littleMCP, .littlePIP, .littleDIP, .littleTip,
  ]

  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "detectLandmarks" else {
        result(FlutterMethodNotImplemented)
        return
      }

      guard
        let args = call.arguments as? [String: Any],
        let typedData = args["bytes"] as? FlutterStandardTypedData,
        let width = args["width"] as? Int,
        let height = args["height"] as? Int,
        let bytesPerRow = args["bytesPerRow"] as? Int,
        width > 0,
        height > 0,
        bytesPerRow >= width * 4
      else {
        result([
          "hands": [],
          "orientedWidth": 0,
          "orientedHeight": 0,
        ])
        return
      }

      let pixelData = typedData.data
      workerQueue.async {
        let payload = detectHands(
          pixelData: pixelData,
          width: width,
          height: height,
          bytesPerRow: bytesPerRow
        )
        DispatchQueue.main.async {
          result(payload)
        }
      }
    }
  }

  private static func detectHands(
    pixelData: Data,
    width: Int,
    height: Int,
    bytesPerRow: Int
  ) -> [String: Any] {
    let isLandscapeBuffer = width > height
    let orientedWidth = isLandscapeBuffer ? height : width
    let orientedHeight = isLandscapeBuffer ? width : height

    guard let provider = CGDataProvider(data: pixelData as CFData) else {
      return [
        "hands": [],
        "orientedWidth": orientedWidth,
        "orientedHeight": orientedHeight,
      ]
    }

    let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue
      | CGImageAlphaInfo.premultipliedFirst.rawValue

    guard let cgImage = CGImage(
      width: width,
      height: height,
      bitsPerComponent: 8,
      bitsPerPixel: 32,
      bytesPerRow: bytesPerRow,
      space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGBitmapInfo(rawValue: bitmapInfo),
      provider: provider,
      decode: nil,
      shouldInterpolate: false,
      intent: .defaultIntent
    ) else {
      return [
        "hands": [],
        "orientedWidth": orientedWidth,
        "orientedHeight": orientedHeight,
      ]
    }

    let orientation: CGImagePropertyOrientation = isLandscapeBuffer ? .right : .up
    let request = VNDetectHumanHandPoseRequest()
    request.maximumHandCount = 2

    let handler = VNImageRequestHandler(
      cgImage: cgImage,
      orientation: orientation,
      options: [:]
    )

    do {
      try handler.perform([request])
    } catch {
      return [
        "hands": [],
        "orientedWidth": orientedWidth,
        "orientedHeight": orientedHeight,
      ]
    }

    guard let observations = request.results, !observations.isEmpty else {
      return [
        "hands": [],
        "orientedWidth": orientedWidth,
        "orientedHeight": orientedHeight,
      ]
    }

    var parsedHands: [(wristX: Double, points: [[String: Double]])] = []

    for observation in observations {
      guard let recognized = try? observation.recognizedPoints(.all) else {
        continue
      }

      var validJointCount = 0
      var jointPayloads: [[String: Double]] = []
      jointPayloads.reserveCapacity(orderedJoints.count)

      for joint in orderedJoints {
        if let point = recognized[joint], point.confidence > 0.05 {
          let conf = Double(point.confidence)
          if conf > 0.2 {
            validJointCount += 1
          }
          // Vision sol-alt (0,0) -> Flutter sol-üst (0,0) dönüşümü
          jointPayloads.append([
            "x": Double(point.location.x),
            "y": Double(1.0 - point.location.y),
            "c": conf,
          ])
        } else {
          jointPayloads.append([
            "x": 0.0,
            "y": 0.0,
            "c": 0.0,
          ])
        }
      }

      guard validJointCount >= 5 else {
        continue
      }

      let wristX = jointPayloads.first?["x"] ?? 0.0
      parsedHands.append((wristX: wristX, points: jointPayloads))
    }

    parsedHands.sort { $0.wristX < $1.wristX }

    return [
      "hands": parsedHands.map { $0.points },
      "orientedWidth": orientedWidth,
      "orientedHeight": orientedHeight,
    ]
  }
}
