// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Amharic (`am`).
class AppLocalizationsAm extends AppLocalizations {
  AppLocalizationsAm([String locale = 'am']) : super(locale);

  @override
  String get appTitle => 'AGRI-BOT';

  @override
  String get appSubtitle => 'ሁለገብ የግብርና ሮቦት';

  @override
  String get navDashboard => 'ማሳዬ';

  @override
  String get navAlerts => 'ማስጠንቀቂያዎች';

  @override
  String get navSettings => 'ቅንብሮች';

  @override
  String get navHelpCenter => 'የእርዳታ ማዕከል';

  @override
  String get navLanguage => 'ቋንቋ';

  @override
  String get commonSave => 'አስቀምጥ';

  @override
  String get commonCancel => 'ሰርዝ';

  @override
  String get commonRetry => 'እንደገና ሞክር';

  @override
  String get commonDelete => 'አጥፋ';

  @override
  String get commonUndo => 'መልስ';

  @override
  String get commonAllow => 'ፍቀድ';

  @override
  String get commonNotNow => 'አሁን አይደለም';

  @override
  String get commonView => 'እይ';

  @override
  String get commonOk => 'እሺ';

  @override
  String get commonLoading => 'በመጫን ላይ...';

  @override
  String get commonUnknown => 'ያልታወቀ';

  @override
  String get commonNone => 'ምንም';

  @override
  String get commonOnline => 'መስመር ላይ';

  @override
  String get commonOffline => 'ከመስመር ውጭ';

  @override
  String get commonLive => 'ቀጥታ';

  @override
  String get commonCached => 'የተቀመጠ';

  @override
  String get commonReconnecting => 'እንደገና በመገናኘት ላይ...';

  @override
  String get commonConnect => 'አገናኝ';

  @override
  String get commonDisconnect => 'አቋርጥ';

  @override
  String get authSignIn => 'ግባ';

  @override
  String get authCreateAccount => 'መለያ ፍጠር';

  @override
  String get authAlreadyHaveAccount => 'መለያ አለዎት? ይግቡ';

  @override
  String get authNameLabel => 'ስም';

  @override
  String get authEmailLabel => 'ኢሜይል';

  @override
  String get authPasswordLabel => 'የይለፍ ቃል';

  @override
  String get authConfirmPasswordLabel => 'የይለፍ ቃል ያረጋግጡ';

  @override
  String get authValEnterName => 'እባክዎ ስምዎን ያስገቡ';

  @override
  String get authValEnterEmail => 'እባክዎ ኢሜይልዎን ያስገቡ';

  @override
  String get authValValidEmail => 'ትክክለኛ የኢሜይል አድራሻ ያስገቡ';

  @override
  String get authValPasswordLength => 'የይለፍ ቃል ቢያንስ 6 ቁምፊዎች መሆን አለበት';

  @override
  String get authValConfirmPassword => 'እባክዎ የይለፍ ቃልዎን ያረጋግጡ';

  @override
  String get authValPasswordsMismatch => 'የይለፍ ቃሎች አይመሳሰሉም';

  @override
  String get authLogout => 'ውጣ';

  @override
  String get authLogoutConfirmTitle => 'ውጣ';

  @override
  String get authLogoutConfirmMessage => 'በእርግጥ መውጣት ይፈልጋሉ?';

  @override
  String serverUrlButton(String url) {
    return 'ሰርቨር: $url';
  }

  @override
  String get serverUrlTitle => 'የሰርቨር አድራሻ';

  @override
  String get serverUrlLabel => 'የባክኤንድ ዩአርኤል';

  @override
  String get serverUrlInvalid =>
      'ትክክለኛ ዩአርኤል ያስገቡ (ለምሳሌ http://192.168.14.190:8000)';

  @override
  String get serverTest => 'ሞክር';

  @override
  String get serverTesting => 'በመሞከር ላይ...';

  @override
  String get serverConnected => 'ከሰርቨሩ ጋር ተገናኝቷል!';

  @override
  String get serverUnexpectedResponse => 'ያልተጠበቀ ምላሽ ተገኝቷል።';

  @override
  String get dashboardTitle => 'ማሳዬ';

  @override
  String dashboardActiveDevicesCount(int online, int total) {
    return '$online / $total መስመር ላይ';
  }

  @override
  String get dashboardActiveDevices => 'ንቁ መሣሪያዎች';

  @override
  String get dashboardLatestAlert => 'የቅርብ ጊዜ ማስጠንቀቂያ';

  @override
  String get dashboardNoRecentAlerts => 'የቅርብ ጊዜ ማስጠንቀቂያ የለም';

  @override
  String get dashboardNoDevicesTitle => 'እስካሁን መሣሪያዎች የሉም';

  @override
  String get dashboardNoDevicesSubtitle =>
      'ማሳዎን መከታተል ለመጀመር የአፈር ሴንሰር ወይም የግብርና ሮቦት ያክሉ።';

  @override
  String get dashboardAddDevice => 'መሣሪያ አክል';

  @override
  String get dashboardLoadDevicesError => 'የማሳ መሣሪያዎችን መጫን አልተቻለም።';

  @override
  String get dashboardLoadSensorsError => 'የሴንሰር መረጃዎችን መጫን አልተቻለም።';

  @override
  String get dashboardControlRobot => 'ሮቦቱን ተቆጣጠር';

  @override
  String dashboardRobotStatusLine(String status, String kind) {
    return 'ሁኔታ: $status ($kind)';
  }

  @override
  String get dashboardMenuTooltip => 'ምናሌ';

  @override
  String get offlineBannerMessage =>
      'የኢንተርኔት ግንኙነት የለም። የመጨረሻው የተመዘገበ መረጃ እየታየ ነው።';

  @override
  String get offlineCachedBadge => 'የተቀመጠ መረጃ';

  @override
  String offlineLastUpdatedLabel(String time) {
    return 'መጨረሻ የተዘመነው: $time';
  }

  @override
  String get offlineNoCachedData =>
      'እስካሁን የተቀመጠ የሴንሰር መረጃ የለም። መረጃ ለማግኘት ከኢንተርኔት ጋር ይገናኙ።';

  @override
  String get offlineRobotControlWarning =>
      'ኢንተርኔት የለም። የተቀመጡ መረጃዎች ሮቦቱ አሁን መስመር ላይ መሆኑን አያረጋግጡም።';

  @override
  String liveConnectionLabel(String state) {
    return 'የቀጥታ ግንኙነት: $state';
  }

  @override
  String liveLastMessage(String time) {
    return 'የመጨረሻ መልእክት: $time';
  }

  @override
  String get liveLastMessageNone => 'የመጨረሻ መልእክት: ገና የለም';

  @override
  String get liveReconnectNow => 'አሁን እንደገና አገናኝ';

  @override
  String get timeNotUpdatedYet => 'ገና አልተዘመነም';

  @override
  String get timeUpdatedJustNow => 'አሁን ተዘምኗል';

  @override
  String timeUpdatedSecondsAgo(int seconds) {
    return 'ከ$seconds ሰከንድ በፊት ተዘምኗል';
  }

  @override
  String timeUpdatedMinutesAgo(int minutes) {
    return 'ከ$minutes ደቂቃ በፊት ተዘምኗል';
  }

  @override
  String timeUpdatedHoursAgo(int hours) {
    return 'ከ$hours ሰዓት በፊት ተዘምኗል';
  }

  @override
  String timeUpdatedDaysAgo(int days) {
    return 'ከ$days ቀን በፊት ተዘምኗል';
  }

  @override
  String get timeNeverSeen => 'በፍጹም አልታየም';

  @override
  String get timeLastSeenJustNow => 'መጨረሻ የታየው አሁን';

  @override
  String timeLastSeenMinutesAgo(int minutes) {
    return 'መጨረሻ የታየው ከ$minutes ደቂቃ በፊት';
  }

  @override
  String timeLastSeenHoursAgo(int hours) {
    return 'መጨረሻ የታየው ከ$hours ሰዓት በፊት';
  }

  @override
  String timeLastSeenDate(String date) {
    return 'መጨረሻ የታየው $date';
  }

  @override
  String get dayToday => 'ዛሬ';

  @override
  String get dayYesterday => 'ትናንት';

  @override
  String get sensorSoilMoisture => 'የአፈር እርጥበት';

  @override
  String get sensorMoistureShort => 'እርጥበት';

  @override
  String get sensorSoilPh => 'የአፈር pH';

  @override
  String get sensorPhShort => 'pH';

  @override
  String get sensorTemperature => 'ሙቀት';

  @override
  String get sensorSoilTemperature => 'የአፈር ሙቀት';

  @override
  String get sensorAirTemperature => 'የአየር ሙቀት';

  @override
  String get sensorHumidity => 'የአየር እርጥበት';

  @override
  String get sensorNitrogen => 'ናይትሮጅን (N)';

  @override
  String get sensorPhosphorus => 'ፎስፈረስ (P)';

  @override
  String get sensorPotassium => 'ፖታስየም (K)';

  @override
  String get sensorNpkShort => 'NPK';

  @override
  String get sensorBattery => 'ባትሪ';

  @override
  String get deviceAddTitle => 'መሣሪያ አክል';

  @override
  String get deviceIdLabel => 'የመሣሪያ መለያ';

  @override
  String get deviceNameLabel => 'ስም';

  @override
  String get deviceKindLabel => 'ዓይነት';

  @override
  String get deviceKindSoilNode => 'የአፈር ሴንሰር';

  @override
  String get deviceKindRover => 'ሮቨር';

  @override
  String get deviceKindRobot => 'ሮቦት';

  @override
  String get deviceFieldNameLabel => 'የማሳ ስም (አማራጭ)';

  @override
  String get deviceAddedMessage => 'መሣሪያው ታክሏል';

  @override
  String get deviceValEnterId => 'እባክዎ የመሣሪያ መለያ ያስገቡ';

  @override
  String get deviceValIdInvalid => 'የመሣሪያ መለያ ክፍተት ወይም \"/\" ሊይዝ አይችልም';

  @override
  String get deviceValEnterName => 'እባክዎ የመሣሪያ ስም ያስገቡ';

  @override
  String get detailNoData => 'ለዚህ ጊዜ መረጃ የለም';

  @override
  String get detailLoadChartError => 'የግራፍ መረጃውን መጫን አልተቻለም።';

  @override
  String get detailLoadNpkError => 'የNPK ግራፍ መረጃውን መጫን አልተቻለም።';

  @override
  String get detailStatMin => 'ዝቅተኛ';

  @override
  String get detailStatAvg => 'አማካይ';

  @override
  String get detailStatMax => 'ከፍተኛ';

  @override
  String get robotStatusTitle => 'የሮቦት ሁኔታ';

  @override
  String get robotOperatingMode => 'የአሠራር ሁነታ';

  @override
  String get robotModeIdle => 'በእረፍት ላይ';

  @override
  String get robotModeAuto => 'ራስ-ሰር';

  @override
  String get robotModeManual => 'በእጅ';

  @override
  String get robotModeReturning => 'በመመለስ ላይ';

  @override
  String get robotModeError => 'ስህተት';

  @override
  String get robotModeUnknown => 'ያልታወቀ';

  @override
  String get robotStart => 'ሮቦቱን አስጀምር';

  @override
  String get robotStartShort => 'ጀምር';

  @override
  String get robotStop => 'ሮቦቱን አቁም';

  @override
  String get robotStopShort => 'አቁም';

  @override
  String get robotEmergencyHold => 'ለአደጋ ጊዜ ማቆሚያ 1 ሰከንድ ይጫኑ';

  @override
  String get robotEmergencySending => 'የአደጋ ጊዜ ማቆሚያ በመላክ ላይ...';

  @override
  String robotTaskLabel(String task) {
    return 'ተግባር: $task';
  }

  @override
  String robotCoordinatesLabel(String coords) {
    return 'መገኛ ቦታ: $coords';
  }

  @override
  String get robotOfflineTitle => 'ሮቦቱ ከመስመር ውጭ ነው';

  @override
  String get robotOfflineReasonDisconnected =>
      'ሮቦቱ አሁን ከመስመር ውጭ ነው። እስኪገናኝ ድረስ መቆጣጠሪያዎች ተዘግተዋል።';

  @override
  String get robotOfflineReasonStale =>
      'ሁኔታው ከ60 ሰከንድ በላይ የቆየ ነው። ለደህንነት ሲባል ሮቦቱ ከመስመር ውጭ እንደሆነ ተቆጥሯል።';

  @override
  String get robotOfflineCommandBlocked => 'ሮቦቱ ከመስመር ውጭ ነው። ትዕዛዝ አልተላከም።';

  @override
  String get robotCommandSendError => 'ትዕዛዝ መላክ አልተቻለም።';

  @override
  String get robotLoadStatusError => 'የሮቦት ሁኔታን መጫን አልተቻለም።';

  @override
  String get robotLoadHistoryError => 'የትዕዛዝ ታሪክን መጫን አልተቻለም።';

  @override
  String robotSwitchModeTitle(String mode) {
    return 'ወደ $mode ሁነታ ይቀየር?';
  }

  @override
  String robotSwitchModeMessage(String fromMode, String toMode) {
    return 'ሮቦቱ ከ$fromMode ወደ $toMode ሁነታ ይቀየራል።';
  }

  @override
  String get robotSwitchModeConfirm => 'ሁነታ ቀይር';

  @override
  String get robotStartConfirmTitle => 'ሮቦቱ ይጀመር?';

  @override
  String robotStartConfirmMessage(String name) {
    return 'በ$name ላይ ራስ-ሰር ሥራ ይጀመር።';
  }

  @override
  String get robotStopConfirmTitle => 'ሮቦቱ ይቁም?';

  @override
  String robotStopConfirmMessage(String name) {
    return '$name ይቁም እና የአሁኑ ተግባሩ ይቋረጥ።';
  }

  @override
  String get robotGoToTitle => 'ወደ ቦታ ላክ';

  @override
  String get robotLatitude => 'ላቲቲዩድ (Latitude)';

  @override
  String get robotLongitude => 'ሎንጊቲዩድ (Longitude)';

  @override
  String get robotEnterLatitude => 'ላቲቲዩድ ያስገቡ';

  @override
  String get robotEnterLongitude => 'ሎንጊቲዩድ ያስገቡ';

  @override
  String get robotLatRange => 'ከ -90 እስከ 90 መሆን አለበት';

  @override
  String get robotLonRange => 'ከ -180 እስከ 180 መሆን አለበት';

  @override
  String get robotSendHere => 'ሮቦቱን እዚህ ላክ';

  @override
  String get robotSendConfirmTitle => 'ሮቦቱ እዚህ ይላክ?';

  @override
  String robotSendConfirmMessage(String name, String lat, String lon) {
    return '$name ወደ ($lat, $lon) ይጓዝ።';
  }

  @override
  String get robotSendConfirm => 'ላክ';

  @override
  String get robotCommandHistory => 'የትዕዛዝ ታሪክ';

  @override
  String get robotNoCommands => 'እስካሁን የተላከ ትዕዛዝ የለም';

  @override
  String get robotManualDrive => 'በእጅ መንዳት';

  @override
  String get robotForward => 'ወደ ፊት';

  @override
  String get robotLeft => 'ግራ';

  @override
  String get robotRight => 'ቀኝ';

  @override
  String get robotBack => 'ወደ ኋላ';

  @override
  String get robotDidNotRespond => 'ሮቦቱ ምላሽ አልሰጠም';

  @override
  String get cmdStatusSent => 'ተልኳል';

  @override
  String get cmdStatusAccepted => 'ተቀባይነት አግኝቷል';

  @override
  String get cmdStatusDone => 'ተጠናቋል';

  @override
  String get cmdStatusFailed => 'አልተሳካም';

  @override
  String get cmdStatusTimeout => 'ጊዜው አልፏል';

  @override
  String get cmdStatusUnknown => 'ያልታወቀ';

  @override
  String get cmdActionStart => 'ጀምር';

  @override
  String get cmdActionStop => 'አቁም';

  @override
  String get cmdActionEmergencyStop => 'የአደጋ ጊዜ ማቆሚያ';

  @override
  String get cmdActionSetMode => 'የሁነታ ለውጥ';

  @override
  String get cmdActionGoto => 'ወደ ቦታ መሄድ';

  @override
  String cmdOutcomeAccepted(String action) {
    return 'የ$action ትዕዛዝ ተቀባይነት አግኝቷል';
  }

  @override
  String cmdOutcomeDone(String action) {
    return 'የ$action ትዕዛዝ ተጠናቋል';
  }

  @override
  String cmdOutcomeFailed(String action) {
    return 'የ$action ትዕዛዝ አልተሳካም';
  }

  @override
  String cmdOutcomeSent(String action) {
    return 'የ$action ትዕዛዝ ተልኳል';
  }

  @override
  String get alertsTitle => 'ማስጠንቀቂያዎች';

  @override
  String get alertsTabAlerts => 'ማስጠንቀቂያዎች';

  @override
  String get alertsTabRules => 'ደንቦች';

  @override
  String get alertsEmptyTitle => 'ምንም ማስጠንቀቂያ የለም። ማሳዎ ጤናማ ይመስላል።';

  @override
  String get alertsLoadError => 'ማስጠንቀቂያዎችን መጫን አልተቻለም።';

  @override
  String get alertsAcknowledge => 'አረጋግጥ';

  @override
  String get alertsAckError => 'ማስጠንቀቂያውን ማረጋገጥ አልተቻለም።';

  @override
  String alertsValueLabel(String value) {
    return 'ዋጋ $value';
  }

  @override
  String get alertsRulesEmptyTitle => 'እስካሁን የማስጠንቀቂያ ደንቦች የሉም';

  @override
  String get alertsRulesEmptySubtitle =>
      'የሴንሰር መረጃ ከተወሰነ ገደብ ሲያልፍ ማሳወቂያ ለማግኘት ደንብ ይፍጠሩ።';

  @override
  String get alertsAddRule => 'ደንብ አክል';

  @override
  String get alertsLoadRulesError => 'የማስጠንቀቂያ ደንቦችን መጫን አልተቻለም።';

  @override
  String get alertsDeleteRuleTitle => 'ደንቡ ይጥፋ?';

  @override
  String alertsDeleteRuleMessage(String rule) {
    return '\"$rule\" ይወገድ?';
  }

  @override
  String get alertsRuleDeleted => 'ደንቡ ተሰርዟል';

  @override
  String get alertsRuleDeleteError => 'ደንቡን መሰረዝ አልተቻለም።';

  @override
  String get alertsRuleUpdateError => 'ደንቡን ማዘመን አልተቻለም።';

  @override
  String get alertsEditRuleTitle => 'የማስጠንቀቂያ ደንብ አስተካክል';

  @override
  String get alertsNewRuleTitle => 'አዲስ የማስጠንቀቂያ ደንብ';

  @override
  String get alertsPresetLowMoisture => 'ዝቅተኛ እርጥበት (<25)';

  @override
  String get alertsPresetPhRange => 'pH ከገደብ ውጭ';

  @override
  String get alertsPresetLowBattery => 'ዝቅተኛ ባትሪ (<3.5)';

  @override
  String get alertsDeviceLabel => 'መሣሪያ';

  @override
  String get alertsSelectDevice => 'መሣሪያ ይምረጡ';

  @override
  String get alertsMetricLabel => 'መለኪያ';

  @override
  String get alertsConditionLabel => 'ሁኔታ';

  @override
  String get alertsConditionBelow => 'በታች (<)';

  @override
  String get alertsConditionAbove => 'በላይ (>)';

  @override
  String get alertsThresholdLabel => 'ገደብ';

  @override
  String get alertsEnterThreshold => 'ገደብ ያስገቡ';

  @override
  String get alertsValidNumber => 'ትክክለኛ ቁጥር ያስገቡ';

  @override
  String alertsRangeError(String min, String max) {
    return 'በ$min እና በ$max መካከል መሆን አለበት';
  }

  @override
  String get alertsDuplicateRule => 'ለዚህ መሣሪያ፣ መለኪያ እና ሁኔታ ደንብ አስቀድሞ አለ።';

  @override
  String get alertsRuleUpdated => 'ደንቡ ተዘምኗል';

  @override
  String get alertsRuleAdded => 'የማስጠንቀቂያ ደንብ ታክሏል';

  @override
  String get alertsUpdateRule => 'ደንብ አዘምን';

  @override
  String get alertsSaveRule => 'ደንብ አስቀምጥ';

  @override
  String alertsRulePreview(
      String metric, String direction, String value, String device) {
    return 'በ$device ላይ $metric ከ$value $direction ሲሆን አሳውቀኝ።';
  }

  @override
  String get alertsDirectionBelow => 'በታች';

  @override
  String get alertsDirectionAbove => 'በላይ';

  @override
  String get pushEnableTitle => 'ማስጠንቀቂያዎችን አንቃ';

  @override
  String get pushEnableBody => 'የአፈር እርጥበት ሲቀንስ ወይም ሮቦቱ ትኩረት ሲፈልግ ማሳወቂያ ያግኙ።';

  @override
  String get settingsTitle => 'ቅንብሮች';

  @override
  String get settingsNotificationsTitle => 'ማሳወቂያዎች';

  @override
  String get settingsNotificationsActive => 'የፑሽ ማሳወቂያዎች ንቁ ናቸው';

  @override
  String get settingsNotificationsSubtitle =>
      'ማስጠንቀቂያዎች፣ የሮቦት ክስተቶች፣ የጸጥታ ሰዓታት';

  @override
  String get settingsAlertRulesTitle => 'የማስጠንቀቂያ ደንቦች';

  @override
  String get settingsAlertRulesSubtitle => 'የመለኪያ ገደቦችን ያስተዳድሩ';

  @override
  String get settingsLanguageTitle => 'ቋንቋ';

  @override
  String get settingsLanguageSubtitle => 'English፣ አማርኛ ወይም Afaan Oromoo ይምረጡ';

  @override
  String get settingsHelpCenterTitle => 'የእርዳታ ማዕከል';

  @override
  String get settingsHelpCenterSubtitle =>
      'ለሴንሰሮች፣ ለሮቦት ቁጥጥር እና ከመስመር ውጭ አጠቃቀም መመሪያ';

  @override
  String get notifSettingsTitle => 'የማሳወቂያ ቅንብሮች';

  @override
  String get notifSettingsLoadError => 'የማሳወቂያ ቅንብሮችን መጫን አልተቻለም።';

  @override
  String get notifSettingsUpdateError => 'የማሳወቂያ ቅንብሮችን ማዘመን አልተቻለም።';

  @override
  String get notifPermissionStatus => 'የፈቃድ ሁኔታ';

  @override
  String get notifPermissionAllowed => 'ተፈቅዷል';

  @override
  String get notifPermissionDenied => 'ተከልክሏል';

  @override
  String get notifPermissionUnknown => 'ገና አልተጠየቀም';

  @override
  String get notifDeviceRegistered => 'መሣሪያው ተመዝግቧል';

  @override
  String get notifOpenSystemSettings => 'የስርዓት ቅንብሮችን ክፈት';

  @override
  String get notifEnableButton => 'ማሳወቂያዎችን አንቃ';

  @override
  String get notifSoilCropTitle => 'የአፈር እና የሰብል ማስጠንቀቂያዎች';

  @override
  String get notifSoilCropSubtitle => 'ለእርጥበት፣ pH፣ ሙቀት እና ባትሪ የገደብ ማስጠንቀቂያዎች።';

  @override
  String get notifRobotEventsTitle => 'የሮቦት ክስተቶች';

  @override
  String get notifRobotEventsSubtitle =>
      'ከመስመር ውጭ ማንቂያዎች፣ የተጠናቀቁ ተግባራት እና የሮቦት ስህተቶች።';

  @override
  String get notifQuietHoursTitle => 'የጸጥታ ሰዓታት';

  @override
  String get notifQuietHoursSubtitle =>
      'በሌሊት መደበኛ ማስጠንቀቂያዎችን ዝም አድርግ። ወሳኝ የሮቦት ስህተቶች ግን ይደርሳሉ።';

  @override
  String get notifStartTime => 'መጀመሪያ ሰዓት';

  @override
  String get notifEndTime => 'መጨረሻ ሰዓት';

  @override
  String get notifSendTest => 'የሙከራ ማሳወቂያ ላክ';

  @override
  String get notifTestSent => 'የሙከራ ማሳወቂያ ተጠይቋል።';

  @override
  String get languageScreenTitle => 'ቋንቋ';

  @override
  String get languageScreenSubtitle =>
      'የመረጡትን የማሳያ ቋንቋ ይምረጡ። ለውጦች ወዲያውኑ ይተገበራሉ።';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageAmharic => 'አማርኛ';

  @override
  String get languageOromo => 'Afaan Oromoo';

  @override
  String get languageEnglishSub => 'እንግሊዝኛ (ነባሪ)';

  @override
  String get languageAmharicSub => 'አማርኛ (ኢትዮጵያ)';

  @override
  String get languageOromoSub => 'ኦሮምኛ (ኦሮሚያ)';

  @override
  String languageSelectedFeedback(String language) {
    return 'ቋንቋው ወደ $language ተቀይሯል';
  }

  @override
  String get helpCenterTitle => 'የእርዳታ ማዕከል';

  @override
  String get helpCenterIntroBanner =>
      'ገበሬዎች የAGRI-BOT ሴንሰሮችን፣ የሮቦት መቆጣጠሪያዎችን እና ከመስመር ውጭ ሁነታን በቀላሉ እንዲጠቀሙ የሚረዳ መመሪያ።';

  @override
  String get helpSecATitle => 'ሀ. ስለ AGRI-BOT መግቢያ';

  @override
  String get helpSecABody =>
      'AGRI-BOT ገበሬዎች የአፈርና የአየር ሁኔታን በቀጥታ እንዲከታተሉ እና የግብርና ሮቦቶችን በደህንነት እንዲቆጣጠሩ የተዘጋጀ የግብርና ቴክኖሎጂ ስርዓት ነው። በማሳ ውስጥ ያሉ ሴንሰሮች መረጃውን በLoRa እና በሰርቨር በኩል ወደ ስልክዎ ይልካሉ።';

  @override
  String get helpSecBTitle => 'ለ. የግብርና ሮቦቱን ማገናኘት';

  @override
  String get helpSecBBody =>
      'በገበሬ መለያዎ ይግቡ፣ በማሳዬ ገጽ ላይ ያለውን + ቁልፍ ይንኩ እና የሮቦትዎን ወይም የአፈር ሴንሰርዎን ልዩ መለያ (Device ID፣ ለምሳሌ robot-001 ወይም node-001) በመጠቀም ይመዝግቡ። ከተመዘገበ በኋላ መሣሪያው መስመር ላይ መሆኑን ከሚያሳይ ምልክት ጋር ይታያል።';

  @override
  String get helpSecCTitle => 'ሐ. ዳሽቦርዱን መረዳት';

  @override
  String get helpSecCBody =>
      'ዳሽቦርዱ ንቁ መሣሪያዎችን፣ የቅርብ ጊዜ ማስጠንቀቂያዎችን እና የእያንዳንዱን ሴንሰር መረጃ ያሳያል። አረንጓዴ ነጥብ ጤናማ መጠንን፣ ቢጫ ማስጠንቀቂያን፣ ቀይ ደግሞ አፋጣኝ ትኩረት እንደሚያስፈልግ ያመለክታል። የታሪክ ግራፎችን ለማየት ማንኛውንም ካርድ ይንኩ።';

  @override
  String get helpSecDTitle => 'መ. የአፈር እርጥበት';

  @override
  String get helpSecDBody =>
      'የአፈር እርጥበት (%) በሥር አካባቢ ያለውን የውሃ መጠን ይለካል። ንባቡ ከ25% በታች ሲሆን ሰብሉ በድርቅ እንዳይጎዳ አስቸኳይ ማስጠንቀቂያ ይሰጣል። መስኖ ከመጀመርዎ በፊት የ24 ሰዓት ወይም የ7 ቀን ዝንባሌን ይመልከቱ።';

  @override
  String get helpSecETitle => 'ሠ. ሙቀት እና የአየር እርጥበት';

  @override
  String get helpSecEBody =>
      'ሙቀት (°C) እና የአየር እርጥበት (%) የሙቀት ጫናንና የውሃ ትነት መጠንን ለመገምገም ይረዳሉ። ከ35 °C በላይ የሆነ ሙቀት የውሃ ብክነትን ይጨምራል፤ በጣም ከፍተኛ የአየር እርጥበት ደግሞ የፈንገስ በሽታ ስጋትን ሊጨምር ይችላል።';

  @override
  String get helpSecFTitle => 'ረ. የአፈር ንጥረ ነገሮች (NPK እና pH)';

  @override
  String get helpSecFBody =>
      'ሴንሰርዎ የሚደግፍ ከሆነ ናይትሮጅን (N)፣ ፎስፈረስ (P) እና ፖታስየም (K) በmg/kg እንዲሁም የአፈር pH (0–14) ይታያሉ። አብዛኞቹ ሰብሎች pH በ5.5 እና 7.5 መካከል ሲሆን በጥሩ ሁኔታ ያድጋሉ።';

  @override
  String get helpSecGTitle => 'ሰ. የሮቦት ቁጥጥር እና የአደጋ ጊዜ ማቆሚያ';

  @override
  String get helpSecGBody =>
      'ራስ-ሰር ሥራን ለመጀመር ወይም ለማቆም፣ ከAuto ወደ Manual ሁነታ ለመቀየር ወይም ሮቦቱን ወደ GPS መጋጠሚያ ለመላክ «ሮቦቱን ተቆጣጠር» ይክፈቱ። ሮቦቱ ከመስመር ውጭ ወይም ከ60 ሰከንድ በላይ የቆየ ከሆነ መቆጣጠሪያዎች ይዘጋሉ። አስፈላጊ: የ1 ሰከንድ የአደጋ ጊዜ ማቆሚያ ቁልፍ ተጨማሪ የደህንነት መሳሪያ ነው፤ ለድንገተኛ አደጋ ሁልጊዜ በሮቦቱ ላይ ያለውን አካላዊ የአደጋ ጊዜ ማቆሚያ ማብሪያ ይጠቀሙ። የሶፍትዌር ትዕዛዝ አካላዊ ደህንነትን አይተካም።';

  @override
  String get helpSecHTitle => 'ሸ. ማስጠንቀቂያዎች እና ደንቦች';

  @override
  String get helpSecHBody =>
      'የአፈር እርጥበት ሲቀንስ፣ pH ከተገቢው ክልል ሲወጣ፣ ባትሪ ሲዝል ወይም የሮቦት ስህተት ሲፈጠር AGRI-BOT ያሳውቅዎታል። ማስጠንቀቂያዎችን ለማረጋገጥ ወይም የራስዎን ደንቦች ለማዘጋጀት ማስጠንቀቂያዎችን ይክፈቱ።';

  @override
  String get helpSecITitle => 'ቀ. ከመስመር ውጭ አጠቃቀም እና የተቀመጠ መረጃ';

  @override
  String get helpSecIBody =>
      'በማሳ ውስጥ ኢንተርኔት ሲቋረጥ AGRI-BOT በስልክዎ ላይ የተቀመጠውን የመጨረሻ ትክክለኛ የሴንሰር መረጃ ከመጨረሻው የተዘመነበት ሰዓት እና ከመስመር ውጭ ምልክት ጋር ያሳያል። አስፈላጊ: የተቀመጠ መረጃ የቆየ ሊሆን ይችላል እና ሮቦቱ አሁን መስመር ላይ መሆኑን አያረጋግጥም። ከመስመር ውጭ እያሉ የሮቦት ትዕዛዞች አይላኩም እና በራስ-ሰር አይቀመጡም።';

  @override
  String get helpSecJTitle => 'በ. የቋንቋ ምርጫ';

  @override
  String get helpSecJBody =>
      'ቅንብሮች → ቋንቋ በመክፈት በማንኛውም ጊዜ በEnglish፣ አማርኛ እና Afaan Oromoo መካከል መቀያየር ይችላሉ። ሁሉም ገጾች ወዲያውኑ ይዘመናሉ፤ ምርጫዎ ስልኩን ካጠፉ በኋላም ተቀምጦ ይቆያል።';

  @override
  String get helpSecKTitle => 'ተ. ችግር መፍቻ';

  @override
  String get helpSecKBody =>
      '• ሮቦቱ አልተገናኘም: የኃይል አቅርቦቱን፣ የLoRa ሽፋንን እና ሁኔታው ከ60 ሰከንድ በታች መሆኑን ያረጋግጡ።\n• ኢንተርኔት የለም: የሞባይል ዳታ ወይም ዋይፋይን ይፈትሹ፤ ግንኙነቱ እስኪመለስ የተቀመጠው መረጃ ይታያል።\n• የሴንሰር መረጃ የለም: መስመር ላይ ሲሆኑ ወደ ታች ጎትተው ያድሱ ወይም የሴንሰሩን ባትሪ ይመልከቱ።\n• ባትሪ ዝቅተኛ ነው (<3.5 V / <20%): ሥራ ከመጀመርዎ በፊት ባትሪውን ይሙሉ።\n• የመግባት ችግር: ኢሜይልዎን፣ የይለፍ ቃልዎን እና የሰርቨር አድራሻውን ያረጋግጡ።\n• ከባክኤንድ ጋር መገናኘት አልተቻለም: የሰርቨር አድራሻውን ይንኩ እና «ሞክር» በመጫን ግንኙነቱን ያረጋግጡ።';
}
