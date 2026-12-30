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
files="assets authorization bar bin calendar clipboard components config i18n lock login menu notifications osd platform quick services settings themes tiles tray LICENSE releases.json settings.qml shell.qml"

say() { printf "%s\n" "$@"; }
# Primero en español y después en inglés: se muestra el idioma del sistema.
case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in es*) tr() { printf %s "$1"; } ;; *) tr() { printf %s "$2"; } ;; esac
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
            networkmanager python libnotify || true)
    else
        for tool in qs python3 qdbus6 kstart kscreen-doctor kwriteconfig6 nmcli notify-send systemctl; do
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
        say "$(tr "Faltan dependencias. Instalalas y volvé a intentar:" "Some dependencies are missing. Install them and try again:")" "" >&2
        say "  sudo pacman -S --needed $missing" >&2
    else
        say "$(tr "Faltan: $missing" "Missing: $missing")" >&2
    fi
    exit 1
}

# Nunca borra una carpeta que no sea una instalación de Atolon.
ours() { [ -f "$1/shell.qml" ] && [ -x "$1/bin/atolon" ]; }

install_files() {
    [ "$root" != "$target" ] || fail "$(tr "esta ya es la copia instalada; ejecutá install.sh desde el repositorio" "this is the installed copy; run install.sh from the repository")"
    if [ -e "$target" ] && ! ours "$target"; then
        fail "$(tr "$target ya existe y no es Atolon" "$target already exists and is not Atolon")"
    fi
    if [ -e "$link" ] || [ -L "$link" ]; then
        [ "$(readlink "$link")" = "$target/bin/atolon" ] || fail "$(tr "$link ya existe y no es de Atolon" "$link already exists and does not belong to Atolon")"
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
        say "$(tr "Atolon quedó instalado en $target" "Atolon was installed in $target")"
        python3 -B "$target/platform/kde/session.py" register
        case ":$PATH:" in
            *":$HOME/.local/bin:"*) atolon=atolon ;;
            *) atolon=$link ;;
        esac
        say "" "$(tr "Para probarlo junto al panel de Plasma:   " "To try it next to the Plasma panel:   ")$atolon" \
            "$(tr "Para reemplazar el panel de Plasma:       " "To replace the Plasma panel:          ")$atolon replace" \
            "$(tr "Para volver a Plasma:                     " "To go back to Plasma:                 ")$atolon restore"
        ;;
    --uninstall)
        ours "$target" || fail "$(tr "Atolon no está instalado en $target" "Atolon is not installed in $target")"
        python3 -B "$target/platform/kde/session.py" unregister
        rm -rf "$target" "$target.previous"
        [ "$(readlink "$link" 2>/dev/null)" != "$target/bin/atolon" ] || rm "$link"
        config=${XDG_CONFIG_HOME:-$HOME/.config}/atolon
        say "$(tr "Atolon se quitó. Tus ajustes siguen en $config" "Atolon was removed. Your settings are still in $config")"
        ;;
    --check)
        check
        say "$(tr "Están todas las dependencias" "All the dependencies are there")"
        ;;
    --stage)
        [ -n "${2:-}" ] || fail "$(tr "falta la carpeta" "the folder is missing")"
        stage "$2"
        ;;
    *)
        tr "$(sed -n '2,6s/^# \{0,1\}//p' "$0")" "Installs Atolon for the current user, without administrator permissions.
  ./install.sh               installs or updates
  ./install.sh --uninstall   goes back to Plasma and removes Atolon; keeps the settings
  ./install.sh --check       only checks the dependencies
  ./install.sh --stage DIR   copies the files to DIR, to build a package"
        echo
        [ "$1" = --help ] || exit 2
        ;;
esac
