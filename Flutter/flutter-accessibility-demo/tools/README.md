# Как записывалось видео

Изолированный сеанс: виртуальный дисплей Xvfb `:77`, свои D-Bus, AT-SPI и speech-dispatcher,
звук идёт в отдельный «нулевой» выход PipeWire `a11y_sink`, поэтому ничего не звучит в колонках
и не мешает рабочему столу.

```sh
export A11Y_WORK=~/.cache/a11y-rec; mkdir -p $A11Y_WORK/orca-prefs
cp tools/orca-prefs/user-settings.conf $A11Y_WORK/orca-prefs/   # Orca без эха клавиш
flutter build web
cp -r /etc/speech-dispatcher $A11Y_WORK/speechd   # + DefaultLanguage "ru", AudioOutputMethod "pulse"
localedef -i ru_RU -f UTF-8 $A11Y_WORK/locale/ru_RU.UTF-8
pw-cli create-node adapter '{ factory.name=support.null-audio-sink node.name=a11y_sink media.class=Audio/Sink object.linger=true audio.position=[FL FR] }'
python3 -m http.server 8765 -d build/web &
for V in before after; do
  V=$V KEYS="Down Down b b b Return wait2 b Return wait3" dbus-run-session -- tools/session.sh tools/record.sh
done
tools/render.sh                 # субтитры из журнала Orca + сборка: render_orca/ (голос Orca), render_vosk/
cp $A11Y_WORK/render_orca/screen_reader_before_after_orca.mp4 submission/
# переозвучка голосом Vosk-TTS через VideoGenerator (narrate() из scripts/promo_short.py):
# каждая фраза после своего нажатия, длинные фразы держат стоп-кадр;
# комментарии (COMMENTS, женский голос) — на стоп-кадре с плашкой «Комментарий»
export VIDEOGEN=~/windows/Projects/Python/VideoGenerator/core
# сначала проверка всех фраз: ударения (videogen stress-qc) и обратное распознавание Vosk ASR
PYTHONPATH=$VIDEOGEN/src $VIDEOGEN/../.venv/bin/python tools/voice_qc.py $A11Y_WORK $A11Y_WORK/render_vosk
PYTHONPATH=$VIDEOGEN/src $VIDEOGEN/../.venv/bin/python tools/revoice_vosk.py $A11Y_WORK $A11Y_WORK/render_vosk submission
python3 tools/shots.py submission   # скриншоты при шрифте 16 и 32 px
```

Настройки Orca — `tools/orca-prefs/user-settings.conf` (выключено эхо клавиш, `enableKeyEcho: false`).

Без VideoGenerator переозвучку можно повторить с любым TTS: в `revoice_vosk.py` достаточно заменить
функцию `narrate(text)` — она должна вернуть путь к WAV с озвученной фразой.
