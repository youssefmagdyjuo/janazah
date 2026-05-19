import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class JanazahService {
  final Dio _dio = Dio(BaseOptions(baseUrl: 'http://localhost:5000/api'));

  Future<Map<String, dynamic>?> addJanazah({
    required String deceasedName,
    required String mosqueName,
    required double mosqueLat,
    required double mosqueLng,
    required String burialName,
    required double burialLat,
    required double burialLng,
    required DateTime prayerTime,
    String? notes,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) return null;

      final response = await _dio.post(
        '/janazah',
        data: {
          'deceased_name': deceasedName,
          'mosque_name': mosqueName,
          'mosque_lat': mosqueLat,
          'mosque_lng': mosqueLng,
          'burial_name': burialName,
          'burial_lat': burialLat,
          'burial_lng': burialLng,
          'prayer_time': prayerTime.toIso8601String(),
          'notes': notes ?? '',
        },
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
        ),
      );
      return response.data;
    } catch (e) {
      print('Add janazah error: $e');
      return null;
    }
  }

  Future<List<dynamic>?> getActiveJanazahs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) return null;

      final response = await _dio.get(
        '/janazah',
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
        ),
      );
      return response.data;
    } catch (e) {
      print('Get active janazahs error: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> confirmPrayer(int eventId, double lat, double lng) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) return null;

      final response = await _dio.post(
        '/attendance/prayer',
        data: {
          'janazah_event_id': eventId,
          'user_lat': lat,
          'user_lng': lng,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
        ),
      );
      return response.data;
    } catch (e) {
      print('Confirm prayer error: $e');
      if (e is DioException && e.response != null) {
        return {'error': e.response?.data['msg'] ?? 'خطأ في تأكيد الحضور'};
      }
      return {'error': 'فشل الاتصال بالخادم'};
    }
  }

  Future<Map<String, dynamic>?> confirmBurial(int eventId, double lat, double lng) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) return null;

      final response = await _dio.post(
        '/attendance/burial',
        data: {
          'janazah_event_id': eventId,
          'user_lat': lat,
          'user_lng': lng,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
        ),
      );
      return response.data;
    } catch (e) {
      print('Confirm burial error: $e');
      if (e is DioException && e.response != null) {
        return {'error': e.response?.data['msg'] ?? 'خطأ في تأكيد الحضور'};
      }
      return {'error': 'فشل الاتصال بالخادم'};
    }
  }
}
