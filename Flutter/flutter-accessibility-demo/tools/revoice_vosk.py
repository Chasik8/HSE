"""Переозвучка роликов голосом Vosk-TTS вместо espeak.

Реплики и моменты их начала берутся из журнала Orca (как в make_subs.py), текст
переводится в произносимый вид (числа, ₽), синтезируется Vosk-TTS и ставится в то же
время. Если реплика не успевает до следующей, она ускоряется (speech_rate модели до 1.4, затем atempo до 1.35×), а остаток
обрывается с затуханием — так же, как диктор прерывает себя при следующем нажатии.

Запуск интерпретатором, где установлен vosk-tts (pip install vosk-tts soundfile numpy):
  python tools/revoice_vosk.py <папка с rec_*.start и rec_*.orca.log> submission
"""
import datetime as dt, re, subprocess, sys
from pathlib import Path
import numpy as np

S, OUT = Path(sys.argv[1]), Path(sys.argv[2])
SR = 22050
SPEAKER = 3  # vosk_ru_male_0
# что сказал Orca -> как это произносится
SPOKEN = {
    'Ваш заказ заголовок 2 можно нажать.': 'Ваш заказ. Заголовок два. Можно нажать.',
    'Ваш заказ. можно нажать.': 'Ваш заказ. Можно нажать.',
    'Капучино 300 мл, овсяное молоко 320 ₽ за порцию.':
        'Капучино, триста миллилитров, овсяное молоко, триста двадцать рублей.',
    'Убрать одну порцию кнопка неактивно. можно нажать.': 'Убрать одну порцию, кнопка, неактивно.',
    'Количество: 2, итого 640 ₽': 'Количество: два. Итого шестьсот сорок рублей.',
    'Заказ оформлен кнопка. Заказ оформлен: Капучино, 2 шт., 640 ₽':
        'Заказ оформлен, кнопка. Заказ оформлен: капучино, две штуки, шестьсот сорок рублей.',
    'Оформить кнопка. можно нажать.': 'Оформить, кнопка. Можно нажать.',
}

def speech(v):
    start = float((S / f'rec_{v}.start').read_text())
    day = dt.datetime.fromtimestamp(start).date()
    res = []
    for line in open(S / f'rec_{v}.orca.log', encoding='utf-8', errors='replace'):
        m = re.match(r"(\d\d):(\d\d):(\d\d\.\d+) - SPEECH OUTPUT: '(.*?)' \{", line)
        if not m: continue
        t = dt.datetime.combine(day, dt.time(int(m[1]), int(m[2]), 0)).timestamp() + float(m[3]) - start
        txt = m[4].strip()
        if t < 0 or not txt: continue
        if res and t - res[-1][0] < 0.4:
            if txt not in res[-1][1]: res[-1][1] += ' ' + txt
        else: res.append([t, txt])
    return res

def spoken(txt):
    s = SPOKEN.get(txt, txt)
    s = re.sub(r'\s*,?\s*\bкнопка\b', ', кнопка', s).lstrip(', ')
    return s[0].upper() + s[1:]

def tempo(a, f):
    if f <= 1.0: return a
    p = subprocess.run(['ffmpeg', '-loglevel', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-',
                        '-af', f'atempo={f:.3f}', '-f', 'f32le', '-'], input=a.astype(np.float32).tobytes(),
                       capture_output=True, check=True)
    return np.frombuffer(p.stdout, np.float32)

def main():
    from vosk_tts import Model, Synth
    synth = Synth(Model(model_name='vosk-model-tts-ru-0.9-multi'))
    for v in ['before', 'after']:
        video = OUT / f'screen_reader_{v}.mp4'
        dur = float(subprocess.check_output(['ffprobe', '-v', 'error', '-show_entries', 'format=duration',
                                             '-of', 'csv=p=0', video]))
        track = np.zeros(int(dur * SR) + SR, np.float32)
        items = speech(v)
        for i, (t, txt) in enumerate(items):
            say = spoken(txt)
            room = (items[i + 1][0] if i + 1 < len(items) else dur) - t - 0.15
            for rate in (1.0, 1.1, 1.2, 1.3, 1.4):  # сначала ускоряем саму модель
                a = synth.synth_audio(say, speaker_id=SPEAKER, speech_rate=rate).astype(np.float32) / 32768
                if len(a) / SR <= room: break
            f = min(1.35, max(1.0, len(a) / SR / room))
            a = tempo(a, f)
            n = min(len(a), int(room * SR))
            cut = n < len(a)
            a = a[:n].copy()
            if cut:
                k = min(n, int(0.12 * SR)); a[-k:] *= np.linspace(1, 0, k)
            p = int(t * SR); track[p:p + len(a)] += a
            print(f'{v} {t:5.1f}s  {len(a)/SR:4.1f}s/{room:4.1f}s  rate {rate} x{f:.2f}{" ОБРЕЗАНО" if cut else ""}  {say}')
        track = track[:int(dur * SR)]
        track *= 0.9 / max(1e-6, np.abs(track).max())
        wav = S / f'vosk_{v}.f32'
        wav.write_bytes(track.astype(np.float32).tobytes())
        tmp = OUT / f'screen_reader_{v}.vosk.mp4'
        subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', video, '-f', 'f32le', '-ar', str(SR), '-ac', '1',
                        '-i', wav, '-map', '0:v', '-map', '1:a', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '160k',
                        '-ar', '48000', '-ac', '2', '-af', 'loudnorm=I=-16:TP=-1.5', '-shortest', tmp], check=True)
        tmp.replace(video)
    subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', OUT / 'screen_reader_before.mp4',
                    '-i', OUT / 'screen_reader_after.mp4', '-filter_complex',
                    '[0:v][0:a][1:v][1:a]concat=n=2:v=1:a=1[v][a]', '-map', '[v]', '-map', '[a]',
                    '-c:v', 'libx264', '-preset', 'medium', '-crf', '20', '-pix_fmt', 'yuv420p',
                    '-c:a', 'aac', '-b:a', '160k', OUT / 'screen_reader_before_after.mp4'], check=True)

if __name__ == '__main__':
    main()
