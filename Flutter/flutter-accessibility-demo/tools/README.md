# Как записывалось видео

Изолированный сеанс: виртуальный дисплей Xvfb `:77`, свои D-Bus, AT-SPI и speech-dispatcher,
звук идёт в отдельный «нулевой» выход PipeWire `a11y_sink`, поэтому ничего не звучит в колонках
и не мешает рабочему столу.

```sh
export A11Y_WORK=~/.cache/a11y-rec; mkdir -p $A11Y_WORK
cp -r /etc/speech-dispatcher $A11Y_WORK/speechd   # + DefaultLanguage "ru", AudioOutputMethod "pulse"
localedef -i ru_RU -f UTF-8 $A11Y_WORK/locale/ru_RU.UTF-8
pw-cli create-node adapter '{ factory.name=support.null-audio-sink node.name=a11y_sink media.class=Audio/Sink object.linger=true audio.position=[FL FR] }'
python3 -m http.server 8765 -d build/web &
for V in before after; do
  V=$V KEYS="Down Down b b b Return wait2 b Return wait3" dbus-run-session -- tools/session.sh tools/record.sh
done
python3 tools/make_subs.py      # субтитры из журнала Orca
# переозвучка голосом Vosk-TTS по журналу Orca через VideoGenerator (narrate из scripts/promo_short.py);
# исходные mp4 с голосом espeak лежат в <src>, длинные фразы держат стоп-кадр
PYTHONPATH=$VIDEOGEN/src $VIDEOGEN/../.venv/bin/python tools/revoice_vosk.py $A11Y_WORK <src> submission
python3 tools/shots.py submission   # скриншоты при шрифте 16 и 32 px
```

В настройках Orca (`orca-prefs/user-settings.conf`) выключено эхо клавиш (`enableKeyEcho: false`).
