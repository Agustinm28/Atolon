# Atolon

Shell de escritorio modular y personalizable para Linux, hecho con [Quickshell](https://quickshell.org). Por ahora funciona sobre KDE Plasma 6 en Wayland.

**Estado:** en desarrollo. Incluye el sistema de temas, la barra (ventanas, apps fijadas y reloj), el menú de aplicaciones y el drawer de bandeja. Faltan los controles rápidos y la configuración gráfica.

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
qs ipc -p /ruta/a/Atolon call atolon menu             # abre o cierra el menú
```

El último comando sirve para asignar el menú a un atajo de teclado desde la Configuración de Plasma.

### Menú de aplicaciones

- Se busca escribiendo directamente: flechas para elegir, Enter para abrir y Esc para volver o cerrar.
- Arrastrar una app fijada entre otras la reordena; soltarla sobre otra crea una carpeta. El nombre de la carpeta se edita dentro de ella.
- El clic derecho permite fijar apps al menú o a la barra, y sacarlas de una carpeta.

### Bandeja

La flecha abre el drawer. El clic derecho sobre un ícono muestra su menú; el alfiler de arriba lo deja siempre visible en la barra.

## Opciones principales

| Clave | Descripción |
|---|---|
| `bar.length` | Fracción del borde que ocupa la píldora; `0` la ajusta al contenido |
| `bar.thickness`, `bar.margin` | Grosor y separación del borde, en píxeles |
| `bar.screens` | Monitores donde se muestra (`["DP-3"]`); vacío, en todos |
| `bar.start`, `bar.center`, `bar.end` | Módulos de cada sección: `launcher`, `search`, `tasks`, `tray`, `clock` |
| `tasks.onlyCurrentDesktop`, `tasks.onlyCurrentScreen` | Qué ventanas se muestran |
| `menu.width`, `menu.height`, `menu.columns` | Tamaño del menú y columnas de la cuadrícula |
| `menu.view` | `grid` o `list` para la sección "Todas" |
| `menu.pinned` | Ids de apps y carpetas: `{ "name": "Juegos", "apps": ["steam"] }` |
| `tray.visible` | Íconos de bandeja siempre a la vista |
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
- `menu/`: el menú de aplicaciones
- `tray/`: íconos y menús de la bandeja
- `services/`: catálogo de apps, fijados y estado compartido
- `platform/kde/`: única parte que depende de KDE (ventanas, íconos, sesión y lanzamiento de apps)

## Licencia

GPL-3.0
