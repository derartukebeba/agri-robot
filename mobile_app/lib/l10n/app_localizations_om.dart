// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Oromo (`om`).
class AppLocalizationsOm extends AppLocalizations {
  AppLocalizationsOm([String locale = 'om']) : super(locale);

  @override
  String get appTitle => 'AGRI-BOT';

  @override
  String get appSubtitle => 'Robotii Qonnaa Faayidaa Hedduu';

  @override
  String get navDashboard => 'Gabatee Odeeffannoo';

  @override
  String get navAlerts => 'Akeekkachiisota';

  @override
  String get navSettings => 'Qindaa\'ina';

  @override
  String get navHelpCenter => 'Giddugala Gargaarsaa';

  @override
  String get navLanguage => 'Afaan';

  @override
  String get commonSave => 'Olkaa\'i';

  @override
  String get commonCancel => 'Haqi';

  @override
  String get commonRetry => 'Irra Deebi\'i';

  @override
  String get commonDelete => 'Balleessi';

  @override
  String get commonUndo => 'Deebisi';

  @override
  String get commonAllow => 'Eeyyami';

  @override
  String get commonNotNow => 'Amma Miti';

  @override
  String get commonView => 'Ilaali';

  @override
  String get commonOk => 'Tole';

  @override
  String get commonLoading => 'Fe\'amaa jira...';

  @override
  String get commonUnknown => 'Kan hin beekamne';

  @override
  String get commonNone => 'Homaa';

  @override
  String get commonOnline => 'Interneetiin Jira';

  @override
  String get commonOffline => 'Interneetii Malee';

  @override
  String get commonLive => 'Kallattii';

  @override
  String get commonCached => 'Kuufame';

  @override
  String get commonReconnecting => 'Irra deebi\'ee walqabsiisaa jira...';

  @override
  String get commonConnect => 'Walqabsiisi';

  @override
  String get commonDisconnect => 'Addaan Kuti';

  @override
  String get authSignIn => 'Seeni';

  @override
  String get authCreateAccount => 'Herrega Uumi';

  @override
  String get authAlreadyHaveAccount => 'Herrega duraan qabduu? Seeni';

  @override
  String get authNameLabel => 'Maqaa';

  @override
  String get authEmailLabel => 'Imeelii';

  @override
  String get authPasswordLabel => 'Jecha Iccitii';

  @override
  String get authConfirmPasswordLabel => 'Jecha iccitii mirkaneessi';

  @override
  String get authValEnterName => 'Maaloo maqaa keessan galchaa';

  @override
  String get authValEnterEmail => 'Maaloo imeelii keessan galchaa';

  @override
  String get authValValidEmail => 'Teessoo imeelii sirrii galchaa';

  @override
  String get authValPasswordLength =>
      'Jechi iccitii yoo xiqqaate arfii 6 qabaachuu qaba';

  @override
  String get authValConfirmPassword =>
      'Maaloo jecha iccitii keessan mirkaneessaa';

  @override
  String get authValPasswordsMismatch => 'Jechoonni iccitii wal hin siman';

  @override
  String get authLogout => 'Ba\'i';

  @override
  String get authLogoutConfirmTitle => 'Ba\'i';

  @override
  String get authLogoutConfirmMessage => 'Dhuguma ba\'uu barbaadduu?';

  @override
  String serverUrlButton(String url) {
    return 'Sarvarii: $url';
  }

  @override
  String get serverUrlTitle => 'Teessoo Sarvarii';

  @override
  String get serverUrlLabel => 'URL Baakkeendii';

  @override
  String get serverUrlInvalid =>
      'URL sirrii galchaa (fakkeenyaaf http://192.168.14.190:8000)';

  @override
  String get serverTest => 'Yaali';

  @override
  String get serverTesting => 'Yaalamaa jira...';

  @override
  String get serverConnected => 'Sarvarii waliin walqabateera!';

  @override
  String get serverUnexpectedResponse => 'Deebiin hin eegamne argameera.';

  @override
  String get dashboardTitle => 'Gabatee Odeeffannoo';

  @override
  String dashboardActiveDevicesCount(int online, int total) {
    return '$online / $total interneetii irra';
  }

  @override
  String get dashboardActiveDevices => 'Meeshaalee hojii irra jiran';

  @override
  String get dashboardLatestAlert => 'Akeekkachiisa dhumaa';

  @override
  String get dashboardNoRecentAlerts => 'Akeekkachiisni dhihoo hin jiru';

  @override
  String get dashboardNoDevicesTitle => 'Meeshaan ammaaf hin jiru';

  @override
  String get dashboardNoDevicesSubtitle =>
      'Maasii keessan hordofuuf seensarii biyyee yookaan robotii qonnaa dabalaa.';

  @override
  String get dashboardAddDevice => 'Meeshaa dabali';

  @override
  String get dashboardLoadDevicesError =>
      'Meeshaalee maasii fe\'uun hin danda\'amne.';

  @override
  String get dashboardLoadSensorsError =>
      'Dubbisa seensarii fe\'uun hin danda\'amne.';

  @override
  String get dashboardControlRobot => 'Roboticha to\'adhu';

  @override
  String dashboardRobotStatusLine(String status, String kind) {
    return 'Haala: $status ($kind)';
  }

  @override
  String get dashboardMenuTooltip => 'Baafata';

  @override
  String get offlineBannerMessage =>
      'Interneetiin hin jiru. Odeeffannoon dhumaa agarsiifamaa jira.';

  @override
  String get offlineCachedBadge => 'Odeeffannoo kuufame';

  @override
  String offlineLastUpdatedLabel(String time) {
    return 'Yeroo dhumaa kan haaromfame: $time';
  }

  @override
  String get offlineNoCachedData =>
      'Odeeffannoon kuufame ammaaf hin jiru. Odeeffannoo argachuuf interneetii walqabsiisaa.';

  @override
  String get offlineRobotControlWarning =>
      'Interneetiin addaan citeera. Odeeffannoon kuufame robotichi amma hojii irra jiraachuu isaa hin mirkaneessu.';

  @override
  String liveConnectionLabel(String state) {
    return 'Walqunnamtii kallattii: $state';
  }

  @override
  String liveLastMessage(String time) {
    return 'Ergaa dhumaa: $time';
  }

  @override
  String get liveLastMessageNone => 'Ergaa dhumaa: Ammaaf hin jiru';

  @override
  String get liveReconnectNow => 'Amma walqabsiisi';

  @override
  String get timeNotUpdatedYet => 'Ammaaf hin haaromfamne';

  @override
  String get timeUpdatedJustNow => 'Amma haaromfame';

  @override
  String timeUpdatedSecondsAgo(int seconds) {
    return 'Sekondii $seconds dura haaromfame';
  }

  @override
  String timeUpdatedMinutesAgo(int minutes) {
    return 'Daqiiqaa $minutes dura haaromfame';
  }

  @override
  String timeUpdatedHoursAgo(int hours) {
    return 'Sa\'aatii $hours dura haaromfame';
  }

  @override
  String timeUpdatedDaysAgo(int days) {
    return 'Guyyaa $days dura haaromfame';
  }

  @override
  String get timeNeverSeen => 'Takkaa hin mul\'anne';

  @override
  String get timeLastSeenJustNow => 'Dhumaa amma mul\'ate';

  @override
  String timeLastSeenMinutesAgo(int minutes) {
    return 'Daqiiqaa $minutes dura mul\'ate';
  }

  @override
  String timeLastSeenHoursAgo(int hours) {
    return 'Sa\'aatii $hours dura mul\'ate';
  }

  @override
  String timeLastSeenDate(String date) {
    return 'Dhumaa kan mul\'ate $date';
  }

  @override
  String get dayToday => 'Har\'a';

  @override
  String get dayYesterday => 'Kaleessa';

  @override
  String get sensorSoilMoisture => 'Jiidhina Biyyee';

  @override
  String get sensorMoistureShort => 'Jiidhina Biyyee';

  @override
  String get sensorSoilPh => 'pH Biyyee';

  @override
  String get sensorPhShort => 'pH';

  @override
  String get sensorTemperature => 'Ho\'a';

  @override
  String get sensorSoilTemperature => 'Ho\'a Biyyee';

  @override
  String get sensorAirTemperature => 'Ho\'a Qilleensaa';

  @override
  String get sensorHumidity => 'Jiidhina Qilleensaa';

  @override
  String get sensorNitrogen => 'Naayitiroojiinii (N)';

  @override
  String get sensorPhosphorus => 'Foosfarasii (P)';

  @override
  String get sensorPotassium => 'Pootaasiyeemii (K)';

  @override
  String get sensorNpkShort => 'NPK';

  @override
  String get sensorBattery => 'Baattirii';

  @override
  String get deviceAddTitle => 'Meeshaa dabali';

  @override
  String get deviceIdLabel => 'Eenyummeessaa Meeshaa (ID)';

  @override
  String get deviceNameLabel => 'Maqaa';

  @override
  String get deviceKindLabel => 'Gosa';

  @override
  String get deviceKindSoilNode => 'Seensarii Biyyee';

  @override
  String get deviceKindRover => 'Roovarii';

  @override
  String get deviceKindRobot => 'Robotii';

  @override
  String get deviceFieldNameLabel => 'Maqaa maasii (filannoo)';

  @override
  String get deviceAddedMessage => 'Meeshaan dabalameera';

  @override
  String get deviceValEnterId => 'Maaloo eenyummeessaa meeshaa galchaa';

  @override
  String get deviceValIdInvalid =>
      'Eenyummeessaan meeshaa iddoo duwwaa yookaan \"/\" qabaachuu hin qabu';

  @override
  String get deviceValEnterName => 'Maaloo maqaa meeshaa galchaa';

  @override
  String get detailNoData => 'Yeroo kanaaf odeeffannoon hin jiru';

  @override
  String get detailLoadChartError =>
      'Odeeffannoo chaartii fe\'uun hin danda\'amne.';

  @override
  String get detailLoadNpkError =>
      'Odeeffannoo chaartii NPK fe\'uun hin danda\'amne.';

  @override
  String get detailStatMin => 'Xiqqaa';

  @override
  String get detailStatAvg => 'Giddugaleessa';

  @override
  String get detailStatMax => 'Guddaa';

  @override
  String get robotStatusTitle => 'Haala Robotii';

  @override
  String get robotOperatingMode => 'Haala hojii';

  @override
  String get robotModeIdle => 'Boqonnaa irra';

  @override
  String get robotModeAuto => 'Ofumaan';

  @override
  String get robotModeManual => 'Harkaan';

  @override
  String get robotModeReturning => 'Deebi\'aa jira';

  @override
  String get robotModeError => 'Dogoggora';

  @override
  String get robotModeUnknown => 'Kan hin beekamne';

  @override
  String get robotStart => 'Roboticha Jalqabi';

  @override
  String get robotStartShort => 'Jalqabi';

  @override
  String get robotStop => 'Roboticha Dhaabi';

  @override
  String get robotStopShort => 'Dhaabi';

  @override
  String get robotEmergencyHold => 'DHAABBII TASAAFI SEKONDII 1 QABAA';

  @override
  String get robotEmergencySending => 'DHAABBII TASAA ERGAA JIRA...';

  @override
  String robotTaskLabel(String task) {
    return 'Hojii: $task';
  }

  @override
  String robotCoordinatesLabel(String coords) {
    return 'Teessoo (GPS): $coords';
  }

  @override
  String get robotOfflineTitle => 'Robotiin interneetii irra hin jiru';

  @override
  String get robotOfflineReasonDisconnected =>
      'Robotiin amma interneetii irra hin jiru. Hanga walqabatutti to\'annoon cufameera.';

  @override
  String get robotOfflineReasonStale =>
      'Haalli sekondii 60 ol tureera. Nageenyaaf jecha robotichi akka cufameetti fudhatameera.';

  @override
  String get robotOfflineCommandBlocked =>
      'Robotiin interneetii irra hin jiru. Ajajni hin ergamne.';

  @override
  String get robotCommandSendError => 'Ajaja erguun hin danda\'amne.';

  @override
  String get robotLoadStatusError => 'Haala robotii fe\'uun hin danda\'amne.';

  @override
  String get robotLoadHistoryError => 'Seenaa ajajaa fe\'uun hin danda\'amne.';

  @override
  String robotSwitchModeTitle(String mode) {
    return 'Gara haala ${mode}tti jijjiiruu?';
  }

  @override
  String robotSwitchModeMessage(String fromMode, String toMode) {
    return 'Robotiin haala $fromMode irraa gara ${toMode}tti jijjiirama.';
  }

  @override
  String get robotSwitchModeConfirm => 'Haala jijjiiri';

  @override
  String get robotStartConfirmTitle => 'Roboticha jalqabuu?';

  @override
  String robotStartConfirmMessage(String name) {
    return '$name irratti hojii ofumaan jalqabi.';
  }

  @override
  String get robotStopConfirmTitle => 'Roboticha dhaabuu?';

  @override
  String robotStopConfirmMessage(String name) {
    return '$name dhaabiitii hojii ammaa addaan kuti.';
  }

  @override
  String get robotGoToTitle => 'Gara bakkaatti ergi';

  @override
  String get robotLatitude => 'Laatiitiyuudii';

  @override
  String get robotLongitude => 'Loongiitiyuudii';

  @override
  String get robotEnterLatitude => 'Laatiitiyuudii galchi';

  @override
  String get robotEnterLongitude => 'Loongiitiyuudii galchi';

  @override
  String get robotLatRange => '-90 hanga 90 gidduu ta\'uu qaba';

  @override
  String get robotLonRange => '-180 hanga 180 gidduu ta\'uu qaba';

  @override
  String get robotSendHere => 'Roboticha as ergi';

  @override
  String get robotSendConfirmTitle => 'Roboticha as erguu?';

  @override
  String robotSendConfirmMessage(String name, String lat, String lon) {
    return '$name gara ($lat, $lon)tti qajeelchi.';
  }

  @override
  String get robotSendConfirm => 'Ergi';

  @override
  String get robotCommandHistory => 'Seenaa Ajajaa';

  @override
  String get robotNoCommands => 'Ajajni ammaaf ergame hin jiru';

  @override
  String get robotManualDrive => 'Ooffii harkaa';

  @override
  String get robotForward => 'Fuuldura';

  @override
  String get robotLeft => 'Bitaa';

  @override
  String get robotRight => 'Mirga';

  @override
  String get robotBack => 'Duuba';

  @override
  String get robotDidNotRespond => 'Robotiin deebii hin kennine';

  @override
  String get cmdStatusSent => 'Ergame';

  @override
  String get cmdStatusAccepted => 'Fudhatame';

  @override
  String get cmdStatusDone => 'Xumurame';

  @override
  String get cmdStatusFailed => 'Kufeera';

  @override
  String get cmdStatusTimeout => 'Yeroon darbe';

  @override
  String get cmdStatusUnknown => 'Kan hin beekamne';

  @override
  String get cmdActionStart => 'Jalqabi';

  @override
  String get cmdActionStop => 'Dhaabi';

  @override
  String get cmdActionEmergencyStop => 'Dhaabbii tasaa';

  @override
  String get cmdActionSetMode => 'Jijjiirama haalaa';

  @override
  String get cmdActionGoto => 'Gara bakka deemuu';

  @override
  String cmdOutcomeAccepted(String action) {
    return 'Ajajni $action fudhatameera';
  }

  @override
  String cmdOutcomeDone(String action) {
    return 'Ajajni $action xumurameera';
  }

  @override
  String cmdOutcomeFailed(String action) {
    return 'Ajajni $action kufeera';
  }

  @override
  String cmdOutcomeSent(String action) {
    return 'Ajajni $action ergameera';
  }

  @override
  String get alertsTitle => 'Akeekkachiisota';

  @override
  String get alertsTabAlerts => 'Akeekkachiisota';

  @override
  String get alertsTabRules => 'Seerota';

  @override
  String get alertsEmptyTitle =>
      'Akeekkachiisni hin jiru. Maasiin keessan fayyaa fakkaata.';

  @override
  String get alertsLoadError => 'Akeekkachiisota fe\'uun hin danda\'amne.';

  @override
  String get alertsAcknowledge => 'Hubadheera';

  @override
  String get alertsAckError => 'Akeekkachiisa mirkaneessuun hin danda\'amne.';

  @override
  String alertsValueLabel(String value) {
    return 'Gatii $value';
  }

  @override
  String get alertsRulesEmptyTitle => 'Seerri akeekkachiisaa ammaaf hin jiru';

  @override
  String get alertsRulesEmptySubtitle =>
      'Yeroo dubbisni seensarii daangaa darbu beeksisa argachuuf seera uumaa.';

  @override
  String get alertsAddRule => 'Seera dabali';

  @override
  String get alertsLoadRulesError =>
      'Seerota akeekkachiisaa fe\'uun hin danda\'amne.';

  @override
  String get alertsDeleteRuleTitle => 'Seera haquu?';

  @override
  String alertsDeleteRuleMessage(String rule) {
    return '\"$rule\" haquu?';
  }

  @override
  String get alertsRuleDeleted => 'Seerri haqameera';

  @override
  String get alertsRuleDeleteError => 'Seera haquun hin danda\'amne.';

  @override
  String get alertsRuleUpdateError => 'Seera haaromsuun hin danda\'amne.';

  @override
  String get alertsEditRuleTitle => 'Seera akeekkachiisaa gulaali';

  @override
  String get alertsNewRuleTitle => 'Seera akeekkachiisaa haaraa';

  @override
  String get alertsPresetLowMoisture => 'Jiidhina gadi aanaa (<25)';

  @override
  String get alertsPresetPhRange => 'pH daangaa ala';

  @override
  String get alertsPresetLowBattery => 'Baattirii gadi aanaa (<3.5)';

  @override
  String get alertsDeviceLabel => 'Meeshaa';

  @override
  String get alertsSelectDevice => 'Meeshaa filadhu';

  @override
  String get alertsMetricLabel => 'Safartuu';

  @override
  String get alertsConditionLabel => 'Haala';

  @override
  String get alertsConditionBelow => 'Gadi (<)';

  @override
  String get alertsConditionAbove => 'Ol (>)';

  @override
  String get alertsThresholdLabel => 'Daangaa';

  @override
  String get alertsEnterThreshold => 'Daangaa galchi';

  @override
  String get alertsValidNumber => 'Lakkoofsa sirrii galchi';

  @override
  String alertsRangeError(String min, String max) {
    return '$min fi $max gidduu ta\'uu qaba';
  }

  @override
  String get alertsDuplicateRule =>
      'Seerri meeshaa, safartuu fi haala kanaaf duraan jira.';

  @override
  String get alertsRuleUpdated => 'Seerri haaromfameera';

  @override
  String get alertsRuleAdded => 'Seerri akeekkachiisaa dabalameera';

  @override
  String get alertsUpdateRule => 'Seera haaromsi';

  @override
  String get alertsSaveRule => 'Seera olkaa\'i';

  @override
  String alertsRulePreview(
      String metric, String direction, String value, String device) {
    return '$device irratti $metric $value $direction yoo ta\'e na beeksisi.';
  }

  @override
  String get alertsDirectionBelow => 'gadi';

  @override
  String get alertsDirectionAbove => 'ol';

  @override
  String get pushEnableTitle => 'Akeekkachiisota bani';

  @override
  String get pushEnableBody =>
      'Yeroo jiidhinni biyyee gadi bu\'u yookaan robotiin xiyyeeffannoo barbaadu beeksisa argadhaa.';

  @override
  String get settingsTitle => 'Qindaa\'ina';

  @override
  String get settingsNotificationsTitle => 'Beeksisoota';

  @override
  String get settingsNotificationsActive =>
      'Beeksisni kallattii hojii irra jira';

  @override
  String get settingsNotificationsSubtitle =>
      'Akeekkachiisota, taateewwan robotii, sa\'aatii callisaa';

  @override
  String get settingsAlertRulesTitle => 'Seerota akeekkachiisaa';

  @override
  String get settingsAlertRulesSubtitle => 'Daangaa safartuu to\'adhaa';

  @override
  String get settingsLanguageTitle => 'Afaan';

  @override
  String get settingsLanguageSubtitle =>
      'English, አማርኛ yookaan Afaan Oromoo filadhaa';

  @override
  String get settingsHelpCenterTitle => 'Giddugala Gargaarsaa';

  @override
  String get settingsHelpCenterSubtitle =>
      'Qajeelfama seensarii, to\'annoo robotii fi haala interneetii malee';

  @override
  String get notifSettingsTitle => 'Qindaa\'ina beeksisaa';

  @override
  String get notifSettingsLoadError =>
      'Qindaa\'ina beeksisaa fe\'uun hin danda\'amne.';

  @override
  String get notifSettingsUpdateError =>
      'Qindaa\'ina beeksisaa haaromsuun hin danda\'amne.';

  @override
  String get notifPermissionStatus => 'Haala eeyyamaa';

  @override
  String get notifPermissionAllowed => 'Eeyyamameera';

  @override
  String get notifPermissionDenied => 'Dhoorkameera';

  @override
  String get notifPermissionUnknown => 'Ammaaf hin gaafatamne';

  @override
  String get notifDeviceRegistered => 'Meeshaan galmaa\'eera';

  @override
  String get notifOpenSystemSettings => 'Qindaa\'ina sirnaa bani';

  @override
  String get notifEnableButton => 'Beeksisoota bani';

  @override
  String get notifSoilCropTitle => 'Akeekkachiisota biyyee fi midhaanii';

  @override
  String get notifSoilCropSubtitle =>
      'Akeekkachiisa daangaa jiidhinaa, pH, ho\'aa fi baattirii.';

  @override
  String get notifRobotEventsTitle => 'Taateewwan robotii';

  @override
  String get notifRobotEventsSubtitle =>
      'Akeekkachiisa interneetii malee, hojii xumuramee fi dogoggora robotii.';

  @override
  String get notifQuietHoursTitle => 'Sa\'aatii callisaa';

  @override
  String get notifQuietHoursSubtitle =>
      'Halkan beeksisoota idilee callisiisi. Dogoggorri robotii cimaan garuu ni darbu.';

  @override
  String get notifStartTime => 'Sa\'aatii jalqabaa';

  @override
  String get notifEndTime => 'Sa\'aatii dhumaa';

  @override
  String get notifSendTest => 'Beeksisa yaalii ergi';

  @override
  String get notifTestSent => 'Beeksisni yaalii gaafatameera.';

  @override
  String get languageScreenTitle => 'Afaan';

  @override
  String get languageScreenSubtitle =>
      'Afaan ittiin fayyadamuu barbaaddan filadhaa. Jijjiiramni battalumatti hojii irra oola.';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageAmharic => 'አማርኛ';

  @override
  String get languageOromo => 'Afaan Oromoo';

  @override
  String get languageEnglishSub => 'Ingiliffa (Durtii)';

  @override
  String get languageAmharicSub => 'Amaariffa (Itoophiyaa)';

  @override
  String get languageOromoSub => 'Afaan Oromoo (Oromiyaa)';

  @override
  String languageSelectedFeedback(String language) {
    return 'Afaan gara ${language}tti jijjiirameera';
  }

  @override
  String get helpCenterTitle => 'Giddugala Gargaarsaa';

  @override
  String get helpCenterIntroBanner =>
      'Qajeelfama salphaa qonnaan bultootaaf seensarii AGRI-BOT, to\'annoo robotii fi haala interneetii malee irratti qophaa\'e.';

  @override
  String get helpSecATitle => 'A. Seensa AGRI-BOT';

  @override
  String get helpSecABody =>
      'AGRI-BOT sirna hordoffii qonnaa fi robotiksii qonnaan bultoonni haala biyyee fi qilleensaa kallattiin akka hordofan akkasumas robotii maasii nageenyaan akka hojjechiisan gargaaruudha. Seensaroonni maasii keessan jiran odeeffannoo karaa LoRa fi sarvariitiin gara bilbila keessanii ergu.';

  @override
  String get helpSecBTitle => 'B. Robotii Qonnaa Walqabsiisuu';

  @override
  String get helpSecBBody =>
      'Herrega qonnaan bulaa keessaniin seenaa, Gabatee Odeeffannoo irratti mallattoo + tuqaa, akkasumas eenyummeessaa addaa (Device ID, fakkeenyaaf robot-001 yookaan node-001) fayyadamuun robotii yookaan seensarii biyyee galmeessaa. Erga galmaa\'ee booda meeshaan sun mallattoo haala interneetii waliin ni mul\'ata.';

  @override
  String get helpSecCTitle => 'C. Gabatee Odeeffannoo Hubachuu';

  @override
  String get helpSecCBody =>
      'Gabateen odeeffannoo meeshaalee hojii irra jiran, akeekkachiisa dhumaa fi kaardii seensarii agarsiisa. Tuqaan magariisni haala gaarii, keelloon akeekkachiisa, diimaan ammoo xiyyeeffannoo hatattamaa agarsiisa. Chaartii seenaa ilaaluuf kaardii seensarii kamiyyuu tuqaa.';

  @override
  String get helpSecDTitle => 'D. Jiidhina Biyyee';

  @override
  String get helpSecDBody =>
      'Jiidhinni biyyee (%) hanga bishaanii naannoo hidda biqiltootaatti argamu safara. Dubbisni %25 gadi yoo ta\'e midhaan gogiinsaan akka hin miidhamneef akeekkachiisni cimaan ni dhufa. Jallisii jalqabuu dura haala sa\'aatii 24 yookaan guyyaa 7 ilaalaa.';

  @override
  String get helpSecETitle => 'E. Ho\'a fi Jiidhina Qilleensaa';

  @override
  String get helpSecEBody =>
      'Ho\'i (°C) fi jiidhinni qilleensaa (%) dhiibbaa ho\'aa fi hurka bishaanii hubachuuf gargaaru. Ho\'i 35 °C olii bishaan biqiltootaa dabala; jiidhinni qilleensaa baay\'ee olka\'aan ammoo carraa dhukkuba faangasii dabaluu danda\'a.';

  @override
  String get helpSecFTitle => 'F. Soorata Biyyee (NPK fi pH)';

  @override
  String get helpSecFBody =>
      'Bakka seensariin deeggarutti Naayitiroojiiniin (N), Foosfarasiin (P) fi Pootaasiyeemiin (K) mg/kg tiin, pH biyyee (0–14) waliin mul\'atu. Midhaan baay\'een yeroo pH biyyee 5.5 fi 7.5 gidduu jiru gaarii guddatu. NPK madaalawaan baala, hidda fi oomisha deeggara.';

  @override
  String get helpSecGTitle => 'G. To\'annoo Robotii fi Dhaabbii Tasaa';

  @override
  String get helpSecGBody =>
      'Hojii ofumaan jalqabuu yookaan dhaabuuf, haala Auto fi Manual gidduutti jijjiiruuf, yookaan roboticha gara GPS teessoo erguuf \'Roboticha to\'adhu\' banaa. Yeroo robotiin interneetii irra hin jirre yookaan odeeffannoon sekondii 60 ol ture to\'annoon ni cufama. BARBAACHISAA: Qabduun Dhaabbii Tasaa sekondii 1 gargaarsa nageenyaati; balaa hatattamaaf yeroo hunda furtuu dhaabbii qaamaa roboticha irra jiru fayyadamaa. Qajeelfamni sooftiweerii dhaabbii qaamaa bakka hin bu\'u.';

  @override
  String get helpSecHTitle => 'H. Akeekkachiisota fi Seerota';

  @override
  String get helpSecHBody =>
      'Yeroo jiidhinni biyyee gadi bu\'u, pH daangaa nagaa keessaa ba\'u, baattiriin gadi bu\'u yookaan dogoggorri robotii uumamu AGRI-BOT isin beeksisa. Akeekkachiisota mirkaneessuuf yookaan seerota dhuunfaa uumuuf Akeekkachiisota banaa.';

  @override
  String get helpSecITitle => 'I. Hojii Interneetii Malee fi Kuusaa';

  @override
  String get helpSecIBody =>
      'Yeroo maasii keessatti interneetiin addaan citu, AGRI-BOT dubbisa seensarii sirrii dhumaa bilbila keessan irratti kuufame yeroo haaromsaa dhumaa fi mallattoo interneetii malee waliin agarsiisa. BARBAACHISAA: Odeeffannoon kuufame kan durii ta\'uu danda\'a akkasumas robotichi amma interneetii irra jiraachuu isaa hin mirkaneessu. Interneetii malee ajajni robotii hin ergamu akkasumas ofumaan hin kuufamu.';

  @override
  String get helpSecJTitle => 'J. Filannoo Afaanii';

  @override
  String get helpSecJBody =>
      'Yeroo kamiyyuu English, አማርኛ (Amaariffa) fi Afaan Oromoo gidduutti jijjiiruuf Qindaa\'ina → Afaan banaa. Fuulonni hundi battalumatti haaromfamu; filannoon keessan bilbila erga cufamee banamee yookaan baatanii deebitanii boodas ni tura.';

  @override
  String get helpSecKTitle => 'K. Furmaata Rakkoolee';

  @override
  String get helpSecKBody =>
      '• Robotiin hin walqabanne: Humna ibsaa, fageenya LoRa fi haalli sekondii 60 gadi ta\'uu mirkaneessaa.\n• Interneetiin hin jiru: Daataa moobaayilaa yookaan Wi-Fi ilaalaa; hanga walqabatutti odeeffannoon kuufame ni mul\'ata.\n• Dubbisni seensarii hin argamne: Yeroo interneetiin jiru gadi harkisaatii haaromsaa, yookaan baattirii seensarii ilaalaa.\n• Baattiriin gadi aanaadha (<3.5 V / <20%): Hojii maasii jalqabuu dura baattirii guutaa.\n• Rakkina seenumsaa: Imeelii, jecha iccitii fi Teessoo Sarvarii mirkaneessaa.\n• Walqunnamtiin baakkeendii kufeera: Teessoo Sarvarii tuqaa \'Yaali\' cuqaasuun sarvariin argamuu isaa mirkaneessaa.';
}
