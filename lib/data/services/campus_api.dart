import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import '../models.dart';
import 'auth_api.dart';

class CampusApi {
  CampusApi(this.token)
    : dio = Dio(
        BaseOptions(
          baseUrl: defaultApiBaseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 20),
          headers: {'Accept': 'application/json'},
        ),
      );
  final String? Function() token;
  final Dio dio;
  Options get options =>
      Options(headers: {'Authorization': 'Bearer ${token() ?? ''}'});
  Future<T> guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw const ApiFailure('unauthorized');
      if (e.response?.statusCode == 422) throw const ApiFailure('invalid');
      throw const ApiFailure('network');
    }
  }

  Future<List<dynamic>> list(String path) => guard(() async {
    var page = 1;
    final all = <dynamic>[];
    while (true) {
      final data =
          (await dio.get(
                path,
                queryParameters: {'page': page},
                options: options,
              )).data
              as Map;
      all.addAll(data['data'] as List);
      if (page >= (data['last_page'] as num).toInt()) break;
      page++;
    }
    return all;
  });
  Future<Map<String, dynamic>> post(String path, dynamic body) => guard(
    () async => Map<String, dynamic>.from(
      (await dio.post(path, data: body, options: options)).data as Map,
    ),
  );
  Future<Map<String, dynamic>> patch(String path, dynamic body) => guard(
    () async => Map<String, dynamic>.from(
      (await dio.patch(path, data: body, options: options)).data as Map,
    ),
  );
  Future<void> action(String path) => guard(() async {
    await dio.post(path, options: options);
  });
  Future<List<int>> image(String path) => guard(
    () async => (await dio.get<List<int>>(
      path,
      options: Options(
        responseType: ResponseType.bytes,
        headers: {'Authorization': 'Bearer ${token() ?? ''}'},
      ),
    )).data!,
  );
  Future<FormData> form(
    Map<String, dynamic> fields,
    String key,
    List<String> paths,
  ) async {
    final data = FormData.fromMap(fields);
    for (final path in paths) {
      final x = XFile(path);
      final bytes = await x.readAsBytes();
      data.files.add(
        MapEntry('$key[]', MultipartFile.fromBytes(bytes, filename: x.name)),
      );
    }
    return data;
  }
}

CampusItem itemFromApi(Map<String, dynamic> data) {
  final id = data['id'].toString();
  final pics = (data['images'] as List? ?? [])
      .map((e) => '/items/$id/images/${e['id']}')
      .toList();
  final user = data['user'] as Map?;
  return CampusItem(
    id: id,
    name: data['name'] as String,
    category: data['category'] as String,
    location: data['location'] as String,
    date: DateTime.parse(data['event_date'] as String),
    description: data['description'] as String,
    type: data['type'] as String,
    reporter: user?['name']?.toString() ?? 'NUBB Student',
    images: pics,
    createdAt: data['created_at'] == null
        ? null
        : DateTime.parse(data['created_at'] as String),
    review: data['review_status'] == 'pending'
        ? 'pendingReview'
        : (data['review_status'] ?? 'pendingReview').toString(),
    status: (data['item_status'] ?? 'available').toString(),
  );
}

Claim claimFromApi(Map<String, dynamic> data) => Claim(
  id: data['id'].toString(),
  item: itemFromApi(Map<String, dynamic>.from(data['item'] as Map)),
  date: DateTime.parse(data['created_at'] as String),
  explanation: data['explanation'] as String,
  extra: (data['additional_details'] ?? '').toString(),
  status: data['status'] as String,
  reviewMessage: (data['review_message'] ?? '').toString(),
);
