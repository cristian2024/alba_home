# Changelog

## 0.1.7 - 2027-01-01

### Añadido

- Las horas siguen el formato elegido (`time_format`): con 12 horas, «p. m.» va al final de la fecha y, en los bloques, junto al icono. El horario de noche se elige con «a. m. / p. m.» y su nota pasa a la cabecera.

### Corregido

- El lector dice «Es la 1:30» en lugar de «Son las 1:30».

## 0.1.6 - 2026-12-31

### Añadido

- `NightHoursQuery` (`clock_contract`): publica el horario de noche.
- `byPrioritySources`: los plugins cuyos bloques de aviso van por prioridad y no a la derecha, como lo pendiente de la agenda (10.12b).

### Cambiado

- La etiqueta de un bloque puede ocupar dos líneas y crece hacia arriba (10.12c).
- Prioridades de diez niveles (09.2): el bloque «Modo noche» pasa del 11 al 12.

## 0.1.5 - 2026-12-08

### Añadido

- Resumen para Ajustes: `ClockPlugin` es una `SettingsSummaryQuery` (`settings_contract`) y se registra con el nombre de `ClockRoutes.nightSchedule`. Muestra el horario de noche («De 22:30 a 6:45»), lo actualiza al guardarlo y pasa sus tests de contrato.

### Corregido

- Sin fotos, el fundido antes y después de la noche dejaba la hora y la fecha oscuras sobre un fondo casi negro. Ahora el texto pasa a claro (el tono de foto de 02.4) cuando el que peor se lee del tema (la hora, o la fecha y los bloques en el color secundario) baja de 4,5:1 y el claro se lee mejor (`ClockTone`).

## 0.1.4 - 2026-12-07

### Añadido

- `ClockPlugin(openRoute:)`: la app puede elegir cómo se abre la ruta de un bloque (por defecto, `push`). Alba la usa para que el bloque de un sonido cambie de modo en vez de apilar Sonidos encima del reloj.

## 0.1.3 - 2026-12-07

### Corregido

- Al mantener la hora, el halo de 612 de Penpot entraba en la zona de los bloques y tocaba una alarma ancha («20:02»). Con bloques, ahora se estrecha para dejar 8 libres junto a ellos (575 en el ancho de Penpot) y sigue rodeando la hora.

## 0.1.2 - 2026-12-05

### Corregido

- Los bloques de aviso o urgentes (batería, temperatura) van a la derecha y los normales (alarma, temporizador) a la izquierda, como en Penpot. Antes iba a la izquierda el de más prioridad, y la batería baja dejaba la alarma a la derecha.

## 0.1.1 - 2026-12-02

### Corregido

- En una pantalla más baja que 411 la hora, la fecha y los bloques suben con el borde inferior, como en Penpot, en vez de salirse; el banner baja lo que ocupe la barra de estado.
- El horario de noche se desplaza si no cabe.

## 0.1.0 - 2026-11-26

### Añadido

- `ClockPlugin`: el reloj (02.1 a 02.9) y el horario de noche (08.2), en español e inglés y con TalkBack.
- `NightModeService` (implementa `NightModeQuery`) y `SaveNightSchedule`.
- `AmbientFeed`: el puerto por el que la app da al reloj los bloques y avisos de los demás plugins.
- `PhotoLuminance` y `DecodedPhotoLuminance` para el degradado según la foto.
- `example/` en memoria.
