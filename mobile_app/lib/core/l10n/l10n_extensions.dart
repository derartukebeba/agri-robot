import 'package:flutter/widgets.dart';
import '../../features/robot/models/robot_command.dart';
import '../../features/robot/models/robot_status.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/app_localizations_en.dart';
import 'oromo_material_localizations.dart';

extension AppLocalizationsContext on BuildContext {
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ??
      AppLocalizationsEn();
}

List<LocalizationsDelegate<dynamic>> get agriLocalizationsDelegates => [
      ...AppLocalizations.localizationsDelegates,
      const OromoMaterialLocalizationsDelegate(),
      const OromoCupertinoLocalizationsDelegate(),
      const OromoWidgetsLocalizationsDelegate(),
    ];

extension LocalizedLabels on AppLocalizations {
  String metricLabel(String metric) {
    switch (metric) {
      case 'moisture':
        return sensorMoistureShort;
      case 'ph':
        return sensorPhShort;
      case 'temp':
        return sensorTemperature;
      case 'humidity':
        return sensorHumidity;
      case 'n':
        return sensorNitrogen;
      case 'p':
        return sensorPhosphorus;
      case 'k':
        return sensorPotassium;
      case 'battery':
        return sensorBattery;
      default:
        return metric;
    }
  }

  String robotModeLabel(RobotMode mode) {
    switch (mode) {
      case RobotMode.idle:
        return robotModeIdle;
      case RobotMode.auto:
        return robotModeAuto;
      case RobotMode.manual:
        return robotModeManual;
      case RobotMode.returning:
        return robotModeReturning;
      case RobotMode.error:
        return robotModeError;
      case RobotMode.unknown:
        return robotModeUnknown;
    }
  }

  String commandStatusLabel(CommandStatus status) {
    switch (status) {
      case CommandStatus.sent:
        return cmdStatusSent;
      case CommandStatus.accepted:
        return cmdStatusAccepted;
      case CommandStatus.done:
        return cmdStatusDone;
      case CommandStatus.failed:
        return cmdStatusFailed;
      case CommandStatus.timeout:
        return cmdStatusTimeout;
      case CommandStatus.unknown:
        return cmdStatusUnknown;
    }
  }

  String commandActionLabel(String action) {
    switch (action) {
      case 'start':
        return cmdActionStart;
      case 'stop':
        return cmdActionStop;
      case 'emergency_stop':
        return cmdActionEmergencyStop;
      case 'set_mode':
        return cmdActionSetMode;
      case 'goto':
        return cmdActionGoto;
      default:
        return action;
    }
  }

  String deviceKindLabelFor(String kind) {
    switch (kind) {
      case 'soil_node':
        return deviceKindSoilNode;
      case 'rover':
        return deviceKindRover;
      case 'robot':
        return deviceKindRobot;
      default:
        return kind;
    }
  }
}
