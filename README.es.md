<div align="center">

<img src="assets/atolon.svg" width="96" alt="">

# Atolon

**Shell de escritorio modular y personalizable para KDE Plasma 6, hecho con <a href="https://quickshell.org">Quickshell</a>.**

[![Última versión](https://img.shields.io/github/v/release/Agustinm28/Atolon?style=flat-square&label=versi%C3%B3n&color=2c9c97)](https://github.com/Agustinm28/Atolon/releases/latest)
[![KDE Plasma 6](https://img.shields.io/badge/KDE_Plasma-6-1d99f3?style=flat-square&logo=kde&logoColor=white)](https://kde.org/plasma-desktop/)
[![Wayland](https://img.shields.io/badge/Wayland-only-8a4fd6?style=flat-square&logo=wayland&logoColor=white)](https://wayland.freedesktop.org)
[![GPL-3.0](https://img.shields.io/badge/licencia-GPL--3.0-c67d5a?style=flat-square)](LICENSE)

[English](README.md) · **Español**

<img src="docs/images/atolon.webp" width="100%" alt="Tema Atolon con el menú de aplicaciones abierto">

</div>

Atolon reemplaza el panel de Plasma, el menú de aplicaciones y las notificaciones, y deja a Plasma las ventanas, el fondo y los widgets del escritorio. Se puede probar junto al panel que ya tenés, y se vuelve atrás con un comando.

**Estado:** en desarrollo, en uso diario por su autor en CachyOS, basada en Arch. En otras distribuciones no está probado.

## Los temas

Tres para empezar, cada uno con el color de la interfaz y el de acento a elección. **Atolon**, el de arriba, es azul profundo y agua.

<div align="center">

### Vidrio

Translúcido, con el fondo desenfocado detrás.

<img src="docs/images/glass.webp" width="100%" alt="Tema Vidrio con los controles rápidos abiertos">

### Arena

Claro, en tonos arena y terracota.

<img src="docs/images/sand.webp" width="100%" alt="Tema Arena con la ventana de configuración">

</div>

## Más de cerca

<table>
<tr>
<td width="50%" align="center"><img src="docs/images/layouts.webp" alt="Acomodar ventanas"><br><b>Acomodar ventanas</b><br>Meta+Z y se elige una zona</td>
<td width="50%" align="center"><img src="docs/images/notifications.webp" alt="Notificaciones y calendario"><br><b>Notificaciones y calendario</b><br>Uno al lado del otro o apilados, detrás del reloj</td>
</tr>
<tr>
<td width="50%" align="center"><img src="docs/images/islands.webp" alt="La barra, a tu manera"><br><b>La barra, a tu manera</b><br>Píldora, islas o ancho completo, en cualquier borde</td>
<td width="50%" align="center"><img src="docs/images/lock.webp" alt="Pantalla de bloqueo"><br><b>Pantalla de bloqueo</b><br>Y un inicio de sesión a juego, los dos opcionales</td>
</tr>
</table>

<sub>El estilo de las apps y las ventanas de las capturas usa <a href="https://github.com/paulmcauley/klassy">Klassy</a> y <a href="https://github.com/Bali10050/Darkly">Darkly</a>, que son opcionales.</sub>

## Funciones

**Barra**

- **Ventanas y apps:** apps fijadas, miniaturas en vivo, mensajes sin leer y progreso.
- **Bandeja y reloj:** los íconos de la bandeja en un cajón, o siempre a la vista.
- **Portapapeles:** historial con búsqueda y elementos fijados, con Meta+V.

**Menú de aplicaciones**

- **Carpetas:** se crean arrastrando una app sobre otra.
- **Búsqueda:** apps, ajustes y archivos, además de cuentas y conversiones.

**Sistema**

- **Controles rápidos:** Wi-Fi, Bluetooth, modo avión, luz nocturna, no molestar, modo de energía, brillo, volumen y multimedia.
- **Ventana de configuración:** también maneja el sonido, las pantallas, la red, el Bluetooth y la energía.
- **Bloqueo e inicio de sesión:** opcionales. Plasma y SDDM siguen comprobando la contraseña.

**Apariencia**

- **Colores del fondo de pantalla:** la interfaz y el acento pueden seguirlo.
- **Temas propios:** un tema es un archivo JSON chico.
- **Compartí tu diseño:** guardá tu aspecto en un archivo o usá el de otra persona.
- **Apps y ventanas:** pueden seguir los colores, la fuente y los íconos de Atolon.
- **Idiomas:** español, inglés, alemán, francés, italiano, portugués de Brasil y ruso. [Agregá o mejorá uno](CONTRIBUTING.md#translating).

## Requisitos

- Quickshell 0.3 o posterior, compilado para la versión de Qt instalada
- Plasma 6 (KWin, `libtaskmanager`, Kirigami y PowerDevil)
- NetworkManager, Python 3 y libnotify
- Opcionales: BlueZ (Bluetooth), power-profiles-daemon (modos de energía), SDDM (inicio de sesión) y ffmpeg (copias más chicas de los fondos en video). Lo que falte no se muestra
- Fuentes Inter y Material Symbols Rounded

## Instalación

```sh
git clone https://github.com/Agustinm28/Atolon.git
cd Atolon
./install.sh
```

Revisa las dependencias y, si falta alguna, muestra el comando para instalarla. Copia Atolon a `~/.local/share/atolon` y agrega el comando `atolon`, sin permisos de administrador. No cambia el panel de Plasma hasta que se lo pidas.

> **Al abrirlo por primera vez**, Atolon aplica su estilo a las apps y a las ventanas: colores, bordes, fuente e íconos. Antes guarda lo que tenías, y se apaga en Configuración → Aspecto del sistema.

```sh
atolon            # lo prueba junto al panel de Plasma
atolon replace    # reemplaza el panel de Plasma
atolon restore    # vuelve a Plasma
```

Para actualizar, usá Configuración → Actualizaciones, o `git pull` y otra vez `./install.sh`. Para quitarlo, `./install.sh --uninstall`: devuelve los paneles de Plasma y conserva los ajustes en `~/.config/atolon`.

En Arch también se puede armar un paquete, con `makepkg -si` dentro de `packaging/arch`. Antes de quitarlo con pacman hay que ejecutar `atolon restore`.

## ¿Es seguro probarlo?

- **Qué cambia al abrirse:** el estilo de las apps y las ventanas. Guarda lo que tenías, y cada parte tiene su interruptor en Configuración → Aspecto del sistema. También la ventana que pide la contraseña de administrador, que vuelve a ser la de Plasma cuando Atolon se cierra.
- **Qué no cambia hasta que se lo pidas:** el panel de Plasma, la pantalla de bloqueo y el inicio de sesión.
- **Cómo volver atrás:** `atolon restore` devuelve tus paneles, incluso si la barra no abre. Antes de reemplazarlos, copia la configuración de Plasma a `~/.config/atolon/backup/`.
- **Permisos:** la contraseña de administrador solo la piden el inicio de sesión, porque SDDM corre fuera de tu cuenta, y los botones que instalan paquetes del sistema.
- **A qué se conecta:** a GitHub, una vez por día, para buscar versiones nuevas; se puede apagar. Plasma descarga las cotizaciones al convertir monedas, y la tapa de la música viene de donde indique el reproductor. No junta datos.

## Uso

Sin instalar, el mismo comando está en `bin/atolon`.

La configuración se crea en `~/.config/atolon/config.json` y los cambios se aplican al guardar. Para usar otro archivo: `ATOLON_CONFIG=/ruta/config.json atolon`

También se puede cambiar desde la terminal:

```sh
atolon mode islands     # pill, islands, full
atolon position top     # bottom, top, left, right
atolon theme glass      # atolon, glass, sand
atolon autohide false
atolon menu             # abre o cierra el menú
```

El último comando sirve para asignar el menú a un atajo de teclado desde la Configuración de Plasma.

### Configuración

Se abre con el engranaje del menú, con el clic derecho en el botón de inicio o en una parte vacía de la barra, o por comando:

```sh
atolon settings
```

Los cambios se aplican al instante. Corre en un proceso aparte, así que no ocupa memoria mientras está cerrada. Los ajustes de un tema se guardan en `~/.config/atolon/themes/`, sin modificar el original; «Restablecer la apariencia» vuelve todo a los valores de fábrica.

El clic derecho en una parte vacía de la barra también abre el monitor del sistema, muestra el escritorio y activa el autoocultado.

#### Sistema

- **Sonido:** salida y entrada predeterminadas, volumen, conector, prueba de altavoces y nivel del micrófono, volumen y salida de cada aplicación, perfil de cada dispositivo y teclas de volumen.
- **Red:** estado y datos de la conexión, Wi-Fi, modo avión y conexiones guardadas (VPN incluidas) con dirección IP y DNS.
- **Bluetooth:** vincular, conectar y olvidar dispositivos, batería, visibilidad y códec de los de audio.
- **Energía:** modo de energía, tiempos para atenuar, apagar la pantalla, suspender y bloquear, y botón de encendido.
- **Pantallas:** posición (arrastrando los monitores), pantalla principal, resolución, frecuencia, escala, orientación, frecuencia variable, con exclusiones por app, y HDR. Los cambios se deshacen solos si no se confirman en 15 segundos o si se cierra la ventana.

Usan los mismos servicios que Plasma, así que los cambios valen para todo el sistema. Para lo menos frecuente, cada página abre la Configuración de Plasma.

### Actualizaciones

Las versiones se numeran `año.mes.día.N`, y N vuelve a 1 cada día: `2027.01.15.2` es la segunda del 15 de enero de 2027. Las tres primeras tenían el día antes que el mes. Configuración → Actualizaciones muestra la instalada y las novedades, y busca una vez por día en GitHub; se puede apagar.

«Actualizar» instala la versión nueva y reinicia la barra. Guarda la anterior en `~/.local/share/atolon.previous`: si la nueva no arranca, vuelve sola. Un paquete o una copia que corre desde el repositorio solo reciben el aviso.

Para publicar una versión, `packaging/release.py` calcula el número y anota las novedades en `releases.json`. Al subir ese cambio a `main`, GitHub Actions lo comprueba, crea la etiqueta y publica el Release, que es donde busca Atolon.

### Reemplazar el panel de Plasma

En Configuración → Inicio y Plasma, «Usar Atolon» guarda y quita los paneles de Plasma, inicia Atolon con la sesión y le pasa las teclas Meta, Meta+V y Meta+Z, las notificaciones, el historial del portapapeles y el progreso de copias. «Volver a Plasma» deja los paneles como estaban. El fondo, los widgets del escritorio y las ventanas no se tocan.

También se puede hacer desde una terminal, incluso si la barra no abre:

```sh
atolon replace
atolon restore
```

- Si Atolon no logra iniciarse, los paneles de Plasma no se tocan.
- Antes de cada reemplazo se copia la configuración de Plasma a `~/.config/atolon/backup/`.
- Los demás widgets del panel, como el clima o KDE Connect, no tienen equivalente en Atolon.
- Las notificaciones de apps que usan el portal, como algunas Flatpak, llegan a Atolon a partir del siguiente inicio de sesión.
- Sin instalar, usa la ruta actual del repositorio: si lo movés, hay que volver a Plasma y activarlo de nuevo.

### Ventanas y apps en la barra

La línea al final de la barra minimiza todas las ventanas; otro clic las devuelve. Si antes abrís una app, vuelve solo esa. Se apaga en Configuración → Barra.

Los botones responden hasta el borde de la pantalla: alcanza con llevar el puntero al borde y hacer clic, sin apuntar.

Arrastrar un ícono a lo largo de la barra lo cambia de lugar. El orden de las apps fijadas se guarda; el de las que solo están abiertas dura hasta que se cierran.

Al arrastrar un archivo desde otra app hasta un ícono de la barra:

- **Esperar encima** trae la ventana al frente, para soltarlo adentro. Con varias ventanas muestra las miniaturas, para elegir una de la misma manera.
- **Soltarlo sobre el ícono** lo abre con esa app, esté abierta o no.

Si la barra está oculta, aparece al llegar al borde.

### Menú de aplicaciones

- Se busca escribiendo directamente: flechas para elegir, Enter para abrir y Esc para volver o cerrar.
- Encuentra apps, páginas de la configuración de Atolon y del sistema, y archivos por su nombre en Documentos, Descargas, Escritorio, Imágenes, Videos y Música.
- También resuelve cuentas (`15% de 240`, `sqrt(16)`) y conversiones (`5 km a mi`, `20 usd a eur`); Enter copia el resultado. Para las monedas, Plasma descarga la cotización.
- Arrastrar una app fijada entre otras la reordena; soltarla sobre otra crea una carpeta. Las carpetas se abren flotando sobre el menú: adentro se edita el nombre y se reordenan las apps arrastrando; soltar una afuera la saca.
- El clic derecho permite fijar apps al menú o a la barra, y sacarlas de una carpeta.

### Acomodar ventanas

Meta+Z muestra los diseños (mitades, tercios, cuartos…) para la ventana activa. Se elige una zona con un clic o con las flechas y Enter; Esc cancela. En un monitor vertical, las zonas van una sobre otra. También se abre con `atolon tiles`. En Configuración → Ventanas se cambia o se quita el atajo, se eligen los diseños y se agrega una separación entre las ventanas.

### Pantalla de bloqueo

En Configuración → Bloqueo e inicio, «Usar la de Atolon» cambia el aspecto de la pantalla de bloqueo: fondo, reloj, usuario, música y colores del tema. Plasma sigue bloqueando la sesión y comprobando la contraseña, y si la de Atolon no carga, usa la suya. La primera vez hay que cerrar la sesión y volver a entrar; después se prende y se apaga al instante. «Vista previa» la muestra sin bloquear.

### Inicio de sesión

En la misma página, «Usar el de Atolon» instala un tema de SDDM con el mismo aspecto y elección de usuario y de sesión. SDDM corre fuera de tu cuenta, así que se copian ahí el fondo, la fuente y los colores: instalarlo, actualizarlo y quitarlo pide la contraseña de administrador. El tema anterior no se toca y vuelve al apagarlo. Si el de Atolon no carga, SDDM muestra su pantalla integrada. También copia a SDDM la configuración de monitores, para que no cambien de modo al entrar; al apagarlo vuelve la que tenía.

Si tu sistema usa otro inicio de sesión, como Plasma Login Manager, que no admite temas, aparece un botón que instala SDDM y lo deja elegido desde el próximo reinicio. El anterior no se quita y vuelve al apagarlo. Si tenías el ingreso automático activado, SDDM pide la contraseña igual. En Arch y Fedora se instala desde los repositorios del sistema.

«Mostrar el fondo mientras carga el escritorio» reemplaza la pantalla de carga de Plasma por el mismo fondo.

### Permisos de administrador

En la misma página, «Pedir la contraseña con la ventana de Atolon» reemplaza la ventana que aparece cuando una app necesita permisos. Viene activada. El sistema (polkit) sigue comprobando la contraseña, y Atolon no la guarda. Mientras está en uso se detiene `plasma-polkit-agent`; si Atolon se cierra o falla, vuelve a los pocos segundos. No cambia las ventanas de KWallet ni las de claves SSH, que son de otros programas.

### Bandeja

La flecha abre el drawer. El clic derecho sobre un ícono muestra su menú; el alfiler de arriba lo deja siempre visible en la barra. También se puede arrastrar el ícono del drawer a la barra para fijarlo, o de la barra al drawer (o a la flecha) para devolverlo; soltarlo en otro lugar no cambia nada.

### Controles rápidos

Los íconos de red y volumen abren el panel: Wi-Fi, Bluetooth, modo avión, luz nocturna, no molestar, perfil de energía, brillo por monitor, volumen y multimedia. Sobre esos íconos, la rueda cambia el volumen y el clic central silencia.

La luz nocturna queda encendida de forma permanente al activarla desde el panel. Si ya hay un horario configurado en Plasma, el botón solo lo suspende y lo reanuda.

### Indicador de volumen y brillo

Aparece sobre la barra al usar las teclas de volumen o del micrófono, y con la rueda sobre los íconos de red y volumen. Con las teclas de brillo aparece en los monitores que permiten ajustarlo, cada uno con su valor. Es independiente del de Plasma: si ves los dos, apagá el suyo con `kwriteconfig6 --file plasmarc --group OSD --key Enabled false` y reiniciá Plasma.

### Calendario y notificaciones

El clic en el reloj abre el calendario. De forma opcional, Atolon también puede recibir las notificaciones en lugar de Plasma, con avisos en pantalla e historial en ese mismo panel:

```sh
atolon notifications true    # las recibe Atolon
atolon notifications false   # vuelven a Plasma
```

- Solo un programa puede recibirlas a la vez, así que el comando reinicia `plasmashell`: el fondo y los paneles parpadean unos segundos, pero las ventanas siguen abiertas. Al devolverlas también se reinicia Atolon.
- Si Atolon se cierra con la opción activa, no hay avisos hasta que se vuelva a abrir o se reinicie `plasmashell`.
- Con «Iniciar con la sesión», Atolon arranca antes que Plasma y las recibe. Si Plasma se adelanta: `systemctl --user restart plasma-plasmashell`.
- Con «no molestar», los avisos van directo al historial, salvo los urgentes. Sobre una ventana a pantalla completa también se muestran solo los urgentes.
- El progreso de copias y descargas aparece como un aviso con botones para pausar y cancelar cuando Atolon reemplaza al panel; mientras tanto lo muestra Plasma.

### Portapapeles

Con el panel de Plasma reemplazado, Meta+V abre el historial, con búsqueda y elementos fijados. Es el mismo historial de Plasma (Klipper), así que se conserva al pasar de uno a otro. Elegir un elemento lo deja listo para pegar con Ctrl+V; Supr lo borra.

En Configuración se puede activar el guardado de imágenes y agregar un botón a la barra (módulo `clipboard`).

```sh
atolon clipboard
```

## Opciones principales

| Clave | Descripción |
|---|---|
| `bar.length` | Fracción del borde que ocupa la píldora; `0` la ajusta al contenido |
| `bar.thickness`, `bar.margin` | Grosor y separación del borde, en píxeles |
| `bar.iconSize`, `bar.itemSize`, `bar.glyphSize`, `bar.fontSize` | Tamaño de los íconos de las apps, los botones, los íconos del sistema y el texto; `0` los calcula a partir del grosor |
| `bar.spacing` | Separación entre elementos, en píxeles |
| `bar.screens` | Monitores donde se muestra (`["DP-3"]`); vacío, en todos |
| `bar.start`, `bar.center`, `bar.end` | Módulos de cada sección: `launcher`, `search`, `tasks`, `tray`, `clipboard`, `keyboard` (idioma del teclado), `battery` (batería de los dispositivos), `status`, `clock` |
| `bar.attention` | Con el autoocultado, la barra queda a la vista mientras una app pide atención |
| `bar.showDesktop` | Línea al final de la barra que muestra el escritorio |
| `tasks.previews` | Miniaturas en vivo de las ventanas al pasar el puntero, con controles si reproducen algo; sin ellas, el clic en un grupo muestra una lista |
| `tasks.onlyCurrentDesktop`, `tasks.onlyCurrentScreen` | Qué ventanas se muestran |
| `menu.icon` | Botón de inicio: `atolon`, `symbol:<nombre>` (Material Symbols), un ícono del sistema o la ruta de una imagen |
| `menu.width`, `menu.height`, `menu.columns` | Tamaño del menú y columnas de la cuadrícula |
| `menu.view` | `grid` o `list` para la sección "Todas" |
| `menu.pinned` | Ids de apps y carpetas: `{ "name": "Juegos", "apps": ["steam"] }` |
| `tray.modules` | Módulos que van dentro del desplegable de la bandeja: `clipboard`, `battery`, `keyboard` |
| `tray.visible` | Íconos de bandeja siempre a la vista |
| `live.sort` | Orden de los fondos animados: `name`, `added` (los más nuevos primero), `size` (los más pesados primero) o `type` |
| `battery.view` | Módulo de baterías: `icon` (un solo ícono) o `levels` (cada dispositivo con su nivel) |
| `quick.tiles` | Botones del panel y su orden: `wifi`, `bluetooth`, `airplane`, `nightlight`, `dnd`, `power` |
| `quick.brightness`, `quick.media` | Muestran el brillo y la tarjeta multimedia |
| `clock.time`, `clock.date`, `clock.weekStart` | Formatos del reloj y primer día de la semana |
| `notifications.position` | `bottom-right`, `bottom-left`, `top-right` o `top-left` |
| `notifications.panel` | Notificaciones en el panel del reloj: `side` (al lado del calendario) o `top` (arriba) |
| `notifications.panelStyle` | `separate` (dos paneles sueltos) o `joined` (uno solo, con una línea en el medio) |
| `notifications.timeout`, `notifications.maxPopups`, `notifications.history` | Segundos en pantalla, avisos simultáneos y tamaño del historial |
| `notifications.jobs` | Mostrar el progreso de copias y descargas |
| `osd.enabled`, `osd.allScreens` | Indicador al usar las teclas de volumen, y si aparece en todos los monitores o solo en el activo |
| `osd.brightness` | Indicador al usar las teclas de brillo |
| `lock.wallpaper`, `lock.blur`, `lock.time` | Fondo (vacío, el del escritorio), desenfoque y formato de la hora (vacío, el de la barra) de la pantalla de bloqueo |
| `lock.date`, `lock.avatar`, `lock.media`, `lock.actions` | Qué muestra la pantalla de bloqueo: fecha, foto, música, y suspender o cambiar de usuario |
| `authorization.enabled` | Pedir la contraseña de administrador con la ventana de Atolon |
| `language` | `es`, `en`, `de`, `fr`, `it`, `pt`, `ru` o vacío: el idioma del sistema (inglés si no hay traducción) |
| `color` | Color de la barra, los menús y los paneles (`#RRGGBB`); vacío, el del tema; `wallpaper`, el del fondo de pantalla; `plasma`, el elegido en Plasma |
| `accent` | Reemplaza el color de acento del tema, con los mismos valores |

La rueda avanza `scroll.step` píxeles por paso (160), multiplicados por `scroll.speed`, que también vale para el panel táctil.

## Memoria

`bin/atolon` inicia Quickshell con su asignador de memoria ajustado (`MALLOC_CONF`) y con el nombre `atolon`, que es como aparece en el monitor del sistema; la configuración figura como `atolon-settings`. Abrirlo con `qs -p` funciona igual, pero ocupa más.

Con dos monitores usa unos 65 MB propios al iniciar. Cerca de dos tercios son el piso de Qt y del controlador de video.

## Temas

| Tema | Estilo |
| --- | --- |
| `atolon` | El propio de Atolon: azul profundo y agua, con lo activo teñido de acento |
| `glass` | Translúcido, con el fondo desenfocado |
| `sand` | Claro, en tonos arena y terracota |

En **Apariencia → Colores** se eligen aparte el color de la interfaz (barra, menús y paneles) y el de acento, de la paleta o a medida. Valen para todos los temas, que conservan su transparencia y si son claros u oscuros.

Un tema es un JSON en `themes/` con los valores que cambian respecto de la base definida en `config/Theme.qml`. Para modificar uno sin tocar el repositorio, o crear uno nuevo, se usa `~/.config/atolon/themes/<nombre>.json`:

```json
{ "accent": "#ff8a65", "radius": 20 }
```

`indicator` elige la marca de las ventanas abiertas (`dot` o `line`) y `tint`, de 0 a 1, cuánto acento lleva lo que está activo.

Los colores con transparencia usan el formato `#AARRGGBB`.

### Apps y ventanas

**Aspecto del sistema → Seguir el estilo de Atolon** lleva el tema a las apps y a las ventanas. Cada parte tiene su interruptor:

- **Colores:** apps Qt y GTK y bordes de ventanas. Genera un esquema de Plasma llamado `Atolon`, que sigue al tema y al acento. La primera vez, Atolon toma el acento y el color de interfaz que ya tenías en Plasma, así que las apps y las carpetas los conservan; se cambian en Apariencia.
- **Bordes redondeados:** las ventanas con Klassy y los botones con Darkly.
- **Barras de título:** con Klassy, sin el ícono de la app y con botones livianos, que muestran el fondo al pasar el puntero.
- **Transparencia:** menús, barras y panel lateral de las apps con Darkly.

  Si faltan Klassy o Darkly, esas tres partes muestran un botón para instalarlos: en Arch desde AUR y en Fedora desde Copr. Al apagar el seguimiento vuelven el estilo y los bordes que había; los paquetes quedan instalados.
- **Tipografía:** la familia de Atolon; el tamaño se elige aparte.
- **Íconos:** carpetas y lugares propios con el color de acento, en un tema llamado `Atolon`. El resto viene de tus íconos, en su versión clara u oscura. Los símbolos son de [Material Symbols](https://github.com/google/material-design-icons) (Apache 2.0); `dev/icons.py` los vuelve a generar.

Viene todo encendido: se aplica la primera vez que inicia Atolon, que antes guarda lo que había. Al apagar una parte vuelve lo que había antes, y si se la cambia desde Plasma, Atolon lo respeta y deja de seguirla. Las apps abiertas pueden necesitar reabrirse.

La misma página cambia el fondo de pantalla, con doce hechos para Atolon, los íconos, el puntero y el texto de las apps. Esos cambios son los mismos que haría Plasma y no se deshacen solos.

## Estructura

- `bin/atolon`: el lanzador
- `install.sh`, `packaging/`: instalador y paquete para Arch
- `config/`: preferencias, tokens de diseño, medidas de la barra e idioma
- `i18n/`: traducciones; la clave de cada texto es el original en español
- `components/`: piezas visuales comunes
- `bar/`: la barra y sus módulos
- `menu/`: el menú de aplicaciones
- `tray/`: íconos y menús de la bandeja
- `quick/`: el panel de controles rápidos
- `calendar/`: el panel del reloj
- `notifications/`: avisos en pantalla y tarjetas
- `settings.qml`, `settings/`: la ventana de configuración
- `osd/`: el indicador de volumen y brillo en pantalla
- `clipboard/`: el historial del portapapeles
- `tiles/`: el selector de diseños de ventanas
- `lock/`: la pantalla de bloqueo, que carga Plasma en su propio proceso
- `authorization/`: la ventana que pide la contraseña de administrador
- `login/`: el inicio de sesión, un tema de SDDM que comparte el aspecto del bloqueo
- `services/`: catálogo de apps, fijados, audio, conexiones y estado compartido
- `platform/kde/`: única parte que depende de KDE (ventanas, íconos, sesión, reemplazo del panel, portapapeles, copias, sonido, pantallas, energía, brillo, luz nocturna y no molestar)

## Colaborar

Se agradecen los avisos de errores, las ideas, las traducciones y el código, en español o en inglés: [CONTRIBUTING.md](CONTRIBUTING.md) explica cómo.

## Agradecimientos

- [Quickshell](https://quickshell.org), con el que está hecho Atolon.
- [KDE](https://kde.org), por Plasma y los servicios que usa Atolon.
- [Inter](https://rsms.me/inter/) y [Material Symbols](https://github.com/google/material-design-icons), la fuente y los símbolos.

## Licencia

[GPL-3.0](LICENSE). Material Symbols tiene licencia Apache 2.0.
