import 'package:design_system/design_system.dart';

/// Las secciones de los ajustes (08.1), en el orden de Penpot: por filas,
/// de izquierda a derecha.
enum SettingsSection {
  huawei(AppIcons.shieldAlert),
  battery(AppIcons.battery),
  alarms(AppIcons.alarm),
  agenda(AppIcons.calendar),
  night(AppIcons.moon),
  photos(AppIcons.images),
  language(AppIcons.languages),
  timeFormat(AppIcons.clock);

  const SettingsSection(this.icon);

  final AppIconData icon;
}

/// Una fila de los ajustes: la sección y la ruta de su pantalla, que da la
/// app (cada pantalla es de otro plugin, y este no los conoce).
class SettingsLink {
  const SettingsLink({required this.section, required this.route});

  final SettingsSection section;
  final String route;
}
