import 'package:flutter/services.dart';
import 'local_image_picker_model.dart';

const MethodChannel _channel = MethodChannel('app.pos/local_image_picker');

Future<PickedLocalImage?> pickLocalImageImpl() async {
  try {
    final result = await _channel.invokeMapMethod<String, dynamic>('pickImage');
    if (result == null) return null;
    final rawBytes = result['bytes'];
    Uint8List? bytes;
    if (rawBytes is Uint8List) {
      bytes = rawBytes;
    } else if (rawBytes is List<int>) {
      bytes = Uint8List.fromList(rawBytes);
    }
    if (bytes == null || bytes.isEmpty) return null;
    final name = ('${result['filename'] ?? 'dish.jpg'}').trim();
    return PickedLocalImage(
      filename: name.isEmpty ? 'dish.jpg' : name,
      bytes: bytes,
    );
  } on MissingPluginException {
    throw 'Cần khởi động lại ứng dụng (nhấn q rồi chạy lại flutter run) 1 lần để nạp trình chọn ảnh gốc của thiết bị.';
  } on PlatformException catch (e) {
    throw e.message ?? 'Không thể mở thư viện ảnh trên thiết bị.';
  }
}
