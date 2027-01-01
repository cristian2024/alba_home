# time_format

Cómo se escriben las horas del día en Alba, con 24 o 12 horas, en Dart puro.

- `TimeFormat`: `hours24` («18:30») u `hours12` («6:30 p. m.»).
- `TimeFormatter`: escribe una hora con ese formato y los textos de «a. m.» y «p. m.» del idioma. `text` la da seguida, para las frases; `time` la da en partes (`TimeText`), para pintar el periodo más pequeño. Con 12 horas no hay cero delante, la medianoche es 12:00 a. m. y el mediodía, 12:00 p. m. `isSingular` dice si en español va «a la» en lugar de «a las».
- `TimeFormatCoordinator`: el formato actual (24 horas mientras nadie lo cambie) y sus cambios. Es global, como los textos de slang: lo cambia el plugin del formato de hora y lo leen los demás, que escuchan `changes` igual que el idioma.

`TimeFormatter.split` separa una hora ya escrita. Lo usa el reloj con los bloques de los demás plugins, que llegan como un solo texto (`AmbientStatus.label`, de `core_contracts`).

Las duraciones y los temporizadores no pasan por aquí: no son horas del día.

`package:time_format/testing.dart`: `useHours12()` pone las 12 horas hasta que acabe el test.

## Tests

`dart test`.
