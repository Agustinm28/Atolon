#!/bin/sh
# Detiene la ventana de contraseña de Plasma mientras Atolon muestra la suya: el
# sistema acepta una sola por sesión. Atolon deja abierta la entrada de este
# programa; cuando se corta, como sea que Atolon termine, vuelve la de Plasma.
unit=plasma-polkit-agent.service
dir="${XDG_RUNTIME_DIR:?}/atolon"

systemctl --user cat "$unit" >/dev/null 2>&1 && mkdir -p "$dir" || { echo failed; exit 1; }
exec 3<&0 9>"$dir/authorization.lock"
# Compartido: al recargar Atolon, el que llega convive con el que se va.
flock -s 9

# En su propia sesión, para que no se cierre junto con este.
setsid sh -c '
    cat <&3
    flock -u 9
    # Si Atolon se está reiniciando, el nuevo toma el lugar y no hay nada que devolver.
    sleep 3
    flock -n -x 9 || exit 0
    # Al cerrar la sesión tampoco.
    systemctl --user -q is-active graphical-session.target || exit 0
    systemctl --user reset-failed "$1"
    systemctl --user restart "$1"
' sh "$unit" >/dev/null 2>&1 &

systemctl --user stop "$unit" || { echo failed; exit 1; }
echo ready
wait
