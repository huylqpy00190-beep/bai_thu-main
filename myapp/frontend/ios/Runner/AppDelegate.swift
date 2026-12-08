import Flutter
import PhotosUI
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate,
  FlutterImplicitEngineDelegate,
  PHPickerViewControllerDelegate,
  UIAdaptivePresentationControllerDelegate
{
  private var pendingPickerResult: FlutterResult?
  private var localImageChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "LocalImagePickerChannel") {
      let channel = FlutterMethodChannel(
        name: "app.pos/local_image_picker",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { [weak self] call, result in
        guard let self = self else {
          result(nil)
          return
        }
        if call.method == "pickImage" {
          self.presentPhotoPicker(result: result)
        } else if call.method == "openExternalUrl" {
          if let args = call.arguments as? [String: Any],
             let rawUrl = args["url"] as? String,
             let url = URL(string: rawUrl) {
            DispatchQueue.main.async {
              UIApplication.shared.open(url, options: [:]) { ok in
                result(ok)
              }
            }
          } else {
            result(false)
          }
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
      self.localImageChannel = channel
    }
  }

  private func activeTopViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .filter {
        $0.activationState == .foregroundActive || $0.activationState == .foregroundInactive
      }
    let keyWindow =
      scenes.flatMap { $0.windows }.first(where: { $0.isKeyWindow })
      ?? scenes.flatMap { $0.windows }.first
    var top = keyWindow?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }

  private func presentPhotoPicker(result: @escaping FlutterResult) {
    DispatchQueue.main.async { [weak self] in
      guard let self = self else {
        result(nil)
        return
      }
      if self.pendingPickerResult != nil {
        self.pendingPickerResult?(nil)
        self.pendingPickerResult = nil
      }
      guard let presenter = self.activeTopViewController() else {
        result(
          FlutterError(
            code: "NO_VIEW_CONTROLLER",
            message: "Không mở được thư viện ảnh lúc này.",
            details: nil
          )
        )
        return
      }
      self.pendingPickerResult = result
      var config = PHPickerConfiguration()
      config.selectionLimit = 1
      config.filter = .images
      let picker = PHPickerViewController(configuration: config)
      picker.delegate = self
      picker.presentationController?.delegate = self
      presenter.present(picker, animated: true)
    }
  }

  func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
    if let pending = pendingPickerResult {
      pendingPickerResult = nil
      pending(nil)
    }
  }

  func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
    picker.dismiss(animated: true)
    guard let pending = pendingPickerResult else { return }
    pendingPickerResult = nil

    guard let first = results.first else {
      pending(nil)
      return
    }

    let provider = first.itemProvider
    guard provider.canLoadObject(ofClass: UIImage.self) else {
      pending(
        FlutterError(
          code: "UNSUPPORTED_IMAGE",
          message: "Tệp đã chọn không phải hình ảnh hợp lệ.",
          details: nil
        )
      )
      return
    }

    provider.loadObject(ofClass: UIImage.self) { object, error in
      if let error = error {
        DispatchQueue.main.async {
          pending(
            FlutterError(
              code: "LOAD_FAILED",
              message: "Không đọc được ảnh từ máy: \(error.localizedDescription)",
              details: nil
            )
          )
        }
        return
      }
      guard let image = object as? UIImage else {
        DispatchQueue.main.async {
          pending(nil)
        }
        return
      }

      let maxDim: CGFloat = 1440
      var targetSize = image.size
      if targetSize.width > maxDim || targetSize.height > maxDim {
        if targetSize.width >= targetSize.height {
          targetSize = CGSize(
            width: maxDim,
            height: round(targetSize.height * maxDim / targetSize.width)
          )
        } else {
          targetSize = CGSize(
            width: round(targetSize.width * maxDim / targetSize.height),
            height: maxDim
          )
        }
      }

      let format = UIGraphicsImageRendererFormat.default()
      format.scale = 1.0
      let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
      let normalized = renderer.image { _ in
        image.draw(in: CGRect(origin: .zero, size: targetSize))
      }

      guard let jpegData = normalized.jpegData(compressionQuality: 0.85) else {
        DispatchQueue.main.async {
          pending(
            FlutterError(
              code: "ENCODE_FAILED",
              message: "Không xử lý được dữ liệu hình ảnh.",
              details: nil
            )
          )
        }
        return
      }

      let baseName = (provider.suggestedName ?? "dish")
        .replacingOccurrences(of: " ", with: "_")
      DispatchQueue.main.async {
        pending([
          "filename": "\(baseName.isEmpty ? "dish" : baseName).jpg",
          "bytes": FlutterStandardTypedData(bytes: jpegData),
        ])
      }
    }
  }
}
