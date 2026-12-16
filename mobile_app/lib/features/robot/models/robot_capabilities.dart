class RobotCapabilities {
  const RobotCapabilities({
    this.modules = const ['monitor', 'seed', 'weed', 'spray'],
    this.active = const ['monitor'],
    this.manualDrive = false,
  });

  final List<String> modules;
  final List<String> active;
  final bool manualDrive;

  bool isActive(String module) => active.contains(module);

  factory RobotCapabilities.fromJson(Map<String, dynamic> json) {
    final rawModules = (json['modules'] as List<dynamic>? ?? const ['monitor'])
        .map((e) => e.toString().toLowerCase())
        .toList();
    final rawActive = (json['active'] as List<dynamic>? ?? const ['monitor'])
        .map((e) => e.toString().toLowerCase())
        .toList();
    return RobotCapabilities(
      modules: rawModules,
      active: rawActive,
      manualDrive: json['manual_drive'] as bool? ?? false,
    );
  }
}
