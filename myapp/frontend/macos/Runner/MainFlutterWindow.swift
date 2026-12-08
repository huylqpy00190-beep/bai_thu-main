import Cocoa
import FlutterMacOS
import UniformTypeIdentifiers

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    let channel = FlutterMethodChannel(
      name: "app.pos/local_image_picker",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "openExternalUrl" {
        if let args = call.arguments as? [String: Any],
           let rawUrl = args["url"] as? String,
           let url = URL(string: rawUrl)
        {
          DispatchQueue.main.async {
            let ok = NSWorkspace.shared.open(url)
            result(ok)
          }
        } else {
          result(false)
        }
        return
      }
      guard call.method == "pickImage" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let panel = NSOpenPanel()
      panel.canChooseFiles = true
      panel.canChooseDirectories = false
      panel.allowsMultipleSelection = false
      if #available(macOS 11.0, *) {
        panel.allowedContentTypes = [.image]
      }
      let handlePicked: (URL?) -> Void = { fileUrl in
        guard let fileUrl = fileUrl else {
          result(nil)
          return
        }
        do {
          let rawData = try Data(contentsOf: fileUrl)
          let ext = fileUrl.pathExtension.lowercased()
          let directOk =
            ["jpg", "jpeg", "png", "webp", "gif"].contains(ext) && rawData.count <= 3_500_000
          if directOk {
            result([
              "filename": fileUrl.lastPathComponent,
              "bytes": FlutterStandardTypedData(bytes: rawData),
            ])
            return
          }
          if let nsImg = NSImage(data: rawData),
            let tiff = nsImg.tiffRepresentation,
            let rep = NSBitmapImageRep(data: tiff),
            let jpg = rep.representation(
              using: .jpeg,
              properties: [.compressionFactor: 0.85]
            )
          {
            let baseName = fileUrl.deletingPathExtension().lastPathComponent
            result([
              "filename": "\(baseName.isEmpty ? "dish" : baseName).jpg",
              "bytes": FlutterStandardTypedData(bytes: jpg),
            ])
          } else {
            result(
              FlutterError(
                code: "INVALID_IMAGE",
                message: "Tệp đã chọn không phải hình ảnh hợp lệ.",
                details: nil
              )
            )
          }
        } catch {
          result(
            FlutterError(
              code: "READ_ERROR",
              message: "Không đọc được tệp ảnh: \(error.localizedDescription)",
              details: nil
            )
          )
        }
      }

      if let window = self {
        panel.beginSheetModal(for: window) { resp in
          handlePicked(resp == .OK ? panel.url : nil)
        }
      } else {
        let resp = panel.runModal()
        handlePicked(resp == .OK ? panel.url : nil)
      }
    }

    super.awakeFromNib()
  }
}
