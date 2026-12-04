#!/bin/bash
# Runs inside session.sh: Orca + Chromium app window, records screen+speech while pressing KEYS.
S=${A11Y_WORK:-$HOME/.cache/a11y-rec}
OUT=$S/rec_${V}
rm -rf $S/chrome-a11y; mkdir -p $S/chrome-a11y/Default
echo '{"translate":{"enabled":false},"translate_blocked_languages":["ru","en"]}' > $S/chrome-a11y/Default/Preferences
rm -f $S/orca.log
orca --replace -u $S/orca-prefs --debug-file $S/orca.log >$S/orca.out 2>&1 &
ORCA=$!
sleep 4
chromium --user-data-dir=$S/chrome-a11y --no-first-run --no-default-browser-check --password-store=basic \
  --force-renderer-accessibility --disable-features=Translate --lang=ru --window-position=0,0 --window-size=432,900 \
  --app="http://localhost:8765/?v=${V}" >$S/chrome.log 2>&1 &
CH=$!
sleep 8
xdotool mousemove 430 890 click 1; sleep 2; xdotool key Home; sleep 3
rm -f $OUT.keys; date +%s.%N > $OUT.start
ffmpeg -loglevel error -y -f x11grab -draw_mouse 0 -framerate 25 -video_size 432x900 -i :77 \
  -f pulse -server unix:/run/user/1000/pulse/native -i a11y_sink.monitor \
  -c:v libx264 -preset veryfast -crf 20 -pix_fmt yuv420p -c:a aac -b:a 128k $OUT.mkv &
FF=$!
sleep 1.5
for k in $KEYS; do
  case $k in
    wait*) sleep ${k#wait};;
    *) echo "$(date +%s.%N) $k" >> $OUT.keys; xdotool key $k; sleep ${STEP:-3};;
  esac
done
sleep 2
kill -INT $FF; wait $FF
cp $S/orca.log $OUT.orca.log
kill $CH; sleep 1; kill $ORCA; sleep 2; kill -9 $ORCA 2>/dev/null
