import 'package:dio/dio.dart';
import '../features/alerts/models/alert_item.dart';
import '../features/alerts/models/alert_rule.dart';
import '../features/dashboard/models/device.dart';
import '../features/dashboard/models/sensor_reading.dart';
import '../features/dashboard/models/series_point.dart';
import '../features/map/models/field_model.dart';
import '../features/map/models/mission_model.dart';
import '../features/operations/models/operation_log_model.dart';
import '../features/operations/models/operation_summary.dart';
import '../features/robot/models/control_lease.dart';
import '../features/robot/models/robot_capabilities.dart';
import '../features/robot/models/robot_command.dart';
import '../features/robot/models/robot_status.dart';
import '../features/schedules/models/schedule_model.dart';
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
    final normalized = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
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

  // Fields
  Future<List<FieldModel>> fields() => _guard(() async {
        final list = (await dio.get('/fields')).data as List<dynamic>;
        return list
            .map((e) => FieldModel.fromJson(e as Map<String, dynamic>))
            .toList();
      });

  Future<FieldModel> createField({
    required String name,
    required List<List<double>> boundary,
  }) =>
      _guard(() async {
        final response = await dio.post(
          '/fields',
          data: {'name': name, 'boundary': boundary},
        );
        return FieldModel.fromJson(response.data as Map<String, dynamic>);
      });

  Future<FieldModel> updateField(
    int id, {
    String? name,
    List<List<double>>? boundary,
  }) =>
      _guard(() async {
        final data = <String, dynamic>{
          if (name != null) 'name': name,
          if (boundary != null) 'boundary': boundary,
        };
        final response = await dio.put('/fields/$id', data: data);
        return FieldModel.fromJson(response.data as Map<String, dynamic>);
      });

  Future<void> deleteField(int id) => _guard(() async {
        await dio.delete('/fields/$id');
      });

  // Missions
  Future<List<MissionModel>> missions() => _guard(() async {
        final list = (await dio.get('/missions')).data as List<dynamic>;
        return list
            .map((e) => MissionModel.fromJson(e as Map<String, dynamic>))
            .toList();
      });

  Future<MissionModel> createMission({
    required String name,
    required int fieldId,
    required List<List<double>> waypoints,
    required String taskType,
  }) =>
      _guard(() async {
        final response = await dio.post(
          '/missions',
          data: {
            'name': name,
            'field_id': fieldId,
            'waypoints': waypoints,
            'task_type': taskType,
          },
        );
        return MissionModel.fromJson(response.data as Map<String, dynamic>);
      });

  Future<MissionModel> updateMission(
    int id, {
    String? name,
    int? fieldId,
    List<List<double>>? waypoints,
    String? taskType,
  }) =>
      _guard(() async {
        final data = <String, dynamic>{
          if (name != null) 'name': name,
          if (fieldId != null) 'field_id': fieldId,
          if (waypoints != null) 'waypoints': waypoints,
          if (taskType != null) 'task_type': taskType,
        };
        final response = await dio.put('/missions/$id', data: data);
        return MissionModel.fromJson(response.data as Map<String, dynamic>);
      });

  Future<void> deleteMission(int id) => _guard(() async {
        await dio.delete('/missions/$id');
      });

  // Schedules
  Future<List<ScheduleModel>> schedules() => _guard(() async {
        final list = (await dio.get('/schedules')).data as List<dynamic>;
        return list
            .map((e) => ScheduleModel.fromJson(e as Map<String, dynamic>))
            .toList();
      });

  Future<ScheduleModel> createSchedule({
    required String deviceId,
    required int missionId,
    required String name,
    required String repeat,
    required String startTimeUtc,
    List<int> weekdays = const [],
    String? startDateUtc,
    bool enabled = true,
  }) =>
      _guard(() async {
        final response = await dio.post(
          '/schedules',
          data: {
            'device_id': deviceId,
            'mission_id': missionId,
            'name': name,
            'repeat': repeat,
            'start_time': startTimeUtc,
            'weekdays': weekdays,
            if (startDateUtc != null) 'start_date': startDateUtc,
            'enabled': enabled,
          },
        );
        return ScheduleModel.fromJson(response.data as Map<String, dynamic>);
      });

  Future<ScheduleModel> updateSchedule(
    int id, {
    bool? enabled,
    String? startTimeUtc,
    List<int>? weekdays,
    String? repeat,
    String? startDateUtc,
    String? name,
    String? deviceId,
    int? missionId,
  }) =>
      _guard(() async {
        final data = <String, dynamic>{
          if (enabled != null) 'enabled': enabled,
          if (startTimeUtc != null) 'start_time': startTimeUtc,
          if (weekdays != null) 'weekdays': weekdays,
          if (repeat != null) 'repeat': repeat,
          if (startDateUtc != null) 'start_date': startDateUtc,
          if (name != null) 'name': name,
          if (deviceId != null) 'device_id': deviceId,
          if (missionId != null) 'mission_id': missionId,
        };
        final response = await dio.patch('/schedules/$id', data: data);
        return ScheduleModel.fromJson(response.data as Map<String, dynamic>);
      });

  Future<void> deleteSchedule(int id) => _guard(() async {
        await dio.delete('/schedules/$id');
      });

  Future<List<ScheduleRunModel>> scheduleRuns(int scheduleId) => _guard(() async {
        final list =
            (await dio.get('/schedules/$scheduleId/runs')).data as List<dynamic>;
        return list
            .map((e) => ScheduleRunModel.fromJson(e as Map<String, dynamic>))
            .toList();
      });

  // Operations & Track
  Future<List<OperationLogModel>> operations({
    String? deviceId,
    String? type,
    DateTime? from,
    DateTime? to,
    int? limit,
    int? offset,
    String? cursor,
  }) =>
      _guard(() async {
        final params = <String, dynamic>{
          if (deviceId != null && deviceId.isNotEmpty) 'device_id': deviceId,
          if (type != null && type.isNotEmpty) 'type': type,
          if (from != null) 'from': from.toUtc().toIso8601String(),
          if (to != null) 'to': to.toUtc().toIso8601String(),
          if (limit != null) 'limit': limit,
          if (offset != null) 'offset': offset,
          if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        };
        final raw = (await dio.get('/operations', queryParameters: params)).data;
        final list = raw is List
            ? raw
            : (raw is Map && raw['items'] is List
                ? raw['items'] as List<dynamic>
                : const <dynamic>[]);
        return list
            .map((e) => OperationLogModel.fromJson(e as Map<String, dynamic>))
            .toList();
      });

  Future<OperationSummary> operationsSummary({
    String? deviceId,
    DateTime? from,
    DateTime? to,
  }) =>
      _guard(() async {
        final params = <String, dynamic>{
          if (deviceId != null && deviceId.isNotEmpty) 'device_id': deviceId,
          if (from != null) 'from': from.toUtc().toIso8601String(),
          if (to != null) 'to': to.toUtc().toIso8601String(),
        };
        final data =
            (await dio.get('/operations/summary', queryParameters: params))
                .data as Map<String, dynamic>;
        return OperationSummary.fromJson(data);
      });

  Future<Device> updateDevice(
    String deviceId, {
    double? baseLat,
    double? baseLon,
    String? name,
    String? fieldName,
  }) =>
      _guard(() async {
        final data = <String, dynamic>{
          if (baseLat != null) 'base_lat': baseLat,
          if (baseLon != null) 'base_lon': baseLon,
          if (name != null) 'name': name,
          if (fieldName != null) 'field_name': fieldName,
        };
        final res = await dio.put('/devices/$deviceId', data: data);
        return Device.fromJson(res.data as Map<String, dynamic>);
      });

  Future<RobotCapabilities> deviceCapabilities(String deviceId) =>
      _guard(() async {
        final data = (await dio.get('/devices/$deviceId/capabilities')).data
            as Map<String, dynamic>;
        return RobotCapabilities.fromJson(data);
      });

  Future<ControlLease> acquireControlLease(String deviceId) => _guard(() async {
        final data = (await dio.post('/devices/$deviceId/control/acquire')).data
            as Map<String, dynamic>;
        return ControlLease.fromJson(data);
      });

  Future<DateTime> heartbeatControlLease(
    String deviceId,
    String leaseId,
  ) =>
      _guard(() async {
        final data = (await dio.post(
          '/devices/$deviceId/control/heartbeat',
          data: {'lease_id': leaseId},
        ))
            .data as Map<String, dynamic>;
        return DateTime.tryParse(data['expires_at']?.toString() ?? '') ??
            DateTime.now().add(const Duration(seconds: 5));
      });

  Future<void> releaseControlLease(String deviceId, String leaseId) =>
      _guard(() async {
        await dio.post(
          '/devices/$deviceId/control/release',
          data: {'lease_id': leaseId},
        );
      });

  Future<List<TrackPoint>> robotTrack(
    String deviceId, {
    String range = '24h',
  }) =>
      _guard(() async {
        final list = (await dio.get(
          '/devices/$deviceId/track',
          queryParameters: {'range': range},
        ))
            .data as List<dynamic>;
        return list
            .map((e) => TrackPoint.fromJson(e as Map<String, dynamic>))
            .toList();
      });
}
