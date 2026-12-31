# Logo de Alba

Una «A» cuyas patas son las agujas de un reloj. El sol que asoma ocupa el sitio del pie corto y completa la letra. Las agujas son un gesto: no marcan una hora concreta.

![Lámina](lamina-logo.png)

## Qué archivo usar (`final/`)

| Archivo | Uso |
|---|---|
| `alba-simbolo-*` | El símbolo solo |
| `alba-horizontal-*` | Símbolo y nombre en línea; la opción por defecto |
| `alba-apilado-*` | Símbolo sobre el nombre, en espacios estrechos |
| `alba-simbolo-pequeno-*` | Por debajo de 32 px: trazo más grueso y más separación |
| `alba-icono-app` | Maestro del icono de la app |

Variantes: `color` (fondo claro), `color-sobre-oscuro`, `noche` (fondo negro), `negro` y `blanco`. En `png/` hay copias a 1024 px.

## Colores (tokens de `DESIGN.md`)

| Versión | A | Sol | Fondo |
|---|---|---|---|
| Claro | `ink-primary` #1F1B18 | `amber-hearth` #F2A230 | `cream-surface` #FFFCF7 |
| Oscuro | `ember-text` #F2ECE2 | `amber-hearth` #F2A230 | `ember-canvas` #141210 |
| Noche | `night-amber-dim` #8A5A18 | `night-amber` #C8811F | `night-black` #000000 |

## Reglas

- Espacio libre alrededor: al menos el radio del sol (una cuarta parte del alto del símbolo).
- Tamaño mínimo: 16 px el símbolo pequeño; 24 px de alto la versión horizontal.
- Sobre ámbar o sobre una foto, solo en un color.
- El sol es lo único ámbar, salvo de noche. No se gira, no se refleja, no se estira y no lleva sombras ni degradados.

## Icono de Android

En `apps/alba/android/app/src/main/res`: icono adaptable en `mipmap-anydpi-v26` (con capa monocroma para Android 13+) y PNG para Android 7. El dibujo está en `drawable/ic_launcher_foreground.xml`; si cambia el maestro, hay que actualizarlo.

El nombre usa Inter SemiBold (SIL OFL 1.1) convertida a trazados. No se ha hecho una búsqueda de marcas registradas.
