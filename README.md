# Atolon

Shell de escritorio modular y personalizable para Linux, hecho con [Quickshell](https://quickshell.org). Por ahora funciona sobre KDE Plasma 6 en Wayland.

**Estado:** primera etapa. Incluye el sistema de temas y la barra (ventanas, lanzadores fijados y reloj). Los botones de inicio y búsqueda abren KRunner hasta que exista el menú de aplicaciones propio.

## Requisitos

- Quickshell 0.3 o posterior, compilado para la versión de Qt instalada
- Plasma 6 (KWin, `libtaskmanager` y Kirigami)
- Fuentes Inter y Material Symbols Rounded

## Uso

```sh
qs -p /ruta/a/Atolon
```

La configuración se crea en `~/.config/atolon/config.json` y los cambios se aplican al guardar. Para usar otro archivo: `ATOLON_CONFIG=/ruta/config.json qs -p .`

También se puede cambiar desde la terminal:

```sh
qs ipc -p /ruta/a/Atolon call atolon mode islands     # pill, islands, full
qs ipc -p /ruta/a/Atolon call atolon position top     # bottom, top, left, right
qs ipc -p /ruta/a/Atolon call atolon theme glass      # windows11, minimal, glass
qs ipc -p /ruta/a/Atolon call atolon autohide false
```

## Opciones principales

| Clave | Descripción |
|---|---|
| `bar.length` | Fracción del borde que ocupa la píldora; `0` la ajusta al contenido |
| `bar.thickness`, `bar.margin` | Grosor y separación del borde, en píxeles |
| `bar.screens` | Monitores donde se muestra (`["DP-3"]`); vacío, en todos |
| `bar.start`, `bar.center`, `bar.end` | Módulos de cada sección: `launcher`, `search`, `tasks`, `clock` |
| `tasks.onlyCurrentDesktop`, `tasks.onlyCurrentScreen` | Qué ventanas se muestran |
| `accent` | Reemplaza el color de acento del tema |

## Temas

Un tema es un JSON en `themes/` con los valores que cambian respecto de la base definida en `config/Theme.qml`. Para modificar uno sin tocar el repositorio, o crear uno nuevo, se usa `~/.config/atolon/themes/<nombre>.json`:

```json
{ "accent": "#ff8a65", "radius": 20 }
```

Los colores con transparencia usan el formato `#AARRGGBB`.

## Estructura

- `config/`: preferencias y tokens de diseño
- `components/`: piezas visuales comunes
- `bar/`: la barra y sus módulos
- `platform/kde/`: única parte que depende de KDE para ventanas e íconos

## Licencia

GPL-3.0
