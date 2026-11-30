import 'package:dio/dio.dart';

import '../domain/app_user.dart';

class UsersRepository {
  UsersRepository(this._dio);

  final Dio _dio;

  Future<List<AppUser>> getUsers() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/admin/users',
      queryParameters: {'limit': 100},
    );
    final data = response.data?['data'] as Map<String, dynamic>? ?? {};
    final items = data['items'] as List<dynamic>? ?? const [];
    return items.map((value) {
      final json = value as Map<String, dynamic>;
      return AppUser(
        id: '${json['id'] ?? json['_id'] ?? ''}',
        fullName: '${json['name'] ?? ''}',
        email: '${json['email'] ?? ''}',
        role: UserRole.values.firstWhere(
          (role) => role.name == json['role'],
          orElse: () => UserRole.student,
        ),
        isActive: json['isActive'] as bool? ?? true,
      );
    }).toList();
  }

  Future<void> setRole(String id, UserRole role) async {
    await _dio.patch<void>('/admin/users/$id/role', data: {'role': role.name});
  }

  Future<void> setActive(String id, bool isActive) async {
    await _dio.patch<void>(
      '/admin/users/$id/status',
      data: {'isActive': isActive},
    );
  }
}
