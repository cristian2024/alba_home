# huawei_guide_domain

Dominio de la guía de Huawei (08.5), en Dart puro. EMUI cierra las apps que considera inactivas y podría detener Alba de noche; la guía lleva al usuario a desactivarlo.

- `HuaweiGuideRepository`: si el usuario ya completó la guía. Android no deja a una app leer ese ajuste de EMUI, así que «hecha» es lo que dice el usuario con «Ya lo hice». El adaptador lo elige la app (`huawei_guide_shared_preferences`).
- `AppLaunchSettings`: abrir la pantalla de EMUI *Batería › Inicio de aplicaciones* (`huawei_guide_android`). No tiene tests de contrato: lo que pasa al abrirla depende del sistema y solo se comprueba en el teléfono.

`package:huawei_guide_domain/testing.dart`: `huaweiGuideRepositoryContract`, `InMemoryHuaweiGuideRepository` e `InMemoryAppLaunchSettings`.

## Tests

`dart test`, al 100 % de cobertura.
