// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'AGRI-BOT';

  @override
  String get appSubtitle => 'Multi-Purpose Agricultural Robot';

  @override
  String get navDashboard => 'My Field';

  @override
  String get navAlerts => 'Alerts';

  @override
  String get navSettings => 'Settings';

  @override
  String get navHelpCenter => 'Help Center';

  @override
  String get navLanguage => 'Language';

  @override
  String get commonSave => 'Save';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonUndo => 'Undo';

  @override
  String get commonAllow => 'Allow';

  @override
  String get commonNotNow => 'Not now';

  @override
  String get commonView => 'View';

  @override
  String get commonOk => 'OK';

  @override
  String get commonLoading => 'Loading...';

  @override
  String get commonUnknown => 'Unknown';

  @override
  String get commonNone => 'None';

  @override
  String get commonOnline => 'Online';

  @override
  String get commonOffline => 'Offline';

  @override
  String get commonLive => 'Live';

  @override
  String get commonCached => 'Cached';

  @override
  String get commonReconnecting => 'Reconnecting...';

  @override
  String get commonConnect => 'Connect';

  @override
  String get commonDisconnect => 'Disconnect';

  @override
  String get authSignIn => 'Sign in';

  @override
  String get authCreateAccount => 'Create account';

  @override
  String get authAlreadyHaveAccount => 'Already have an account? Sign in';

  @override
  String get authNameLabel => 'Name';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authPasswordLabel => 'Password';

  @override
  String get authConfirmPasswordLabel => 'Confirm password';

  @override
  String get authValEnterName => 'Please enter your name';

  @override
  String get authValEnterEmail => 'Please enter your email';

  @override
  String get authValValidEmail => 'Enter a valid email address';

  @override
  String get authValPasswordLength => 'Password must be at least 6 characters';

  @override
  String get authValConfirmPassword => 'Please confirm your password';

  @override
  String get authValPasswordsMismatch => 'Passwords do not match';

  @override
  String get authLogout => 'Log out';

  @override
  String get authLogoutConfirmTitle => 'Log out';

  @override
  String get authLogoutConfirmMessage => 'Are you sure you want to sign out?';

  @override
  String serverUrlButton(String url) {
    return 'Server: $url';
  }

  @override
  String get serverUrlTitle => 'Server URL';

  @override
  String get serverUrlLabel => 'Backend URL';

  @override
  String get serverUrlInvalid =>
      'Enter a valid URL (e.g. http://192.168.14.190:8000)';

  @override
  String get serverTest => 'Test';

  @override
  String get serverTesting => 'Testing...';

  @override
  String get serverConnected => 'Connected to server!';

  @override
  String get serverUnexpectedResponse => 'Unexpected response.';

  @override
  String get dashboardTitle => 'My Field';

  @override
  String dashboardActiveDevicesCount(int online, int total) {
    return '$online / $total online';
  }

  @override
  String get dashboardActiveDevices => 'Active devices';

  @override
  String get dashboardLatestAlert => 'Latest alert';

  @override
  String get dashboardNoRecentAlerts => 'No recent alerts';

  @override
  String get dashboardNoDevicesTitle => 'No devices yet';

  @override
  String get dashboardNoDevicesSubtitle =>
      'Add a soil node or agricultural robot to start monitoring your field.';

  @override
  String get dashboardAddDevice => 'Add device';

  @override
  String get dashboardLoadDevicesError => 'Unable to load your field devices.';

  @override
  String get dashboardLoadSensorsError => 'Could not load sensor readings.';

  @override
  String get dashboardControlRobot => 'Control robot';

  @override
  String dashboardRobotStatusLine(String status, String kind) {
    return 'Status: $status ($kind)';
  }

  @override
  String get dashboardMenuTooltip => 'Menu';

  @override
  String get offlineBannerMessage =>
      'No internet connection. Showing last available readings.';

  @override
  String get offlineCachedBadge => 'Cached data';

  @override
  String offlineLastUpdatedLabel(String time) {
    return 'Last updated: $time';
  }

  @override
  String get offlineNoCachedData =>
      'No cached readings available yet. Connect to the internet to fetch field data.';

  @override
  String get offlineRobotControlWarning =>
      'Internet is offline. Cached readings do not prove the robot is reachable.';

  @override
  String liveConnectionLabel(String state) {
    return 'Live connection: $state';
  }

  @override
  String liveLastMessage(String time) {
    return 'Last message: $time';
  }

  @override
  String get liveLastMessageNone => 'Last message: None yet';

  @override
  String get liveReconnectNow => 'Reconnect now';

  @override
  String get timeNotUpdatedYet => 'Not updated yet';

  @override
  String get timeUpdatedJustNow => 'Updated just now';

  @override
  String timeUpdatedSecondsAgo(int seconds) {
    return 'Updated ${seconds}s ago';
  }

  @override
  String timeUpdatedMinutesAgo(int minutes) {
    return 'Updated ${minutes}m ago';
  }

  @override
  String timeUpdatedHoursAgo(int hours) {
    return 'Updated ${hours}h ago';
  }

  @override
  String timeUpdatedDaysAgo(int days) {
    return 'Updated ${days}d ago';
  }

  @override
  String get timeNeverSeen => 'Never seen';

  @override
  String get timeLastSeenJustNow => 'Last seen just now';

  @override
  String timeLastSeenMinutesAgo(int minutes) {
    return 'Last seen $minutes min ago';
  }

  @override
  String timeLastSeenHoursAgo(int hours) {
    return 'Last seen $hours hr ago';
  }

  @override
  String timeLastSeenDate(String date) {
    return 'Last seen $date';
  }

  @override
  String get dayToday => 'Today';

  @override
  String get dayYesterday => 'Yesterday';

  @override
  String get sensorSoilMoisture => 'Soil Moisture';

  @override
  String get sensorMoistureShort => 'Moisture';

  @override
  String get sensorSoilPh => 'Soil pH';

  @override
  String get sensorPhShort => 'pH';

  @override
  String get sensorTemperature => 'Temperature';

  @override
  String get sensorSoilTemperature => 'Soil Temperature';

  @override
  String get sensorAirTemperature => 'Air Temperature';

  @override
  String get sensorHumidity => 'Humidity';

  @override
  String get sensorNitrogen => 'Nitrogen (N)';

  @override
  String get sensorPhosphorus => 'Phosphorus (P)';

  @override
  String get sensorPotassium => 'Potassium (K)';

  @override
  String get sensorNpkShort => 'NPK';

  @override
  String get sensorBattery => 'Battery';

  @override
  String get deviceAddTitle => 'Add device';

  @override
  String get deviceIdLabel => 'Device ID';

  @override
  String get deviceNameLabel => 'Name';

  @override
  String get deviceKindLabel => 'Kind';

  @override
  String get deviceKindSoilNode => 'Soil Node';

  @override
  String get deviceKindRover => 'Rover';

  @override
  String get deviceKindRobot => 'Robot';

  @override
  String get deviceFieldNameLabel => 'Field name (optional)';

  @override
  String get deviceAddedMessage => 'Device added';

  @override
  String get deviceValEnterId => 'Please enter a device ID';

  @override
  String get deviceValIdInvalid => 'Device ID cannot contain spaces or \"/\"';

  @override
  String get deviceValEnterName => 'Please enter a device name';

  @override
  String get detailNoData => 'No data for this period';

  @override
  String get detailLoadChartError => 'Unable to load chart data.';

  @override
  String get detailLoadNpkError => 'Unable to load NPK chart data.';

  @override
  String get detailStatMin => 'Min';

  @override
  String get detailStatAvg => 'Avg';

  @override
  String get detailStatMax => 'Max';

  @override
  String get robotStatusTitle => 'Robot Status';

  @override
  String get robotOperatingMode => 'Operating mode';

  @override
  String get robotModeIdle => 'Idle';

  @override
  String get robotModeAuto => 'Auto';

  @override
  String get robotModeManual => 'Manual';

  @override
  String get robotModeReturning => 'Returning';

  @override
  String get robotModeError => 'Error';

  @override
  String get robotModeUnknown => 'Unknown';

  @override
  String get robotStart => 'Start Robot';

  @override
  String get robotStartShort => 'Start';

  @override
  String get robotStop => 'Stop Robot';

  @override
  String get robotStopShort => 'Stop';

  @override
  String get robotEmergencyHold => 'HOLD 1s FOR EMERGENCY STOP';

  @override
  String get robotEmergencySending => 'SENDING EMERGENCY STOP...';

  @override
  String robotTaskLabel(String task) {
    return 'Task: $task';
  }

  @override
  String robotCoordinatesLabel(String coords) {
    return 'Coordinates: $coords';
  }

  @override
  String get robotOfflineTitle => 'Robot is offline';

  @override
  String get robotOfflineReasonDisconnected =>
      'Robot is currently offline. Controls are disabled until it reconnects.';

  @override
  String get robotOfflineReasonStale =>
      'Status is older than 60 seconds. Treating robot as offline for safety.';

  @override
  String get robotOfflineCommandBlocked =>
      'Robot is offline. Command was not sent.';

  @override
  String get robotCommandSendError => 'Could not send command.';

  @override
  String get robotLoadStatusError => 'Unable to load robot status.';

  @override
  String get robotLoadHistoryError => 'Unable to load command history.';

  @override
  String robotSwitchModeTitle(String mode) {
    return 'Switch to $mode mode?';
  }

  @override
  String robotSwitchModeMessage(String fromMode, String toMode) {
    return 'The robot will switch from $fromMode to $toMode mode.';
  }

  @override
  String get robotSwitchModeConfirm => 'Switch mode';

  @override
  String get robotStartConfirmTitle => 'Start robot?';

  @override
  String robotStartConfirmMessage(String name) {
    return 'Start autonomous operation on $name.';
  }

  @override
  String get robotStopConfirmTitle => 'Stop robot?';

  @override
  String robotStopConfirmMessage(String name) {
    return 'Stop $name and pause its current task.';
  }

  @override
  String get robotGoToTitle => 'Go to location';

  @override
  String get robotLatitude => 'Latitude';

  @override
  String get robotLongitude => 'Longitude';

  @override
  String get robotEnterLatitude => 'Enter latitude';

  @override
  String get robotEnterLongitude => 'Enter longitude';

  @override
  String get robotLatRange => 'Must be -90 to 90';

  @override
  String get robotLonRange => 'Must be -180 to 180';

  @override
  String get robotSendHere => 'Send robot here';

  @override
  String get robotSendConfirmTitle => 'Send robot here?';

  @override
  String robotSendConfirmMessage(String name, String lat, String lon) {
    return 'Navigate $name to ($lat, $lon).';
  }

  @override
  String get robotSendConfirm => 'Send';

  @override
  String get robotCommandHistory => 'Command history';

  @override
  String get robotNoCommands => 'No commands sent yet';

  @override
  String get robotManualDrive => 'Manual drive';

  @override
  String get robotForward => 'Forward';

  @override
  String get robotLeft => 'Left';

  @override
  String get robotRight => 'Right';

  @override
  String get robotBack => 'Back';

  @override
  String get robotDidNotRespond => 'Robot did not respond';

  @override
  String get cmdStatusSent => 'Sent';

  @override
  String get cmdStatusAccepted => 'Accepted';

  @override
  String get cmdStatusDone => 'Done';

  @override
  String get cmdStatusFailed => 'Failed';

  @override
  String get cmdStatusTimeout => 'Timeout';

  @override
  String get cmdStatusUnknown => 'Unknown';

  @override
  String get cmdActionStart => 'Start';

  @override
  String get cmdActionStop => 'Stop';

  @override
  String get cmdActionEmergencyStop => 'Emergency stop';

  @override
  String get cmdActionSetMode => 'Mode change';

  @override
  String get cmdActionGoto => 'Go to location';

  @override
  String cmdOutcomeAccepted(String action) {
    return '$action command accepted';
  }

  @override
  String cmdOutcomeDone(String action) {
    return '$action command completed';
  }

  @override
  String cmdOutcomeFailed(String action) {
    return '$action command failed';
  }

  @override
  String cmdOutcomeSent(String action) {
    return '$action command sent';
  }

  @override
  String get alertsTitle => 'Alerts';

  @override
  String get alertsTabAlerts => 'Alerts';

  @override
  String get alertsTabRules => 'Rules';

  @override
  String get alertsEmptyTitle => 'No alerts. Your field looks healthy.';

  @override
  String get alertsLoadError => 'Unable to load alerts.';

  @override
  String get alertsAcknowledge => 'Acknowledge';

  @override
  String get alertsAckError => 'Could not acknowledge alert.';

  @override
  String alertsValueLabel(String value) {
    return 'Value $value';
  }

  @override
  String get alertsRulesEmptyTitle => 'No alert rules yet';

  @override
  String get alertsRulesEmptySubtitle =>
      'Create a rule to get notified when sensor readings cross a threshold.';

  @override
  String get alertsAddRule => 'Add rule';

  @override
  String get alertsLoadRulesError => 'Unable to load alert rules.';

  @override
  String get alertsDeleteRuleTitle => 'Delete rule?';

  @override
  String alertsDeleteRuleMessage(String rule) {
    return 'Remove \"$rule\"?';
  }

  @override
  String get alertsRuleDeleted => 'Rule deleted';

  @override
  String get alertsRuleDeleteError => 'Could not delete rule.';

  @override
  String get alertsRuleUpdateError => 'Could not update rule.';

  @override
  String get alertsEditRuleTitle => 'Edit alert rule';

  @override
  String get alertsNewRuleTitle => 'New alert rule';

  @override
  String get alertsPresetLowMoisture => 'Low moisture (<25)';

  @override
  String get alertsPresetPhRange => 'pH out of range';

  @override
  String get alertsPresetLowBattery => 'Low battery (<3.5)';

  @override
  String get alertsDeviceLabel => 'Device';

  @override
  String get alertsSelectDevice => 'Select a device';

  @override
  String get alertsMetricLabel => 'Metric';

  @override
  String get alertsConditionLabel => 'Condition';

  @override
  String get alertsConditionBelow => 'Below (<)';

  @override
  String get alertsConditionAbove => 'Above (>)';

  @override
  String get alertsThresholdLabel => 'Threshold';

  @override
  String get alertsEnterThreshold => 'Enter a threshold';

  @override
  String get alertsValidNumber => 'Enter a valid number';

  @override
  String alertsRangeError(String min, String max) {
    return 'Must be between $min and $max';
  }

  @override
  String get alertsDuplicateRule =>
      'A rule for this device, metric, and condition already exists.';

  @override
  String get alertsRuleUpdated => 'Rule updated';

  @override
  String get alertsRuleAdded => 'Alert rule added';

  @override
  String get alertsUpdateRule => 'Update rule';

  @override
  String get alertsSaveRule => 'Save rule';

  @override
  String alertsRulePreview(
      String metric, String direction, String value, String device) {
    return 'Alert me when $metric goes $direction $value on $device.';
  }

  @override
  String get alertsDirectionBelow => 'below';

  @override
  String get alertsDirectionAbove => 'above';

  @override
  String get pushEnableTitle => 'Enable alerts';

  @override
  String get pushEnableBody =>
      'Get alerts when soil moisture is low or the robot needs attention.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsNotificationsTitle => 'Notifications';

  @override
  String get settingsNotificationsActive => 'Push notifications active';

  @override
  String get settingsNotificationsSubtitle =>
      'Alerts, robot events, quiet hours';

  @override
  String get settingsAlertRulesTitle => 'Alert rules';

  @override
  String get settingsAlertRulesSubtitle => 'Manage metric thresholds';

  @override
  String get settingsLanguageTitle => 'Language';

  @override
  String get settingsLanguageSubtitle =>
      'Choose English, አማርኛ, or Afaan Oromoo';

  @override
  String get settingsHelpCenterTitle => 'Help Center';

  @override
  String get settingsHelpCenterSubtitle =>
      'Guides for sensors, robot controls, and offline mode';

  @override
  String get notifSettingsTitle => 'Notification settings';

  @override
  String get notifSettingsLoadError => 'Unable to load notification settings.';

  @override
  String get notifSettingsUpdateError =>
      'Could not update notification settings.';

  @override
  String get notifPermissionStatus => 'Permission status';

  @override
  String get notifPermissionAllowed => 'Allowed';

  @override
  String get notifPermissionDenied => 'Denied';

  @override
  String get notifPermissionUnknown => 'Not requested yet';

  @override
  String get notifDeviceRegistered => 'Device registered';

  @override
  String get notifOpenSystemSettings => 'Open system settings';

  @override
  String get notifEnableButton => 'Enable notifications';

  @override
  String get notifSoilCropTitle => 'Soil and crop alerts';

  @override
  String get notifSoilCropSubtitle =>
      'Threshold warnings for moisture, pH, temperature, and battery.';

  @override
  String get notifRobotEventsTitle => 'Robot events';

  @override
  String get notifRobotEventsSubtitle =>
      'Offline alerts, completed tasks, and robot errors.';

  @override
  String get notifQuietHoursTitle => 'Quiet hours';

  @override
  String get notifQuietHoursSubtitle =>
      'Silence routine alerts overnight. Critical robot errors still come through.';

  @override
  String get notifStartTime => 'Start time';

  @override
  String get notifEndTime => 'End time';

  @override
  String get notifSendTest => 'Send test notification';

  @override
  String get notifTestSent => 'Test notification requested.';

  @override
  String get languageScreenTitle => 'Language';

  @override
  String get languageScreenSubtitle =>
      'Select your preferred display language. Changes apply immediately.';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageAmharic => 'አማርኛ';

  @override
  String get languageOromo => 'Afaan Oromoo';

  @override
  String get languageEnglishSub => 'English (Default)';

  @override
  String get languageAmharicSub => 'Amharic (Ethiopia)';

  @override
  String get languageOromoSub => 'Afaan Oromoo (Oromia)';

  @override
  String languageSelectedFeedback(String language) {
    return 'Language switched to $language';
  }

  @override
  String get helpCenterTitle => 'Help Center';

  @override
  String get helpCenterIntroBanner =>
      'Practical guides for farmers using AGRI-BOT sensors, robot controls, and offline mode.';

  @override
  String get helpSecATitle => 'A. Introduction to AGRI-BOT';

  @override
  String get helpSecABody =>
      'AGRI-BOT is an agricultural monitoring and robotics system built to help farmers track soil and weather conditions in real time and operate field robots safely. Sensor nodes in your field send readings through LoRa and the backend server directly to your phone.';

  @override
  String get helpSecBTitle => 'B. Connecting the Agricultural Robot';

  @override
  String get helpSecBBody =>
      'Sign in with your farmer account, tap the + button on My Field, and register your robot or soil node using its unique Device ID (for example, robot-001 or node-001). Once registered, the device appears on your dashboard with an online status indicator.';

  @override
  String get helpSecCTitle => 'C. Understanding the Dashboard';

  @override
  String get helpSecCBody =>
      'The dashboard shows active devices, the latest alert summary, and sensor cards for each soil node. Green dots indicate healthy values, yellow indicates a warning range, and red means critical attention is needed. Tap any sensor tile to open historical charts.';

  @override
  String get helpSecDTitle => 'D. Soil Moisture';

  @override
  String get helpSecDBody =>
      'Soil moisture (%) measures water available in the root zone. Readings below 25% trigger a critical alert because crops may experience drought stress. Check moisture trends over 24 hours or 7 days before scheduling irrigation.';

  @override
  String get helpSecETitle => 'E. Temperature and Humidity';

  @override
  String get helpSecEBody =>
      'Temperature (°C) and air humidity (%) help you understand heat stress and evaporation rates. High temperatures above 35 °C increase crop water loss, while very high humidity can raise fungal disease risk.';

  @override
  String get helpSecFTitle => 'F. Soil Nutrients (NPK & pH)';

  @override
  String get helpSecFBody =>
      'Where supported by your sensor node, Nitrogen (N), Phosphorus (P), and Potassium (K) are shown in mg/kg, alongside Soil pH (0–14). Most crops grow best when soil pH stays between 5.5 and 7.5. Balanced NPK supports leaf growth, roots, and yield.';

  @override
  String get helpSecGTitle => 'G. Robot Control & Emergency Stop';

  @override
  String get helpSecGBody =>
      'Open Control robot from the dashboard to start or stop autonomous tasks, switch between Auto and Manual modes, or send the robot to GPS coordinates. Controls are locked whenever the robot is offline or stale (>60s). IMPORTANT: The Hold 1s Emergency Stop button is a safety aid—always use the physical hardware emergency stop switch on the robot for immediate hazards. Software instructions never replace physical safety stops.';

  @override
  String get helpSecHTitle => 'H. Alerts & Rules';

  @override
  String get helpSecHBody =>
      'AGRI-BOT alerts you when soil moisture drops too low, pH leaves the safe range, battery is low, or a robot error occurs. Open Alerts to acknowledge warnings or create custom threshold rules in the Rules tab.';

  @override
  String get helpSecITitle => 'I. Offline Operation & Cached Data';

  @override
  String get helpSecIBody =>
      'When internet connectivity is lost in the field, AGRI-BOT automatically displays the last valid sensor readings saved on your phone along with the last update timestamp and an offline banner. IMPORTANT: Cached readings may be outdated and never prove the robot is currently online. Robot commands cannot be sent offline and are never queued automatically.';

  @override
  String get helpSecJTitle => 'J. Language Selection';

  @override
  String get helpSecJBody =>
      'Open Settings → Language to switch between English, አማርኛ (Amharic), and Afaan Oromoo at any time. All screens update immediately and your choice stays saved even after restarting your phone or logging out.';

  @override
  String get helpSecKTitle => 'K. Troubleshooting';

  @override
  String get helpSecKBody =>
      '• Robot not connecting: Verify power, LoRa gateway range, and that status is less than 60s old.\n• Internet unavailable: Check mobile data or Wi-Fi; cached readings remain visible until connection returns.\n• Sensor readings unavailable: Pull down to refresh once online, or inspect the node battery voltage.\n• Battery low (<3.5 V / <20%): Recharge the node or robot battery before starting field tasks.\n• Login problems: Check your email, password, and Server URL in the login screen.\n• Backend connection failure: Tap Server URL and press Test to confirm the backend address is reachable.';
}
