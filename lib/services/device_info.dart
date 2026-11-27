import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';

/// Mengembalikan nama / model perangkat untuk dikirim sebagai [device_name]
/// ke endpoint Laravel Sanctum.  Tidak pernah throw — fallback ke 'mobile'.
Future<String> getDeviceName() async {
  try {
    final plugin = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      final info = await plugin.androidInfo;
      // mis. "samsung SM-G991B" atau "google Pixel 7"
      return '${info.manufacturer} ${info.model}';
    } else if (Platform.isIOS) {
      final info = await plugin.iosInfo;
      // mis. "iPhone 15 Pro"
      return info.utsname.machine;
    }
    return 'mobile';
  } catch (_) {
    return 'mobile';
  }
}
