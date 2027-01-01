# Changelog

## 0.1.2 - 2027-01-01

### Añadido

- La hora del apagado automático sigue el formato elegido (`time_format`).

### Corregido

- «Apagar a la 1:30» en lugar de «a las 1:30».

## 0.1.1 - 2026-12-31

### Cambiado

- Prioridades de diez niveles (09.2): el bloque del sonido pasa del 9 al 10. Sigue delante de la próxima alarma.

## 0.1.0 - 2026-12-07

### Añadido

- `AmbientSoundsPlugin`: sonidos para dormir.
  - Los ocho sonidos de 04.1, generados con `tool/generate_sounds.py`.
  - Reproduciendo (04.2): volumen, apagado automático y pausa; tocar el sonido que suena lo pausa. El estado va debajo del nombre, no a su lado, para que quepan los nombres largos.
  - Apagar el sonido (04.3), con la bajada del último minuto.
  - Aviso «No se pudo reproducir» con «Reintentar» (04.5).
  - Vista de noche (04.2n) con «Cambiar sonido».
  - Bloque del reloj con lo que falta para el apagado (04.4n).
  - El sonido se para cuando suena una alarma.
- Textos en español e inglés y `example/` con los sonidos reales.
