#!/bin/bash
# Isolated a11y session: Xvfb display :77, own dbus/at-spi/speechd, audio -> a11y_sink.
S=${A11Y_WORK:-$HOME/.cache/a11y-rec}
export XDG_RUNTIME_DIR=$S/rt; mkdir -p $XDG_RUNTIME_DIR; chmod 700 $XDG_RUNTIME_DIR
export DISPLAY=:77
export PULSE_SERVER=unix:/run/user/1000/pulse/native
export PULSE_SINK=a11y_sink
export LOCPATH=$S/locale LANGUAGE=ru LANG=ru_RU.UTF-8
export GTK_MODULES=gail:atk-bridge NO_AT_BRIDGE=0 ACCESSIBILITY_ENABLED=1
pgrep -f "Xvfb :77" >/dev/null || (Xvfb :77 -screen 0 432x900x24 -nolisten tcp >/dev/null 2>&1 &)
sleep 1
/usr/libexec/at-spi-bus-launcher --launch-immediately >$S/atspi.log 2>&1 &
sleep 1
rm -rf $XDG_RUNTIME_DIR/speech-dispatcher
speech-dispatcher -s -t 0 -C $S/speechd >$S/speechd.log 2>&1 &
SPD=$!
for i in $(seq 50); do [ -S $XDG_RUNTIME_DIR/speech-dispatcher/speechd.sock ] && break; sleep 0.2; done; sleep 1
trap "kill $SPD 2>/dev/null; pkill -f \"$S/speechd/modules\"" EXIT
echo "session up; dbus=$DBUS_SESSION_BUS_ADDRESS"
"$@"
