# Changelog

## 0.2.3 - 2027-01-01

### Añadido

- Icono `clock`, del formato de hora. Los demás conservan su código en la fuente.
- `AppTimeWheels`: las ruedas de hora y minutos, hasta ahora repetidas en cada plugin. Con 12 horas llevan debajo el selector «a. m. / p. m.» (`Time/Period/*`).
- `AppTimeFormatCard` (`Time/Format/*`), la ficha para elegir el formato.
- `period` en `AppStatusBlock`, `AppAlarmRow`, `AppAgendaRow` y `AppTimeField`: «a. m.» o «p. m.», más pequeño que las cifras.
- `AppSegmentedControl.segmentWidth`.
- `AppAlarmRow.undo`: la fila de una alarma recién eliminada, hundida y con «Deshacer» en lugar del interruptor, como en la agenda.

## 0.2.2 - 2026-12-31

### Añadido

- Iconos `calendar` y `calendarPlus`, de la agenda. Los demás conservan su código en la fuente.
- `AppStatusBlock.maxLabelLines`: la etiqueta puede ocupar dos líneas, para los nombres de la agenda.
- Componentes de la agenda: `AppAgendaRow` (`Agenda/Row/*`), `AppCalendarDay` (`Agenda/Day/*`), `AppSegmentedControl` (`Agenda/Kind/*`), `AppTimeField` y `AppSwitchField` (`Agenda/Field/*`).

### Cambiado

- `AppFullScreenAlert`: un título largo pasa a dos líneas y después acaba en «…»; antes se cortaba.
- `tool/generate_tokens.dart` formatea los archivos que genera.

## 0.2.1 - 2026-12-05

### Añadido

- `AppSettingsRow.trailing`: un control propio a la derecha, como el `AppStepper` de los avisos de batería (08.3). La fila no se pulsa y el lector lee el título y el subtítulo antes del control.

### Corregido

- `AppFullScreenAlert`: el subtítulo mide como mucho 701 de ancho, como en Penpot. Un texto largo, como el de la batería crítica, pasa a dos líneas en lugar de ocupar todo el ancho.

## 0.2.0 - 2026-12-02

### Añadido

- `AppViewport`: ajusta toda la app al espacio útil de la pantalla. El diseño es de 891 × 411 dp y un teléfono con su densidad de fábrica da menos (el Mate 20 Lite, unos 750 × 330); encoge todo con un solo factor (sin bajar de 0,875, la densidad para la que está pensado el diseño) y las pantallas reciben el espacio que queda.

### Cambiado

- `AppWheelPicker`: el tamaño y el color de cada valor pasan poco a poco de los de los vecinos a los del elegido mientras gira; antes el elegido saltaba de golpe de 28 a 96.

### Corregido

- `AppSavedChip` sin duración ya no deja un hueco a la derecha.

## 0.1.3 - 2026-11-26

### Añadido

- `AppPhotoScrim.opacity`: el tramo sólido del degradado puede ir más opaco que el 72 % del token, para fotos muy claras.

## 0.1.2 - 2026-11-26

### Añadido

- `AppEmptyState.actionSize`: la acción puede ser grande (72), como en la lista de alarmas vacía de Penpot. Por defecto sigue siendo de 48.

### Corregido

- `AppFullScreenAlert` de noche: la acción principal va rellena en ámbar (`AppButtonVariant.nightPrimary`), como `Alert/FullScreen/Night` en Penpot; antes las dos acciones salían iguales.
- `AppFullScreenAlert` como página sin `Material` encima (p. ej. en una ruta propia) ya no subraya sus textos en amarillo: lleva su propio estilo de texto base.

## 0.1.1 - 2026-11-22

### Añadido

- `AppToneScope`: la app indica el tono (p. ej. noche) a las pantallas de debajo.
- `AppAlarmRow.blocked`: alarma bloqueada por Android, con el detalle en rojo y un escudo en lugar del interruptor (03.7).
- Fuente `AlbaIcons`, generada desde los trazados de Penpot con `tool/generate_icon_font.py`: cada `AppIconData` lleva su `iconData` para los contratos que piden un `IconData`, y `AppIcons.byCodepoint` vuelve del glifo al icono.

## 0.1.0 - 2026-11-22

### Añadido

- Tokens generados desde Penpot con `tool/generate_tokens.dart`: `AppColors`, `AppThemeColors` (claro y oscuro), `AppNightColors`, `AppSpacing`, `AppRadii`, `AppSizes`, `AppLayout`, `AppOpacity`, `AppTypography` (Inter con cifras tabulares) y los 58 `AppIcons`.
- `AppTheme.light`, `AppTheme.dark` y `AppTheme.night`, planos y sin sombras. `AppTone` y `AppUrgency` para elegir variantes.
- Componentes: `AppButton`, `AppIconButton`, `AppPressable`, `AppIcon`, `AppClockTime`, `AppStatusBlock`, `AppStatusCapsule`, `AppModeDots`, `AppAlertBanner`, `AppFullScreenAlert`, `AppTimerCard`, `AppSavedChip`, `AppAlarmRow`, `AppSwitch`, `AppDayToggle`, `AppSettingsRow`, `AppSettingsField`, `AppStepper`, `AppWheelPicker`, `AppSoundTile`, `AppEmptyState` y `AppPhotoScrim`.
- `registerDesignSystemLicenses()` con las licencias de Inter y Lucide.
- Los botones hacen una onda corta y tenue al pulsar (`AppPressable.splashColor`, `AppQuickRipple`).
- Galería en `example/` para comparar con las hojas de Penpot, con desplazamiento horizontal en las filas anchas.
