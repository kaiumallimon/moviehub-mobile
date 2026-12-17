import 'package:dio/dio.dart';

import '../config/app_config.dart';

/// Reachability probe for the Circle FTP server. Any HTTP response means
/// the server is reachable on this network; a connection error or timeout
/// means this Wi-Fi / mobile data cannot reach Circle FTP.
abstract final class ServerStatus {
  static Future<bool> isCircleFtpReachable() async {
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 6),
        validateStatus: (_) => true,
      ),
    );
    try {
      await dio.get(AppConfig.circleFtpBase);
      return true;
    } catch (_) {
      return false;
    } finally {
      dio.close(force: true);
    }
  }
}
