# Atolon

Shell de escritorio modular y personalizable para Linux, hecho con [Quickshell](https://quickshell.org). Por ahora funciona sobre KDE Plasma 6 en Wayland.

**Estado:** en desarrollo. Incluye el sistema de temas, la barra (ventanas, apps fijadas y reloj), el menú de aplicaciones, el drawer de bandeja y los controles rápidos. Faltan las notificaciones y la configuración gráfica.

## Requisitos

- Quickshell 0.3 o posterior, compilado para la versión de Qt instalada
- Plasma 6 (KWin, `libtaskmanager`, Kirigami y PowerDevil)
- PipeWire, NetworkManager, BlueZ y power-profiles-daemon para los controles rápidos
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

### Controles rápidos

Los íconos de red y volumen abren el panel: Wi-Fi, Bluetooth, modo avión, luz nocturna, no molestar, perfil de energía, brillo por monitor, volumen y multimedia. Sobre esos íconos, la rueda cambia el volumen y el clic central silencia.

La luz nocturna queda encendida de forma permanente al activarla desde el panel. Si ya hay un horario configurado en Plasma, el botón solo lo suspende y lo reanuda.

## Opciones principales

| Clave | Descripción |
|---|---|
| `bar.length` | Fracción del borde que ocupa la píldora; `0` la ajusta al contenido |
| `bar.thickness`, `bar.margin` | Grosor y separación del borde, en píxeles |
| `bar.screens` | Monitores donde se muestra (`["DP-3"]`); vacío, en todos |
| `bar.start`, `bar.center`, `bar.end` | Módulos de cada sección: `launcher`, `search`, `tasks`, `tray`, `status`, `clock` |
| `tasks.onlyCurrentDesktop`, `tasks.onlyCurrentScreen` | Qué ventanas se muestran |
| `menu.width`, `menu.height`, `menu.columns` | Tamaño del menú y columnas de la cuadrícula |
| `menu.view` | `grid` o `list` para la sección "Todas" |
| `menu.pinned` | Ids de apps y carpetas: `{ "name": "Juegos", "apps": ["steam"] }` |
| `tray.visible` | Íconos de bandeja siempre a la vista |
| `quick.tiles` | Botones del panel y su orden: `wifi`, `bluetooth`, `airplane`, `nightlight`, `dnd`, `power` |
| `quick.brightness`, `quick.media` | Muestran el brillo y la tarjeta multimedia |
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
- `quick/`: el panel de controles rápidos
- `services/`: catálogo de apps, fijados, audio, conexiones y estado compartido
- `platform/kde/`: única parte que depende de KDE (ventanas, íconos, sesión, brillo, luz nocturna y no molestar)

## Licencia

GPL-3.0
