import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

/// Controla o Foreground Service do Android para gravar e enviar despesas
/// diretamente pela barra de notificações.
class BackgroundVoiceService {
  static const _methodChannel =
      MethodChannel('com.example.stingy/background_voice');
  static const _eventChannel =
      EventChannel('com.example.stingy/background_voice_events');

  Stream<String> get transcriptsStream {
    if (!Platform.isAndroid) return const Stream.empty();
    return _eventChannel
        .receiveBroadcastStream()
        .map((event) => event.toString());
  }

  Future<bool> requestRequiredPermissions() async {
    if (!Platform.isAndroid) return false;

    final micStatus = await Permission.microphone.request();
    final notifStatus = await Permission.notification.request();

    return micStatus.isGranted &&
        (notifStatus.isGranted || notifStatus.isLimited);
  }

  Future<bool> startService() async {
    if (!Platform.isAndroid) return false;
    final granted = await requestRequiredPermissions();
    if (!granted) return false;

    final started = await _methodChannel.invokeMethod<bool>('startService');
    return started ?? false;
  }

  Future<void> stopService() async {
    if (!Platform.isAndroid) return;
    await _methodChannel.invokeMethod<bool>('stopService');
  }

  Future<bool> isServiceRunning() async {
    if (!Platform.isAndroid) return false;
    final running = await _methodChannel.invokeMethod<bool>('isServiceRunning');
    return running ?? false;
  }

  Future<List<String>> consumePendingTranscripts() async {
    if (!Platform.isAndroid) return const [];
    final items = await _methodChannel
        .invokeMethod<List<dynamic>>('consumePendingTranscripts');
    return items?.map((e) => e.toString()).toList() ?? const [];
  }
}
