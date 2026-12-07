import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'api.dart';
import 'auth_store.dart';

/// Đồng bộ dữ liệu thời gian thực qua WebSocket `/ws` giữa trình duyệt Web và Điện thoại.
class RealtimeSync {
  RealtimeSync._();
  static final RealtimeSync instance = RealtimeSync._();

  final StreamController<Map<String, dynamic>> _controller =
      StreamController<Map<String, dynamic>>.broadcast();

  WebSocketChannel? _channel;
  Timer? _reconnectTimer;
  int _listenerCount = 0;

  bool get _isWidgetTest {
    final String bindingName = WidgetsBinding.instance.runtimeType.toString();
    return bindingName.contains('Test');
  }

  Stream<Map<String, dynamic>> get events => _controller.stream;

  StreamSubscription<Map<String, dynamic>> listen(
    void Function(Map<String, dynamic> event) onEvent,
  ) {
    _listenerCount++;
    if (!_isWidgetTest && _channel == null) {
      _connect();
    }
    final StreamSubscription<Map<String, dynamic>> sub = _controller.stream
        .listen(onEvent);
    return _ManagedSubscription(sub, () {
      _listenerCount = (_listenerCount - 1).clamp(0, 1000000);
      if (_listenerCount == 0) {
        _disconnect();
      }
    });
  }

  Uri? _resolveWsUri(String token) {
    final String base = Api.base;
    if (base.startsWith('http://') || base.startsWith('https://')) {
      final Uri parsed = Uri.parse(base);
      final String scheme = parsed.scheme == 'https' ? 'wss' : 'ws';
      final String basePath = parsed.path.endsWith('/')
          ? parsed.path.substring(0, parsed.path.length - 1)
          : parsed.path;
      return parsed.replace(
        scheme: scheme,
        path: '$basePath/ws',
        queryParameters: <String, String>{'token': token},
      );
    }
    if (kIsWeb) {
      final Uri origin = Uri.base;
      final String scheme = origin.scheme == 'https' ? 'wss' : 'ws';
      final String prefix = base.startsWith('/') ? base : '/$base';
      final String cleanPrefix = prefix.endsWith('/')
          ? prefix.substring(0, prefix.length - 1)
          : prefix;
      return Uri(
        scheme: scheme,
        host: origin.host,
        port: origin.hasPort ? origin.port : null,
        path: '$cleanPrefix/ws',
        queryParameters: <String, String>{'token': token},
      );
    }
    return null;
  }

  Future<void> _connect() async {
    if (_isWidgetTest || _listenerCount <= 0) return;
    _reconnectTimer?.cancel();
    try {
      _channel?.sink.close();
    } catch (_) {}
    _channel = null;

    final String token = ((await AuthStore.token()) ?? '').trim();
    if (token.isEmpty || _listenerCount <= 0) return;

    final Uri? uri = _resolveWsUri(token);
    if (uri == null) return;

    try {
      final WebSocketChannel ch = WebSocketChannel.connect(uri);
      _channel = ch;
      ch.stream.listen(
        (dynamic message) {
          if (message is! String || message.trim().isEmpty) return;
          try {
            final dynamic decoded = jsonDecode(message);
            if (decoded is Map) {
              _controller.add(
                decoded.map(
                  (dynamic k, dynamic v) => MapEntry<String, dynamic>('$k', v),
                ),
              );
            }
          } catch (_) {}
        },
        onError: (_) => _scheduleReconnect(),
        onDone: _scheduleReconnect,
        cancelOnError: true,
      );
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    _channel = null;
    if (_isWidgetTest || _listenerCount <= 0) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 4), _connect);
  }

  void _disconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    try {
      _channel?.sink.close();
    } catch (_) {}
    _channel = null;
  }
}

class _ManagedSubscription implements StreamSubscription<Map<String, dynamic>> {
  final StreamSubscription<Map<String, dynamic>> _inner;
  final void Function() _onCancel;
  bool _cancelled = false;

  _ManagedSubscription(this._inner, this._onCancel);

  @override
  Future<void> cancel() {
    if (!_cancelled) {
      _cancelled = true;
      _onCancel();
    }
    return _inner.cancel();
  }

  @override
  void onData(void Function(Map<String, dynamic> data)? handleData) =>
      _inner.onData(handleData);

  @override
  void onError(Function? handleError) => _inner.onError(handleError);

  @override
  void onDone(void Function()? handleDone) => _inner.onDone(handleDone);

  @override
  void pause([Future<void>? resumeSignal]) => _inner.pause(resumeSignal);

  @override
  void resume() => _inner.resume();

  @override
  bool get isPaused => _inner.isPaused;

  @override
  Future<E> asFuture<E>([E? futureValue]) => _inner.asFuture<E>(futureValue);
}
