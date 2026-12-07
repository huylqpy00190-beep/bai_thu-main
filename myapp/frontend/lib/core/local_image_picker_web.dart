import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'local_image_picker_model.dart';

@JS('document')
external _JSDocument get _document;

extension type _JSDocument._(JSObject _) implements JSObject {
  external JSObject createElement(String tagName);
  external _JSElement? get body;
}

extension type _JSElement._(JSObject _) implements JSObject {
  external void appendChild(JSObject child);
  external void remove();
}

extension type _JSInputElement._(JSObject _) implements JSObject {
  external set type(String value);
  external set accept(String value);
  external _JSStyle get style;
  external _JSFileList? get files;
  external void click();
  external void remove();
  external void addEventListener(String type, JSFunction listener);
}

extension type _JSStyle._(JSObject _) implements JSObject {
  external set display(String value);
}

extension type _JSFileList._(JSObject _) implements JSObject {
  external int get length;
  external _JSFile? item(int index);
}

extension type _JSFile._(JSObject _) implements JSObject {
  external String get name;
  external int get size;
  external String get type;
}

@JS('FileReader')
extension type _JSFileReader._(JSObject _) implements JSObject {
  external factory _JSFileReader();
  external JSAny? get result;
  external void readAsArrayBuffer(_JSFile blob);
  external void readAsDataURL(_JSFile blob);
  external void addEventListener(String type, JSFunction listener);
}

@JS('Image')
extension type _JSImageElement._(JSObject _) implements JSObject {
  external factory _JSImageElement();
  external set src(String value);
  external int get naturalWidth;
  external int get naturalHeight;
  external void addEventListener(String type, JSFunction listener);
}

extension type _JSCanvasElement._(JSObject _) implements JSObject {
  external set width(int value);
  external set height(int value);
  external _JSCanvasContext2D? getContext(String contextType);
  external String toDataURL([String type, num quality]);
}

extension type _JSCanvasContext2D._(JSObject _) implements JSObject {
  external void drawImage(
    JSObject image,
    num dx,
    num dy,
    num dWidth,
    num dHeight,
  );
}

Future<Uint8List> _readRawBytes(_JSFile file) {
  final completer = Completer<Uint8List>();
  final reader = _JSFileReader();
  reader.addEventListener(
    'load',
    ((JSAny? _) {
      if (completer.isCompleted) return;
      final res = reader.result;
      if (res != null) {
        final buf = (res as JSArrayBuffer).toDart;
        completer.complete(buf.asUint8List());
      } else {
        completer.completeError('Không đọc được dữ liệu ảnh từ máy.');
      }
    }).toJS,
  );
  reader.addEventListener(
    'error',
    ((JSAny? _) {
      if (!completer.isCompleted) {
        completer.completeError('Lỗi đọc tệp hình ảnh trên trình duyệt.');
      }
    }).toJS,
  );
  reader.readAsArrayBuffer(file);
  return completer.future;
}

Future<String> _readDataUrl(_JSFile file) {
  final completer = Completer<String>();
  final reader = _JSFileReader();
  reader.addEventListener(
    'load',
    ((JSAny? _) {
      if (completer.isCompleted) return;
      final res = reader.result;
      if (res != null) {
        completer.complete((res as JSString).toDart);
      } else {
        completer.completeError('Không đọc được ảnh.');
      }
    }).toJS,
  );
  reader.addEventListener(
    'error',
    ((JSAny? _) {
      if (!completer.isCompleted) {
        completer.completeError('Không đọc được tệp ảnh đã chọn.');
      }
    }).toJS,
  );
  reader.readAsDataURL(file);
  return completer.future;
}

Future<PickedLocalImage> _compressViaCanvas(
  _JSFile file,
  String originalName,
) async {
  final dataUrl = await _readDataUrl(file);
  final completer = Completer<PickedLocalImage>();
  final img = _JSImageElement();

  img.addEventListener(
    'load',
    ((JSAny? _) {
      if (completer.isCompleted) return;
      try {
        int w = img.naturalWidth;
        int h = img.naturalHeight;
        if (w <= 0 || h <= 0) {
          completer.completeError('Tệp đã chọn không phải hình ảnh hợp lệ.');
          return;
        }
        const int maxDim = 1440;
        if (w > maxDim || h > maxDim) {
          if (w >= h) {
            h = (h * maxDim / w).round();
            w = maxDim;
          } else {
            w = (w * maxDim / h).round();
            h = maxDim;
          }
        }
        final canvas = _JSCanvasElement._(_document.createElement('canvas'));
        canvas.width = w;
        canvas.height = h;
        final ctx = canvas.getContext('2d');
        if (ctx == null) {
          completer.completeError('Trình duyệt không hỗ trợ xử lý ảnh.');
          return;
        }
        ctx.drawImage(img, 0, 0, w, h);
        final outDataUrl = canvas.toDataURL('image/jpeg', 0.86);
        final commaIdx = outDataUrl.indexOf(',');
        final b64 = commaIdx >= 0
            ? outDataUrl.substring(commaIdx + 1)
            : outDataUrl;
        final bytes = base64Decode(b64);
        final baseName = originalName.replaceAll(RegExp(r'\.[^.]+$'), '');
        completer.complete(
          PickedLocalImage(
            filename: '${baseName.isEmpty ? 'dish' : baseName}.jpg',
            bytes: bytes,
          ),
        );
      } catch (e) {
        completer.completeError('Không nén được ảnh: $e');
      }
    }).toJS,
  );

  img.addEventListener(
    'error',
    ((JSAny? _) {
      if (!completer.isCompleted) {
        completer.completeError(
          'Định dạng ảnh không được trình duyệt hỗ trợ. Hãy chọn ảnh JPG, PNG hoặc WebP.',
        );
      }
    }).toJS,
  );

  img.src = dataUrl;
  return completer.future;
}

Future<PickedLocalImage?> pickLocalImageImpl() async {
  final completer = Completer<PickedLocalImage?>();
  final rawInput = _document.createElement('input');
  final input = _JSInputElement._(rawInput);
  input.type = 'file';
  input.accept = 'image/*';
  input.style.display = 'none';
  _document.body?.appendChild(rawInput);

  void cleanup() {
    try {
      input.remove();
    } catch (_) {}
  }

  input.addEventListener(
    'change',
    ((JSAny? _) {
      unawaited(() async {
        if (completer.isCompleted) return;
        final files = input.files;
        if (files == null || files.length == 0) {
          cleanup();
          completer.complete(null);
          return;
        }
        final file = files.item(0);
        if (file == null) {
          cleanup();
          completer.complete(null);
          return;
        }
        final name = file.name.trim().isEmpty ? 'dish.jpg' : file.name.trim();
        final mime = file.type.toLowerCase();
        final supportedDirect = mime == 'image/jpeg' ||
            mime == 'image/png' ||
            mime == 'image/webp' ||
            mime == 'image/gif';
        try {
          if (supportedDirect && file.size > 0 && file.size <= 3500000) {
            final bytes = await _readRawBytes(file);
            cleanup();
            completer.complete(PickedLocalImage(filename: name, bytes: bytes));
          } else {
            final compressed = await _compressViaCanvas(file, name);
            cleanup();
            completer.complete(compressed);
          }
        } catch (e) {
          cleanup();
          completer.completeError('$e');
        }
      }());
    }).toJS,
  );

  input.addEventListener(
    'cancel',
    ((JSAny? _) {
      cleanup();
      if (!completer.isCompleted) {
        completer.complete(null);
      }
    }).toJS,
  );

  input.click();
  return completer.future;
}
