import 'package:dio/dio.dart';

import '../../catalog/domain/menu.dart';
import '../../time_slots/domain/time_slot.dart';
import '../domain/planning_repository.dart';

class ApiPlanningRepository implements PlanningRepository {
  ApiPlanningRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<Menu>> getMenus() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/menus',
      queryParameters: {'includeUnpublished': true, 'limit': 100},
    );
    final data = response.data?['data'] as Map<String, dynamic>? ?? {};
    final items = data['items'] as List<dynamic>? ?? const [];
    return items.map((value) {
      final json = value as Map<String, dynamic>;
      final dishes = json['dishes'] as List<dynamic>? ?? const [];
      return Menu(
        id: '${json['id'] ?? json['_id'] ?? ''}',
        date: '${json['date'] ?? ''}',
        title: '${json['title'] ?? 'Menu'}',
        dishIds: dishes.map((dish) {
          if (dish is Map<String, dynamic>) {
            return '${dish['id'] ?? dish['_id'] ?? ''}';
          }
          return '$dish';
        }).toList(),
        isPublished: json['isPublished'] as bool? ?? false,
      );
    }).toList();
  }

  @override
  Future<void> saveMenu(Menu menu) async {
    final body = {
      'date': menu.date,
      'title': menu.title,
      'dishIds': menu.dishIds,
      'isPublished': menu.isPublished,
    };
    if (menu.id.isEmpty) {
      await _dio.post<void>('/menus', data: body);
    } else {
      await _dio.patch<void>('/menus/${menu.id}', data: body);
    }
  }

  @override
  Future<void> deleteMenu(String id) async {
    await _dio.delete<void>('/menus/$id');
  }

  @override
  Future<List<TimeSlot>> getTimeSlots() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/time-slots',
      queryParameters: {'includeInactive': true, 'limit': 100},
    );
    final data = response.data?['data'] as Map<String, dynamic>? ?? {};
    final items = data['items'] as List<dynamic>? ?? const [];
    return items
        .map((value) => _timeSlotFromJson(value as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> saveTimeSlot(TimeSlot slot) async {
    final body = {
      'date': slot.date,
      'startTime': slot.startTime,
      'endTime': slot.endTime,
      'capacity': slot.capacity,
      'isActive': slot.isActive,
    };
    if (slot.id.isEmpty) {
      await _dio.post<void>('/time-slots', data: body);
    } else {
      await _dio.patch<void>('/time-slots/${slot.id}', data: body);
    }
  }

  TimeSlot _timeSlotFromJson(Map<String, dynamic> json) => TimeSlot(
    id: '${json['id'] ?? json['_id'] ?? ''}',
    date: '${json['date'] ?? ''}',
    startTime: '${json['startTime'] ?? ''}',
    endTime: '${json['endTime'] ?? ''}',
    capacity: (json['capacity'] as num? ?? 0).toInt(),
    booked: (json['bookedCount'] as num? ?? 0).toInt(),
    isActive: json['isActive'] as bool? ?? true,
  );
}
