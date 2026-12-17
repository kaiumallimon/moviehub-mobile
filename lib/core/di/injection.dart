import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import '../network/circle_ftp_service.dart';
final sl = GetIt.instance;
Future<void> configureDependencies() async {
  sl.registerLazySingleton<Dio>(() => Dio(BaseOptions(connectTimeout: const Duration(seconds: 15), receiveTimeout: const Duration(seconds: 30))));
  sl.registerLazySingleton<CircleFtpService>(() => CircleFtpService(sl<Dio>()));
}
