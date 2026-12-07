import 'local_image_picker_model.dart';
import 'local_image_picker_stub.dart'
    if (dart.library.js_interop) 'local_image_picker_web.dart';

export 'local_image_picker_model.dart';

class LocalImagePicker {
  /// Cho phép giả lập chọn ảnh trong môi trường kiểm thử tự động (flutter test).
  static Future<PickedLocalImage?> Function()? debugMockPicker;

  static Future<PickedLocalImage?> pickImage() {
    if (debugMockPicker != null) {
      return debugMockPicker!();
    }
    return pickLocalImageImpl();
  }
}
