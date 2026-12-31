# settings_contract

API pública de los ajustes, en Dart puro.

- `SettingsSummaryQuery.watchSettingsSummary()`: el resumen de una sección de Ajustes (`SettingsSummary`: el texto y si pide atención), que el índice (08.1) muestra bajo su título. Lo registra el plugin dueño de la sección con el nombre de la ruta de su pantalla (`instanceName`), y el índice lo busca por esa ruta sin conocer al plugin.

`package:settings_contract/testing.dart`: `settingsSummaryQueryContract` e `InMemorySettingsSummaryQuery`.
