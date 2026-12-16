import 'robot_status.dart';

enum RobotControlAction {
  start,
  pause,
  resume,
  stop,
  returnToBase,
  runMission,
  goTo,
  modeSelector,
  takeManualControl,
  manualDrivePad,
  giveBackControl,
  clearError,
  emergencyStop,
}

/// Maps the robot's current [RobotMode] (and manual-drive capability flag) to the
/// allowed UI controls on the Robot Control Screen.
Set<RobotControlAction> allowedControlsForMode(
  RobotMode mode, {
  bool manualDriveEnabled = false,
}) {
  switch (mode) {
    case RobotMode.idle:
      return const {
        RobotControlAction.start,
        RobotControlAction.runMission,
        RobotControlAction.goTo,
        RobotControlAction.modeSelector,
        RobotControlAction.emergencyStop,
      };
    case RobotMode.auto:
      return const {
        RobotControlAction.pause,
        RobotControlAction.stop,
        RobotControlAction.returnToBase,
        RobotControlAction.takeManualControl,
        RobotControlAction.emergencyStop,
      };
    case RobotMode.paused:
      return const {
        RobotControlAction.resume,
        RobotControlAction.stop,
        RobotControlAction.returnToBase,
        RobotControlAction.takeManualControl,
        RobotControlAction.emergencyStop,
      };
    case RobotMode.manual:
      return {
        if (manualDriveEnabled) RobotControlAction.manualDrivePad,
        RobotControlAction.giveBackControl,
        RobotControlAction.stop,
        RobotControlAction.emergencyStop,
      };
    case RobotMode.returning:
      return const {
        RobotControlAction.stop,
        RobotControlAction.emergencyStop,
      };
    case RobotMode.error:
      return const {
        RobotControlAction.clearError,
        RobotControlAction.emergencyStop,
      };
    case RobotMode.unknown:
      return const {
        RobotControlAction.emergencyStop,
      };
  }
}
