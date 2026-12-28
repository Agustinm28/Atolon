#!/bin/sh
# Instala Atolon para el usuario actual, sin permisos de administrador.
#   ./install.sh               instala o actualiza
#   ./install.sh --uninstall   vuelve a Plasma y quita Atolon; conserva los ajustes
#   ./install.sh --check       solo revisa las dependencias
#   ./install.sh --stage DIR   copia los archivos a DIR, para armar un paquete
set -eu

root=$(dirname "$(readlink -f "$0")")
data=${XDG_DATA_HOME:-$HOME/.local/share}
target=$data/atolon
link=$HOME/.local/bin/atolon
files="assets bar bin calendar clipboard components config i18n lock login menu notifications osd platform quick services settings themes tiles tray LICENSE releases.json settings.qml shell.qml"

say() { printf "%s\n" "$@"; }
fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }

stage() {
    mkdir -p "$1"
    for item in $files; do
        cp -r "$root/$item" "$1/"
    done
    find "$1" -name __pycache__ -type d -prune -exec rm -r {} +
}

# Muestra lo que falta y cómo instalarlo; no instala nada por su cuenta.
check() {
    missing=
    if command -v pacman >/dev/null; then
        missing=$(pacman -T 'quickshell>=0.3' kwin plasma-workspace plasma-pa powerdevil kpipewire kirigami \
            kitemmodels kcoreaddons kconfig kde-cli-tools libkscreen systemsettings qt6-declarative qt6-tools \
            networkmanager python || true)
    else
        for tool in qs python3 qdbus6 kstart kscreen-doctor kwriteconfig6 nmcli systemctl; do
            command -v "$tool" >/dev/null || missing="$missing $tool"
        done
    fi
    # Las fuentes pueden estar instaladas a mano.
    fonts=$(fc-list : family)
    case "$fonts" in *Inter*) ;; *) missing="$missing inter-font" ;; esac
    case "$fonts" in *"Material Symbols Rounded"*) ;; *) missing="$missing ttf-material-symbols-variable" ;; esac
    missing=$(printf '%s ' $missing | sed 's/>=[^ ]*//g; s/ *$//')
    [ -z "$missing" ] && return
    if command -v pacman >/dev/null; then
        say "Faltan dependencias. Instalalas y volvé a intentar:" "" >&2
        say "  sudo pacman -S --needed $missing" >&2
    else
        say "Faltan: $missing" >&2
    fi
    exit 1
}

# Nunca borra una carpeta que no sea una instalación de Atolon.
ours() { [ -f "$1/shell.qml" ] && [ -x "$1/bin/atolon" ]; }

install_files() {
    [ "$root" != "$target" ] || fail "esta ya es la copia instalada; ejecutá install.sh desde el repositorio"
    if [ -e "$target" ] && ! ours "$target"; then
        fail "$target ya existe y no es Atolon"
    fi
    if [ -e "$link" ] || [ -L "$link" ]; then
        [ "$(readlink "$link")" = "$target/bin/atolon" ] || fail "$link ya existe y no es de Atolon"
    fi
    # Se arma aparte y se cambia al final: si algo falla, queda la versión anterior.
    # Esa queda guardada, para poder volver desde la configuración.
    rm -rf "$target.new"
    stage "$target.new"
    if [ -e "$target" ]; then
        rm -rf "$target.previous"
        mv "$target" "$target.previous"
    fi
    mv "$target.new" "$target"
    mkdir -p "$(dirname "$link")"
    ln -sfn "$target/bin/atolon" "$link"
}

case "${1:-}" in
    "")
        check
        install_files
        say "Atolon quedó instalado en $target"
        python3 -B "$target/platform/kde/session.py" register
        case ":$PATH:" in
            *":$HOME/.local/bin:"*) atolon=atolon ;;
            *) atolon=$link ;;
        esac
        say "" "Para probarlo junto al panel de Plasma:   $atolon" \
            "Para reemplazar el panel de Plasma:       $atolon replace" \
            "Para volver a Plasma:                     $atolon restore"
        ;;
    --uninstall)
        ours "$target" || fail "Atolon no está instalado en $target"
        python3 -B "$target/platform/kde/session.py" unregister
        rm -rf "$target" "$target.previous"
        [ "$(readlink "$link" 2>/dev/null)" != "$target/bin/atolon" ] || rm "$link"
        say "Atolon se quitó. Tus ajustes siguen en ${XDG_CONFIG_HOME:-$HOME/.config}/atolon"
        ;;
    --check)
        check
        say "Están todas las dependencias"
        ;;
    --stage)
        [ -n "${2:-}" ] || fail "falta la carpeta"
        stage "$2"
        ;;
    *)
        sed -n '2,6s/^# \{0,1\}//p' "$0"
        [ "$1" = --help ] || exit 2
        ;;
esac
