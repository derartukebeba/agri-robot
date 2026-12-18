import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_am.dart';
import 'app_localizations_en.dart';
import 'app_localizations_om.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('am'),
    Locale('en'),
    Locale('om')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'AGRI-BOT'**
  String get appTitle;

  /// No description provided for @appSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Multi-Purpose Agricultural Robot'**
  String get appSubtitle;

  /// No description provided for @navDashboard.
  ///
  /// In en, this message translates to:
  /// **'My Field'**
  String get navDashboard;

  /// No description provided for @navAlerts.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get navAlerts;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navHelpCenter.
  ///
  /// In en, this message translates to:
  /// **'Help Center'**
  String get navHelpCenter;

  /// No description provided for @navLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get navLanguage;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// No description provided for @commonAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get commonAllow;

  /// No description provided for @commonNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get commonNotNow;

  /// No description provided for @commonView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get commonView;

  /// No description provided for @commonOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get commonLoading;

  /// No description provided for @commonUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get commonUnknown;

  /// No description provided for @commonNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get commonNone;

  /// No description provided for @commonOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get commonOnline;

  /// No description provided for @commonOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get commonOffline;

  /// No description provided for @commonLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get commonLive;

  /// No description provided for @commonCached.
  ///
  /// In en, this message translates to:
  /// **'Cached'**
  String get commonCached;

  /// No description provided for @commonReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting...'**
  String get commonReconnecting;

  /// No description provided for @commonConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get commonConnect;

  /// No description provided for @commonDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get commonDisconnect;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSignIn;

  /// No description provided for @authCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authCreateAccount;

  /// No description provided for @authAlreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get authAlreadyHaveAccount;

  /// No description provided for @authNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get authNameLabel;

  /// No description provided for @authEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmailLabel;

  /// No description provided for @authPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPasswordLabel;

  /// No description provided for @authConfirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get authConfirmPasswordLabel;

  /// No description provided for @authValEnterName.
  ///
  /// In en, this message translates to:
  /// **'Please enter your name'**
  String get authValEnterName;

  /// No description provided for @authValEnterEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email'**
  String get authValEnterEmail;

  /// No description provided for @authValValidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get authValValidEmail;

  /// No description provided for @authValPasswordLength.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get authValPasswordLength;

  /// No description provided for @authValConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Please confirm your password'**
  String get authValConfirmPassword;

  /// No description provided for @authValPasswordsMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get authValPasswordsMismatch;

  /// No description provided for @authLogout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get authLogout;

  /// No description provided for @authLogoutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get authLogoutConfirmTitle;

  /// No description provided for @authLogoutConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to sign out?'**
  String get authLogoutConfirmMessage;

  /// No description provided for @serverUrlButton.
  ///
  /// In en, this message translates to:
  /// **'Server: {url}'**
  String serverUrlButton(String url);

  /// No description provided for @serverUrlTitle.
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get serverUrlTitle;

  /// No description provided for @serverUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'Backend URL'**
  String get serverUrlLabel;

  /// No description provided for @serverUrlInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid URL (e.g. http://192.168.14.190:8000)'**
  String get serverUrlInvalid;

  /// No description provided for @serverTest.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get serverTest;

  /// No description provided for @serverTesting.
  ///
  /// In en, this message translates to:
  /// **'Testing...'**
  String get serverTesting;

  /// No description provided for @serverConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected to server!'**
  String get serverConnected;

  /// No description provided for @serverUnexpectedResponse.
  ///
  /// In en, this message translates to:
  /// **'Unexpected response.'**
  String get serverUnexpectedResponse;

  /// No description provided for @dashboardTitle.
  ///
  /// In en, this message translates to:
  /// **'My Field'**
  String get dashboardTitle;

  /// No description provided for @dashboardActiveDevicesCount.
  ///
  /// In en, this message translates to:
  /// **'{online} / {total} online'**
  String dashboardActiveDevicesCount(int online, int total);

  /// No description provided for @dashboardActiveDevices.
  ///
  /// In en, this message translates to:
  /// **'Active devices'**
  String get dashboardActiveDevices;

  /// No description provided for @dashboardLatestAlert.
  ///
  /// In en, this message translates to:
  /// **'Latest alert'**
  String get dashboardLatestAlert;

  /// No description provided for @dashboardNoRecentAlerts.
  ///
  /// In en, this message translates to:
  /// **'No recent alerts'**
  String get dashboardNoRecentAlerts;

  /// No description provided for @dashboardNoDevicesTitle.
  ///
  /// In en, this message translates to:
  /// **'No devices yet'**
  String get dashboardNoDevicesTitle;

  /// No description provided for @dashboardNoDevicesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a soil node or agricultural robot to start monitoring your field.'**
  String get dashboardNoDevicesSubtitle;

  /// No description provided for @dashboardAddDevice.
  ///
  /// In en, this message translates to:
  /// **'Add device'**
  String get dashboardAddDevice;

  /// No description provided for @dashboardLoadDevicesError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load your field devices.'**
  String get dashboardLoadDevicesError;

  /// No description provided for @dashboardLoadSensorsError.
  ///
  /// In en, this message translates to:
  /// **'Could not load sensor readings.'**
  String get dashboardLoadSensorsError;

  /// No description provided for @dashboardControlRobot.
  ///
  /// In en, this message translates to:
  /// **'Control robot'**
  String get dashboardControlRobot;

  /// No description provided for @dashboardRobotStatusLine.
  ///
  /// In en, this message translates to:
  /// **'Status: {status} ({kind})'**
  String dashboardRobotStatusLine(String status, String kind);

  /// No description provided for @dashboardMenuTooltip.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get dashboardMenuTooltip;

  /// No description provided for @offlineBannerMessage.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Showing last available readings.'**
  String get offlineBannerMessage;

  /// No description provided for @offlineCachedBadge.
  ///
  /// In en, this message translates to:
  /// **'Cached data'**
  String get offlineCachedBadge;

  /// No description provided for @offlineLastUpdatedLabel.
  ///
  /// In en, this message translates to:
  /// **'Last updated: {time}'**
  String offlineLastUpdatedLabel(String time);

  /// No description provided for @offlineNoCachedData.
  ///
  /// In en, this message translates to:
  /// **'No cached readings available yet. Connect to the internet to fetch field data.'**
  String get offlineNoCachedData;

  /// No description provided for @offlineRobotControlWarning.
  ///
  /// In en, this message translates to:
  /// **'Internet is offline. Cached readings do not prove the robot is reachable.'**
  String get offlineRobotControlWarning;

  /// No description provided for @liveConnectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Live connection: {state}'**
  String liveConnectionLabel(String state);

  /// No description provided for @liveLastMessage.
  ///
  /// In en, this message translates to:
  /// **'Last message: {time}'**
  String liveLastMessage(String time);

  /// No description provided for @liveLastMessageNone.
  ///
  /// In en, this message translates to:
  /// **'Last message: None yet'**
  String get liveLastMessageNone;

  /// No description provided for @liveReconnectNow.
  ///
  /// In en, this message translates to:
  /// **'Reconnect now'**
  String get liveReconnectNow;

  /// No description provided for @timeNotUpdatedYet.
  ///
  /// In en, this message translates to:
  /// **'Not updated yet'**
  String get timeNotUpdatedYet;

  /// No description provided for @timeUpdatedJustNow.
  ///
  /// In en, this message translates to:
  /// **'Updated just now'**
  String get timeUpdatedJustNow;

  /// No description provided for @timeUpdatedSecondsAgo.
  ///
  /// In en, this message translates to:
  /// **'Updated {seconds}s ago'**
  String timeUpdatedSecondsAgo(int seconds);

  /// No description provided for @timeUpdatedMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'Updated {minutes}m ago'**
  String timeUpdatedMinutesAgo(int minutes);

  /// No description provided for @timeUpdatedHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'Updated {hours}h ago'**
  String timeUpdatedHoursAgo(int hours);

  /// No description provided for @timeUpdatedDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'Updated {days}d ago'**
  String timeUpdatedDaysAgo(int days);

  /// No description provided for @timeNeverSeen.
  ///
  /// In en, this message translates to:
  /// **'Never seen'**
  String get timeNeverSeen;

  /// No description provided for @timeLastSeenJustNow.
  ///
  /// In en, this message translates to:
  /// **'Last seen just now'**
  String get timeLastSeenJustNow;

  /// No description provided for @timeLastSeenMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'Last seen {minutes} min ago'**
  String timeLastSeenMinutesAgo(int minutes);

  /// No description provided for @timeLastSeenHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'Last seen {hours} hr ago'**
  String timeLastSeenHoursAgo(int hours);

  /// No description provided for @timeLastSeenDate.
  ///
  /// In en, this message translates to:
  /// **'Last seen {date}'**
  String timeLastSeenDate(String date);

  /// No description provided for @dayToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dayToday;

  /// No description provided for @dayYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get dayYesterday;

  /// No description provided for @sensorSoilMoisture.
  ///
  /// In en, this message translates to:
  /// **'Soil Moisture'**
  String get sensorSoilMoisture;

  /// No description provided for @sensorMoistureShort.
  ///
  /// In en, this message translates to:
  /// **'Moisture'**
  String get sensorMoistureShort;

  /// No description provided for @sensorSoilPh.
  ///
  /// In en, this message translates to:
  /// **'Soil pH'**
  String get sensorSoilPh;

  /// No description provided for @sensorPhShort.
  ///
  /// In en, this message translates to:
  /// **'pH'**
  String get sensorPhShort;

  /// No description provided for @sensorTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get sensorTemperature;

  /// No description provided for @sensorSoilTemperature.
  ///
  /// In en, this message translates to:
  /// **'Soil Temperature'**
  String get sensorSoilTemperature;

  /// No description provided for @sensorAirTemperature.
  ///
  /// In en, this message translates to:
  /// **'Air Temperature'**
  String get sensorAirTemperature;

  /// No description provided for @sensorHumidity.
  ///
  /// In en, this message translates to:
  /// **'Humidity'**
  String get sensorHumidity;

  /// No description provided for @sensorNitrogen.
  ///
  /// In en, this message translates to:
  /// **'Nitrogen (N)'**
  String get sensorNitrogen;

  /// No description provided for @sensorPhosphorus.
  ///
  /// In en, this message translates to:
  /// **'Phosphorus (P)'**
  String get sensorPhosphorus;

  /// No description provided for @sensorPotassium.
  ///
  /// In en, this message translates to:
  /// **'Potassium (K)'**
  String get sensorPotassium;

  /// No description provided for @sensorNpkShort.
  ///
  /// In en, this message translates to:
  /// **'NPK'**
  String get sensorNpkShort;

  /// No description provided for @sensorBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery'**
  String get sensorBattery;

  /// No description provided for @deviceAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add device'**
  String get deviceAddTitle;

  /// No description provided for @deviceIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Device ID'**
  String get deviceIdLabel;

  /// No description provided for @deviceNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get deviceNameLabel;

  /// No description provided for @deviceKindLabel.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get deviceKindLabel;

  /// No description provided for @deviceKindSoilNode.
  ///
  /// In en, this message translates to:
  /// **'Soil Node'**
  String get deviceKindSoilNode;

  /// No description provided for @deviceKindRover.
  ///
  /// In en, this message translates to:
  /// **'Rover'**
  String get deviceKindRover;

  /// No description provided for @deviceKindRobot.
  ///
  /// In en, this message translates to:
  /// **'Robot'**
  String get deviceKindRobot;

  /// No description provided for @deviceFieldNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Field name (optional)'**
  String get deviceFieldNameLabel;

  /// No description provided for @deviceAddedMessage.
  ///
  /// In en, this message translates to:
  /// **'Device added'**
  String get deviceAddedMessage;

  /// No description provided for @deviceValEnterId.
  ///
  /// In en, this message translates to:
  /// **'Please enter a device ID'**
  String get deviceValEnterId;

  /// No description provided for @deviceValIdInvalid.
  ///
  /// In en, this message translates to:
  /// **'Device ID cannot contain spaces or \"/\"'**
  String get deviceValIdInvalid;

  /// No description provided for @deviceValEnterName.
  ///
  /// In en, this message translates to:
  /// **'Please enter a device name'**
  String get deviceValEnterName;

  /// No description provided for @detailNoData.
  ///
  /// In en, this message translates to:
  /// **'No data for this period'**
  String get detailNoData;

  /// No description provided for @detailLoadChartError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load chart data.'**
  String get detailLoadChartError;

  /// No description provided for @detailLoadNpkError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load NPK chart data.'**
  String get detailLoadNpkError;

  /// No description provided for @detailStatMin.
  ///
  /// In en, this message translates to:
  /// **'Min'**
  String get detailStatMin;

  /// No description provided for @detailStatAvg.
  ///
  /// In en, this message translates to:
  /// **'Avg'**
  String get detailStatAvg;

  /// No description provided for @detailStatMax.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get detailStatMax;

  /// No description provided for @robotStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Robot Status'**
  String get robotStatusTitle;

  /// No description provided for @robotOperatingMode.
  ///
  /// In en, this message translates to:
  /// **'Operating mode'**
  String get robotOperatingMode;

  /// No description provided for @robotModeIdle.
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get robotModeIdle;

  /// No description provided for @robotModeAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get robotModeAuto;

  /// No description provided for @robotModeManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get robotModeManual;

  /// No description provided for @robotModeReturning.
  ///
  /// In en, this message translates to:
  /// **'Returning'**
  String get robotModeReturning;

  /// No description provided for @robotModeError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get robotModeError;

  /// No description provided for @robotModeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get robotModeUnknown;

  /// No description provided for @robotStart.
  ///
  /// In en, this message translates to:
  /// **'Start Robot'**
  String get robotStart;

  /// No description provided for @robotStartShort.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get robotStartShort;

  /// No description provided for @robotStop.
  ///
  /// In en, this message translates to:
  /// **'Stop Robot'**
  String get robotStop;

  /// No description provided for @robotStopShort.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get robotStopShort;

  /// No description provided for @robotEmergencyHold.
  ///
  /// In en, this message translates to:
  /// **'HOLD 1s FOR EMERGENCY STOP'**
  String get robotEmergencyHold;

  /// No description provided for @robotEmergencySending.
  ///
  /// In en, this message translates to:
  /// **'SENDING EMERGENCY STOP...'**
  String get robotEmergencySending;

  /// No description provided for @robotTaskLabel.
  ///
  /// In en, this message translates to:
  /// **'Task: {task}'**
  String robotTaskLabel(String task);

  /// No description provided for @robotCoordinatesLabel.
  ///
  /// In en, this message translates to:
  /// **'Coordinates: {coords}'**
  String robotCoordinatesLabel(String coords);

  /// No description provided for @robotOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'Robot is offline'**
  String get robotOfflineTitle;

  /// No description provided for @robotOfflineReasonDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Robot is currently offline. Controls are disabled until it reconnects.'**
  String get robotOfflineReasonDisconnected;

  /// No description provided for @robotOfflineReasonStale.
  ///
  /// In en, this message translates to:
  /// **'Status is older than 60 seconds. Treating robot as offline for safety.'**
  String get robotOfflineReasonStale;

  /// No description provided for @robotOfflineCommandBlocked.
  ///
  /// In en, this message translates to:
  /// **'Robot is offline. Command was not sent.'**
  String get robotOfflineCommandBlocked;

  /// No description provided for @robotCommandSendError.
  ///
  /// In en, this message translates to:
  /// **'Could not send command.'**
  String get robotCommandSendError;

  /// No description provided for @robotLoadStatusError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load robot status.'**
  String get robotLoadStatusError;

  /// No description provided for @robotLoadHistoryError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load command history.'**
  String get robotLoadHistoryError;

  /// No description provided for @robotSwitchModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch to {mode} mode?'**
  String robotSwitchModeTitle(String mode);

  /// No description provided for @robotSwitchModeMessage.
  ///
  /// In en, this message translates to:
  /// **'The robot will switch from {fromMode} to {toMode} mode.'**
  String robotSwitchModeMessage(String fromMode, String toMode);

  /// No description provided for @robotSwitchModeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Switch mode'**
  String get robotSwitchModeConfirm;

  /// No description provided for @robotStartConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Start robot?'**
  String get robotStartConfirmTitle;

  /// No description provided for @robotStartConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Start autonomous operation on {name}.'**
  String robotStartConfirmMessage(String name);

  /// No description provided for @robotStopConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop robot?'**
  String get robotStopConfirmTitle;

  /// No description provided for @robotStopConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Stop {name} and pause its current task.'**
  String robotStopConfirmMessage(String name);

  /// No description provided for @robotGoToTitle.
  ///
  /// In en, this message translates to:
  /// **'Go to location'**
  String get robotGoToTitle;

  /// No description provided for @robotLatitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get robotLatitude;

  /// No description provided for @robotLongitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get robotLongitude;

  /// No description provided for @robotEnterLatitude.
  ///
  /// In en, this message translates to:
  /// **'Enter latitude'**
  String get robotEnterLatitude;

  /// No description provided for @robotEnterLongitude.
  ///
  /// In en, this message translates to:
  /// **'Enter longitude'**
  String get robotEnterLongitude;

  /// No description provided for @robotLatRange.
  ///
  /// In en, this message translates to:
  /// **'Must be -90 to 90'**
  String get robotLatRange;

  /// No description provided for @robotLonRange.
  ///
  /// In en, this message translates to:
  /// **'Must be -180 to 180'**
  String get robotLonRange;

  /// No description provided for @robotSendHere.
  ///
  /// In en, this message translates to:
  /// **'Send robot here'**
  String get robotSendHere;

  /// No description provided for @robotSendConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Send robot here?'**
  String get robotSendConfirmTitle;

  /// No description provided for @robotSendConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Navigate {name} to ({lat}, {lon}).'**
  String robotSendConfirmMessage(String name, String lat, String lon);

  /// No description provided for @robotSendConfirm.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get robotSendConfirm;

  /// No description provided for @robotCommandHistory.
  ///
  /// In en, this message translates to:
  /// **'Command history'**
  String get robotCommandHistory;

  /// No description provided for @robotNoCommands.
  ///
  /// In en, this message translates to:
  /// **'No commands sent yet'**
  String get robotNoCommands;

  /// No description provided for @robotManualDrive.
  ///
  /// In en, this message translates to:
  /// **'Manual drive'**
  String get robotManualDrive;

  /// No description provided for @robotForward.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get robotForward;

  /// No description provided for @robotLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get robotLeft;

  /// No description provided for @robotRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get robotRight;

  /// No description provided for @robotBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get robotBack;

  /// No description provided for @robotDidNotRespond.
  ///
  /// In en, this message translates to:
  /// **'Robot did not respond'**
  String get robotDidNotRespond;

  /// No description provided for @cmdStatusSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get cmdStatusSent;

  /// No description provided for @cmdStatusAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get cmdStatusAccepted;

  /// No description provided for @cmdStatusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get cmdStatusDone;

  /// No description provided for @cmdStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get cmdStatusFailed;

  /// No description provided for @cmdStatusTimeout.
  ///
  /// In en, this message translates to:
  /// **'Timeout'**
  String get cmdStatusTimeout;

  /// No description provided for @cmdStatusUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get cmdStatusUnknown;

  /// No description provided for @cmdActionStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get cmdActionStart;

  /// No description provided for @cmdActionStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get cmdActionStop;

  /// No description provided for @cmdActionEmergencyStop.
  ///
  /// In en, this message translates to:
  /// **'Emergency stop'**
  String get cmdActionEmergencyStop;

  /// No description provided for @cmdActionSetMode.
  ///
  /// In en, this message translates to:
  /// **'Mode change'**
  String get cmdActionSetMode;

  /// No description provided for @cmdActionGoto.
  ///
  /// In en, this message translates to:
  /// **'Go to location'**
  String get cmdActionGoto;

  /// No description provided for @cmdOutcomeAccepted.
  ///
  /// In en, this message translates to:
  /// **'{action} command accepted'**
  String cmdOutcomeAccepted(String action);

  /// No description provided for @cmdOutcomeDone.
  ///
  /// In en, this message translates to:
  /// **'{action} command completed'**
  String cmdOutcomeDone(String action);

  /// No description provided for @cmdOutcomeFailed.
  ///
  /// In en, this message translates to:
  /// **'{action} command failed'**
  String cmdOutcomeFailed(String action);

  /// No description provided for @cmdOutcomeSent.
  ///
  /// In en, this message translates to:
  /// **'{action} command sent'**
  String cmdOutcomeSent(String action);

  /// No description provided for @alertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get alertsTitle;

  /// No description provided for @alertsTabAlerts.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get alertsTabAlerts;

  /// No description provided for @alertsTabRules.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get alertsTabRules;

  /// No description provided for @alertsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No alerts. Your field looks healthy.'**
  String get alertsEmptyTitle;

  /// No description provided for @alertsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load alerts.'**
  String get alertsLoadError;

  /// No description provided for @alertsAcknowledge.
  ///
  /// In en, this message translates to:
  /// **'Acknowledge'**
  String get alertsAcknowledge;

  /// No description provided for @alertsAckError.
  ///
  /// In en, this message translates to:
  /// **'Could not acknowledge alert.'**
  String get alertsAckError;

  /// No description provided for @alertsValueLabel.
  ///
  /// In en, this message translates to:
  /// **'Value {value}'**
  String alertsValueLabel(String value);

  /// No description provided for @alertsRulesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No alert rules yet'**
  String get alertsRulesEmptyTitle;

  /// No description provided for @alertsRulesEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a rule to get notified when sensor readings cross a threshold.'**
  String get alertsRulesEmptySubtitle;

  /// No description provided for @alertsAddRule.
  ///
  /// In en, this message translates to:
  /// **'Add rule'**
  String get alertsAddRule;

  /// No description provided for @alertsLoadRulesError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load alert rules.'**
  String get alertsLoadRulesError;

  /// No description provided for @alertsDeleteRuleTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete rule?'**
  String get alertsDeleteRuleTitle;

  /// No description provided for @alertsDeleteRuleMessage.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{rule}\"?'**
  String alertsDeleteRuleMessage(String rule);

  /// No description provided for @alertsRuleDeleted.
  ///
  /// In en, this message translates to:
  /// **'Rule deleted'**
  String get alertsRuleDeleted;

  /// No description provided for @alertsRuleDeleteError.
  ///
  /// In en, this message translates to:
  /// **'Could not delete rule.'**
  String get alertsRuleDeleteError;

  /// No description provided for @alertsRuleUpdateError.
  ///
  /// In en, this message translates to:
  /// **'Could not update rule.'**
  String get alertsRuleUpdateError;

  /// No description provided for @alertsEditRuleTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit alert rule'**
  String get alertsEditRuleTitle;

  /// No description provided for @alertsNewRuleTitle.
  ///
  /// In en, this message translates to:
  /// **'New alert rule'**
  String get alertsNewRuleTitle;

  /// No description provided for @alertsPresetLowMoisture.
  ///
  /// In en, this message translates to:
  /// **'Low moisture (<25)'**
  String get alertsPresetLowMoisture;

  /// No description provided for @alertsPresetPhRange.
  ///
  /// In en, this message translates to:
  /// **'pH out of range'**
  String get alertsPresetPhRange;

  /// No description provided for @alertsPresetLowBattery.
  ///
  /// In en, this message translates to:
  /// **'Low battery (<3.5)'**
  String get alertsPresetLowBattery;

  /// No description provided for @alertsDeviceLabel.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get alertsDeviceLabel;

  /// No description provided for @alertsSelectDevice.
  ///
  /// In en, this message translates to:
  /// **'Select a device'**
  String get alertsSelectDevice;

  /// No description provided for @alertsMetricLabel.
  ///
  /// In en, this message translates to:
  /// **'Metric'**
  String get alertsMetricLabel;

  /// No description provided for @alertsConditionLabel.
  ///
  /// In en, this message translates to:
  /// **'Condition'**
  String get alertsConditionLabel;

  /// No description provided for @alertsConditionBelow.
  ///
  /// In en, this message translates to:
  /// **'Below (<)'**
  String get alertsConditionBelow;

  /// No description provided for @alertsConditionAbove.
  ///
  /// In en, this message translates to:
  /// **'Above (>)'**
  String get alertsConditionAbove;

  /// No description provided for @alertsThresholdLabel.
  ///
  /// In en, this message translates to:
  /// **'Threshold'**
  String get alertsThresholdLabel;

  /// No description provided for @alertsEnterThreshold.
  ///
  /// In en, this message translates to:
  /// **'Enter a threshold'**
  String get alertsEnterThreshold;

  /// No description provided for @alertsValidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number'**
  String get alertsValidNumber;

  /// No description provided for @alertsRangeError.
  ///
  /// In en, this message translates to:
  /// **'Must be between {min} and {max}'**
  String alertsRangeError(String min, String max);

  /// No description provided for @alertsDuplicateRule.
  ///
  /// In en, this message translates to:
  /// **'A rule for this device, metric, and condition already exists.'**
  String get alertsDuplicateRule;

  /// No description provided for @alertsRuleUpdated.
  ///
  /// In en, this message translates to:
  /// **'Rule updated'**
  String get alertsRuleUpdated;

  /// No description provided for @alertsRuleAdded.
  ///
  /// In en, this message translates to:
  /// **'Alert rule added'**
  String get alertsRuleAdded;

  /// No description provided for @alertsUpdateRule.
  ///
  /// In en, this message translates to:
  /// **'Update rule'**
  String get alertsUpdateRule;

  /// No description provided for @alertsSaveRule.
  ///
  /// In en, this message translates to:
  /// **'Save rule'**
  String get alertsSaveRule;

  /// No description provided for @alertsRulePreview.
  ///
  /// In en, this message translates to:
  /// **'Alert me when {metric} goes {direction} {value} on {device}.'**
  String alertsRulePreview(
      String metric, String direction, String value, String device);

  /// No description provided for @alertsDirectionBelow.
  ///
  /// In en, this message translates to:
  /// **'below'**
  String get alertsDirectionBelow;

  /// No description provided for @alertsDirectionAbove.
  ///
  /// In en, this message translates to:
  /// **'above'**
  String get alertsDirectionAbove;

  /// No description provided for @pushEnableTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable alerts'**
  String get pushEnableTitle;

  /// No description provided for @pushEnableBody.
  ///
  /// In en, this message translates to:
  /// **'Get alerts when soil moisture is low or the robot needs attention.'**
  String get pushEnableBody;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotificationsTitle;

  /// No description provided for @settingsNotificationsActive.
  ///
  /// In en, this message translates to:
  /// **'Push notifications active'**
  String get settingsNotificationsActive;

  /// No description provided for @settingsNotificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Alerts, robot events, quiet hours'**
  String get settingsNotificationsSubtitle;

  /// No description provided for @settingsAlertRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Alert rules'**
  String get settingsAlertRulesTitle;

  /// No description provided for @settingsAlertRulesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage metric thresholds'**
  String get settingsAlertRulesSubtitle;

  /// No description provided for @settingsLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageTitle;

  /// No description provided for @settingsLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose English, አማርኛ, or Afaan Oromoo'**
  String get settingsLanguageSubtitle;

  /// No description provided for @settingsHelpCenterTitle.
  ///
  /// In en, this message translates to:
  /// **'Help Center'**
  String get settingsHelpCenterTitle;

  /// No description provided for @settingsHelpCenterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Guides for sensors, robot controls, and offline mode'**
  String get settingsHelpCenterSubtitle;

  /// No description provided for @notifSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notification settings'**
  String get notifSettingsTitle;

  /// No description provided for @notifSettingsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load notification settings.'**
  String get notifSettingsLoadError;

  /// No description provided for @notifSettingsUpdateError.
  ///
  /// In en, this message translates to:
  /// **'Could not update notification settings.'**
  String get notifSettingsUpdateError;

  /// No description provided for @notifPermissionStatus.
  ///
  /// In en, this message translates to:
  /// **'Permission status'**
  String get notifPermissionStatus;

  /// No description provided for @notifPermissionAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get notifPermissionAllowed;

  /// No description provided for @notifPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Denied'**
  String get notifPermissionDenied;

  /// No description provided for @notifPermissionUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not requested yet'**
  String get notifPermissionUnknown;

  /// No description provided for @notifDeviceRegistered.
  ///
  /// In en, this message translates to:
  /// **'Device registered'**
  String get notifDeviceRegistered;

  /// No description provided for @notifOpenSystemSettings.
  ///
  /// In en, this message translates to:
  /// **'Open system settings'**
  String get notifOpenSystemSettings;

  /// No description provided for @notifEnableButton.
  ///
  /// In en, this message translates to:
  /// **'Enable notifications'**
  String get notifEnableButton;

  /// No description provided for @notifSoilCropTitle.
  ///
  /// In en, this message translates to:
  /// **'Soil and crop alerts'**
  String get notifSoilCropTitle;

  /// No description provided for @notifSoilCropSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Threshold warnings for moisture, pH, temperature, and battery.'**
  String get notifSoilCropSubtitle;

  /// No description provided for @notifRobotEventsTitle.
  ///
  /// In en, this message translates to:
  /// **'Robot events'**
  String get notifRobotEventsTitle;

  /// No description provided for @notifRobotEventsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Offline alerts, completed tasks, and robot errors.'**
  String get notifRobotEventsSubtitle;

  /// No description provided for @notifQuietHoursTitle.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours'**
  String get notifQuietHoursTitle;

  /// No description provided for @notifQuietHoursSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Silence routine alerts overnight. Critical robot errors still come through.'**
  String get notifQuietHoursSubtitle;

  /// No description provided for @notifStartTime.
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get notifStartTime;

  /// No description provided for @notifEndTime.
  ///
  /// In en, this message translates to:
  /// **'End time'**
  String get notifEndTime;

  /// No description provided for @notifSendTest.
  ///
  /// In en, this message translates to:
  /// **'Send test notification'**
  String get notifSendTest;

  /// No description provided for @notifTestSent.
  ///
  /// In en, this message translates to:
  /// **'Test notification requested.'**
  String get notifTestSent;

  /// No description provided for @languageScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageScreenTitle;

  /// No description provided for @languageScreenSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select your preferred display language. Changes apply immediately.'**
  String get languageScreenSubtitle;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageAmharic.
  ///
  /// In en, this message translates to:
  /// **'አማርኛ'**
  String get languageAmharic;

  /// No description provided for @languageOromo.
  ///
  /// In en, this message translates to:
  /// **'Afaan Oromoo'**
  String get languageOromo;

  /// No description provided for @languageEnglishSub.
  ///
  /// In en, this message translates to:
  /// **'English (Default)'**
  String get languageEnglishSub;

  /// No description provided for @languageAmharicSub.
  ///
  /// In en, this message translates to:
  /// **'Amharic (Ethiopia)'**
  String get languageAmharicSub;

  /// No description provided for @languageOromoSub.
  ///
  /// In en, this message translates to:
  /// **'Afaan Oromoo (Oromia)'**
  String get languageOromoSub;

  /// No description provided for @languageSelectedFeedback.
  ///
  /// In en, this message translates to:
  /// **'Language switched to {language}'**
  String languageSelectedFeedback(String language);

  /// No description provided for @helpCenterTitle.
  ///
  /// In en, this message translates to:
  /// **'Help Center'**
  String get helpCenterTitle;

  /// No description provided for @helpCenterIntroBanner.
  ///
  /// In en, this message translates to:
  /// **'Practical guides for farmers using AGRI-BOT sensors, robot controls, and offline mode.'**
  String get helpCenterIntroBanner;

  /// No description provided for @helpSecATitle.
  ///
  /// In en, this message translates to:
  /// **'A. Introduction to AGRI-BOT'**
  String get helpSecATitle;

  /// No description provided for @helpSecABody.
  ///
  /// In en, this message translates to:
  /// **'AGRI-BOT is an agricultural monitoring and robotics system built to help farmers track soil and weather conditions in real time and operate field robots safely. Sensor nodes in your field send readings through LoRa and the backend server directly to your phone.'**
  String get helpSecABody;

  /// No description provided for @helpSecBTitle.
  ///
  /// In en, this message translates to:
  /// **'B. Connecting the Agricultural Robot'**
  String get helpSecBTitle;

  /// No description provided for @helpSecBBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your farmer account, tap the + button on My Field, and register your robot or soil node using its unique Device ID (for example, robot-001 or node-001). Once registered, the device appears on your dashboard with an online status indicator.'**
  String get helpSecBBody;

  /// No description provided for @helpSecCTitle.
  ///
  /// In en, this message translates to:
  /// **'C. Understanding the Dashboard'**
  String get helpSecCTitle;

  /// No description provided for @helpSecCBody.
  ///
  /// In en, this message translates to:
  /// **'The dashboard shows active devices, the latest alert summary, and sensor cards for each soil node. Green dots indicate healthy values, yellow indicates a warning range, and red means critical attention is needed. Tap any sensor tile to open historical charts.'**
  String get helpSecCBody;

  /// No description provided for @helpSecDTitle.
  ///
  /// In en, this message translates to:
  /// **'D. Soil Moisture'**
  String get helpSecDTitle;

  /// No description provided for @helpSecDBody.
  ///
  /// In en, this message translates to:
  /// **'Soil moisture (%) measures water available in the root zone. Readings below 25% trigger a critical alert because crops may experience drought stress. Check moisture trends over 24 hours or 7 days before scheduling irrigation.'**
  String get helpSecDBody;

  /// No description provided for @helpSecETitle.
  ///
  /// In en, this message translates to:
  /// **'E. Temperature and Humidity'**
  String get helpSecETitle;

  /// No description provided for @helpSecEBody.
  ///
  /// In en, this message translates to:
  /// **'Temperature (°C) and air humidity (%) help you understand heat stress and evaporation rates. High temperatures above 35 °C increase crop water loss, while very high humidity can raise fungal disease risk.'**
  String get helpSecEBody;

  /// No description provided for @helpSecFTitle.
  ///
  /// In en, this message translates to:
  /// **'F. Soil Nutrients (NPK & pH)'**
  String get helpSecFTitle;

  /// No description provided for @helpSecFBody.
  ///
  /// In en, this message translates to:
  /// **'Where supported by your sensor node, Nitrogen (N), Phosphorus (P), and Potassium (K) are shown in mg/kg, alongside Soil pH (0–14). Most crops grow best when soil pH stays between 5.5 and 7.5. Balanced NPK supports leaf growth, roots, and yield.'**
  String get helpSecFBody;

  /// No description provided for @helpSecGTitle.
  ///
  /// In en, this message translates to:
  /// **'G. Robot Control & Emergency Stop'**
  String get helpSecGTitle;

  /// No description provided for @helpSecGBody.
  ///
  /// In en, this message translates to:
  /// **'Open Control robot from the dashboard to start or stop autonomous tasks, switch between Auto and Manual modes, or send the robot to GPS coordinates. Controls are locked whenever the robot is offline or stale (>60s). IMPORTANT: The Hold 1s Emergency Stop button is a safety aid—always use the physical hardware emergency stop switch on the robot for immediate hazards. Software instructions never replace physical safety stops.'**
  String get helpSecGBody;

  /// No description provided for @helpSecHTitle.
  ///
  /// In en, this message translates to:
  /// **'H. Alerts & Rules'**
  String get helpSecHTitle;

  /// No description provided for @helpSecHBody.
  ///
  /// In en, this message translates to:
  /// **'AGRI-BOT alerts you when soil moisture drops too low, pH leaves the safe range, battery is low, or a robot error occurs. Open Alerts to acknowledge warnings or create custom threshold rules in the Rules tab.'**
  String get helpSecHBody;

  /// No description provided for @helpSecITitle.
  ///
  /// In en, this message translates to:
  /// **'I. Offline Operation & Cached Data'**
  String get helpSecITitle;

  /// No description provided for @helpSecIBody.
  ///
  /// In en, this message translates to:
  /// **'When internet connectivity is lost in the field, AGRI-BOT automatically displays the last valid sensor readings saved on your phone along with the last update timestamp and an offline banner. IMPORTANT: Cached readings may be outdated and never prove the robot is currently online. Robot commands cannot be sent offline and are never queued automatically.'**
  String get helpSecIBody;

  /// No description provided for @helpSecJTitle.
  ///
  /// In en, this message translates to:
  /// **'J. Language Selection'**
  String get helpSecJTitle;

  /// No description provided for @helpSecJBody.
  ///
  /// In en, this message translates to:
  /// **'Open Settings → Language to switch between English, አማርኛ (Amharic), and Afaan Oromoo at any time. All screens update immediately and your choice stays saved even after restarting your phone or logging out.'**
  String get helpSecJBody;

  /// No description provided for @helpSecKTitle.
  ///
  /// In en, this message translates to:
  /// **'K. Troubleshooting'**
  String get helpSecKTitle;

  /// No description provided for @helpSecKBody.
  ///
  /// In en, this message translates to:
  /// **'• Robot not connecting: Verify power, LoRa gateway range, and that status is less than 60s old.\n• Internet unavailable: Check mobile data or Wi-Fi; cached readings remain visible until connection returns.\n• Sensor readings unavailable: Pull down to refresh once online, or inspect the node battery voltage.\n• Battery low (<3.5 V / <20%): Recharge the node or robot battery before starting field tasks.\n• Login problems: Check your email, password, and Server URL in the login screen.\n• Backend connection failure: Tap Server URL and press Test to confirm the backend address is reachable.'**
  String get helpSecKBody;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['am', 'en', 'om'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'am':
      return AppLocalizationsAm();
    case 'en':
      return AppLocalizationsEn();
    case 'om':
      return AppLocalizationsOm();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
