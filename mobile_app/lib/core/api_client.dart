import 'package:dio/dio.dart';
import '../features/alerts/models/alert_item.dart';
import '../features/alerts/models/alert_rule.dart';
import '../features/dashboard/models/device.dart';
import '../features/dashboard/models/sensor_reading.dart';
import '../features/dashboard/models/series_point.dart';
import '../features/robot/models/robot_command.dart';
import '../features/robot/models/robot_status.dart';
import '../features/settings/models/notification_settings.dart';
import 'config.dart';
import 'network/api_exception.dart';
import 'storage/token_storage.dart';

class ApiClient {
  ApiClient(this._storage, {void Function()? onUnauthorized}) {
    dio = Dio(
      BaseOptions(
        baseUrl: '${AppConfig.apiBase}/api/v1',
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
      ),
    )..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) async {
            final token = await _storage.readToken();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
            handler.next(options);
          },
          onError: (error, handler) async {
            final isAuthEndpoint = error.requestOptions.path.startsWith('/auth/');
            if (error.response?.statusCode == 401 && !isAuthEndpoint) {
              await _storage.deleteToken();
              onUnauthorized?.call();
            }
            handler.next(error);
          },
        ),
      );
  }

  final TokenStorage _storage;
  late final Dio dio;

  void setBaseUrl(String baseUrl) {
    var normalized = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    normalized = normalized.replaceFirst(RegExp(r'/api/v1/?$'), '');
    dio.options.baseUrl = '$normalized/api/v1';
  }

  Future<bool> checkHealth([String? overrideBaseUrl]) => _guard(() async {
        final root = overrideBaseUrl != null
            ? overrideBaseUrl.trim().replaceAll(RegExp(r'/+$'), '')
            : dio.options.baseUrl.replaceFirst(RegExp(r'/api/v1/?$'), '');
        final response = await dio.get('$root/health');
        return response.statusCode == 200;
      });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> register(String name, String email, String password) => _guard(() async {
        final response = await dio.post(
          '/auth/register',
          data: {'name': name, 'email': email, 'password': password},
        );
        await _storage.saveToken(response.data['access_token'] as String);
      });

  Future<void> login(String email, String password) => _guard(() async {
        final response = await dio.post(
          '/auth/login',
          data: {'username': email, 'password': password},
          options: Options(contentType: Headers.formUrlEncodedContentType),
        );
        await _storage.saveToken(response.data['access_token'] as String);
      });

  Future<List<Device>> devices() => _guard(() async {
        final list = (await dio.get('/devices')).data as List<dynamic>;
        return list.map((e) => Device.fromJson(e as Map<String, dynamic>)).toList();
      });

  Future<Device> addDevice({
    required String deviceId,
    required String name,
    required String kind,
    String? fieldName,
  }) =>
      _guard(() async {
        final data = <String, dynamic>{
          'device_id': deviceId,
          'name': name,
          'kind': kind,
          if (fieldName != null && fieldName.trim().isNotEmpty) 'field_name': fieldName.trim(),
        };
        final response = await dio.post('/devices', data: data);
        return Device.fromJson(response.data as Map<String, dynamic>);
      });

  Future<SensorReading> latest(String id) => _guard(() async {
        final data = (await dio.get('/telemetry/$id/latest')).data as Map<String, dynamic>;
        return SensorReading.fromJson(data);
      });

  Future<List<SeriesPoint>> series(String id, String metric, {String range = '24h'}) => _guard(() async {
        final list = (await dio.get(
          '/telemetry/$id',
          queryParameters: {'metric': metric, 'range': range},
        ))
            .data as List<dynamic>;
        return list.map((e) => SeriesPoint.fromJson(e as Map<String, dynamic>)).toList();
      });

  Future<List<AlertItem>> alerts() => _guard(() async {
        final list = (await dio.get('/alerts')).data as List<dynamic>;
        return list.map((e) => AlertItem.fromJson(e as Map<String, dynamic>)).toList();
      });

  Future<void> ackAlert(int id) => _guard(() async {
        await dio.post('/alerts/$id/ack');
      });

  Future<List<AlertRule>> alertRules() => _guard(() async {
        final list = (await dio.get('/alert-rules')).data as List<dynamic>;
        return list.map((e) => AlertRule.fromJson(e as Map<String, dynamic>)).toList();
      });

  Future<AlertRule> createAlertRule({
    required String deviceId,
    required String metric,
    required String operator,
    required double threshold,
  }) =>
      _guard(() async {
        final response = await dio.post(
          '/alert-rules',
          data: {
            'device_id': deviceId,
            'metric': metric,
            'operator': operator,
            'threshold': threshold,
          },
        );
        return AlertRule.fromJson(response.data as Map<String, dynamic>);
      });

  Future<AlertRule> updateAlertRule(
    int id, {
    bool? enabled,
    double? threshold,
  }) =>
      _guard(() async {
        final data = <String, dynamic>{
          if (enabled != null) 'enabled': enabled,
          if (threshold != null) 'threshold': threshold,
        };
        final response = await dio.patch('/alert-rules/$id', data: data);
        return AlertRule.fromJson(response.data as Map<String, dynamic>);
      });

  Future<void> deleteAlertRule(int id) => _guard(() async {
        await dio.delete('/alert-rules/$id');
      });

  Future<RobotStatus> robotStatus(String deviceId) => _guard(() async {
        final data = (await dio.get('/devices/$deviceId/status')).data as Map<String, dynamic>;
        return RobotStatus.fromJson(data);
      });

  Future<RobotCommand> sendCommand(
    String id,
    String action, [
    Map<String, dynamic>? params,
  ]) =>
      _guard(() async {
        final response = await dio.post(
          '/commands/$id',
          data: {'action': action, 'params': params ?? {}},
        );
        return RobotCommand.fromJson(response.data as Map<String, dynamic>);
      });

  Future<List<RobotCommand>> commandHistory(String deviceId) => _guard(() async {
        final list = (await dio.get('/commands/$deviceId')).data as List<dynamic>;
        return list.map((e) => RobotCommand.fromJson(e as Map<String, dynamic>)).toList();
      });

  Future<RobotCommand> commandStatus(String cmdId) => _guard(() async {
        final data = (await dio.get('/commands/status/$cmdId')).data as Map<String, dynamic>;
        return RobotCommand.fromJson(data);
      });

  Future<void> registerPushToken({
    required String token,
    required String platform,
    String? deviceLabel,
  }) =>
      _guard(() async {
        await dio.post(
          '/push-tokens',
          data: {
            'token': token,
            'platform': platform,
            if (deviceLabel != null && deviceLabel.isNotEmpty) 'device_label': deviceLabel,
          },
        );
      });

  Future<void> unregisterPushToken(String token) => _guard(() async {
        await dio.delete('/push-tokens', data: {'token': token});
      });

  Future<NotificationSettings> notificationSettings() => _guard(() async {
        final data = (await dio.get('/notification-settings')).data as Map<String, dynamic>;
        return NotificationSettings.fromJson(data);
      });

  Future<NotificationSettings> updateNotificationSettings(NotificationSettings settings) =>
      _guard(() async {
        final data =
            (await dio.put('/notification-settings', data: settings.toJson())).data as Map<String, dynamic>;
        return NotificationSettings.fromJson(data);
      });

  Future<void> sendTestNotification() => _guard(() async {
        await dio.post('/push-tokens/test');
      });
}
