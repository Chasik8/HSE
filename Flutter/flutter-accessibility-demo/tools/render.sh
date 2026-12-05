#!/bin/bash
# Сборка роликов из записей rec_{before,after}.mkv: экран + панель с субтитрами справа.
#   $A11Y_WORK/render_orca/ — голос самого Orca (espeak), как записано;
#   $A11Y_WORK/render_vosk/ — та же картинка с пометкой о переозвучке, вход для revoice_vosk.py.
set -e
S=${A11Y_WORK:-$HOME/.cache/a11y-rec}
cd "$(dirname "$0")"
for VOICE in orca vosk; do
  mkdir -p $S/render_$VOICE
  VOICE=$VOICE A11Y_WORK=$S python3 make_subs.py
  for V in before after; do
    ffmpeg -loglevel error -y -i $S/rec_$V.mkv -filter_complex \
      "[0:v]pad=1152:900:0:0:color=0x1E1E24,drawbox=x=432:y=0:w=2:h=900:color=0x55555F:t=fill,ass=$S/subs_$V.ass[v]" \
      -map "[v]" -map 0:a -c:v libx264 -crf 20 -preset medium -pix_fmt yuv420p -r 25 -c:a aac -b:a 128k \
      $S/render_$VOICE/screen_reader_$V.mp4
  done
done
ffmpeg -loglevel error -y -i $S/render_orca/screen_reader_before.mp4 -i $S/render_orca/screen_reader_after.mp4 \
  -filter_complex '[0:v][0:a][1:v][1:a]concat=n=2:v=1:a=1[v][a0];[a0]loudnorm=I=-16:TP=-1.5[a]' -map '[v]' -map '[a]' \
  -c:v libx264 -crf 20 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k -ar 48000 \
  -movflags +faststart $S/render_orca/screen_reader_before_after_orca.mp4
