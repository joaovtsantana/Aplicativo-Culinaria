import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    let photosChannel = FlutterMethodChannel(
      name: "recipe_project/photos",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    photosChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "openPhotos":
        let photosURL = URL(fileURLWithPath: "/System/Applications/Photos.app")
        result(NSWorkspace.shared.open(photosURL))
      case "readClipboardImage":
        result(self.saveClipboardImage())
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    super.awakeFromNib()
  }

  private func saveClipboardImage() -> String? {
    let pasteboard = NSPasteboard.general
    guard let imageData = pasteboard.data(forType: .tiff) ?? pasteboard.data(forType: .png),
          let bitmap = NSBitmapImageRep(data: imageData),
          let pngData = bitmap.representation(using: .png, properties: [:]) else {
      return nil
    }

    let fileURL = FileManager.default.temporaryDirectory
      .appendingPathComponent("recipe_photo_\(UUID().uuidString).png")
    do {
      try pngData.write(to: fileURL)
      return fileURL.path
    } catch {
      return nil
    }
  }
}
