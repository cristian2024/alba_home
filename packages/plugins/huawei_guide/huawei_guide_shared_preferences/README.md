# huawei_guide_shared_preferences

Adaptador de la guía de Huawei (08.5) sobre shared_preferences.

- `SharedPreferencesHuaweiGuideRepository`: implementa `HuaweiGuideRepository` de `huawei_guide_domain` con la clave `huawei_guide.done`. Pasa sus tests de contrato.
- `HuaweiGuideSharedPreferences`: el `DependencyModule` que la app pone en su lista de adaptadores.

## Tests

`flutter test`, con shared_preferences en memoria, al 100 % de cobertura.
