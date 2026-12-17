import 'package:dio/dio.dart';
import '../config/app_config.dart';
class CircleFtpService {
  CircleFtpService(this._dio);
  final Dio _dio;
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    final res = await _dio.get('${AppConfig.circleFtpBase}$path', queryParameters: query);
    return res.data;
  }
  Future<dynamic> categories() => get('/api/categories');
  Future<dynamic> homePosts() => get('/api/home-page/getHomePagePosts');
  Future<Map<String, dynamic>> homeSections() async {
    final data = await homePosts();
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }
  Future<dynamic> posts({int page = 1, int limit = 20}) => get('/api/posts', query: {'page': page, 'limit': limit});
  Future<dynamic> search(String term) => get('/api/posts', query: {'searchTerm': term, 'order': 'desc'});
  Future<dynamic> postDetails(Object id) => get('/api/posts/$id');
  Future<dynamic> categoryPosts(Object id, {int page = 1, int limit = 20}) =>
      get('/api/posts', query: {'category': id, 'page': page, 'limit': limit, 'order': 'desc'});
}
