"""Переозвучка роликов голосом Vosk-TTS вместо espeak (подход promo_short.py из VideoGenerator).

Реплики и моменты их начала берутся из журнала Orca (как в make_subs.py), текст
переводится в произносимый вид (числа, ₽) и озвучивается через narrate() VideoGenerator
(кеш TTS, clean_narration, словарь ударений). Ролик режется на куски по нажатиям клавиш, вызвавшим реплику;
если реплика длиннее своего куска, последний кадр куска держится стоп-кадром, пока
она не договорится. Ничего не обрезается и не ускоряется.

Запуск интерпретатором VideoGenerator (VIDEOGEN=путь к VideoGenerator/core; без него замените narrate()):
  VideoGenerator/.venv/bin/python tools/revoice_vosk.py <папка с rec_*.start и rec_*.orca.log> <папка с mp4 из render.sh (render_vosk)> submission
"""
import datetime as dt, re, subprocess, sys
from pathlib import Path

import os, wave
S, SRC, OUT = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
VG = Path(os.environ.get('VIDEOGEN', Path.home() / 'windows/Projects/Python/VideoGenerator/core'))
VOICE, TAIL, FPS = 'vosk_ru_male_0', 0.45, 25
# что сказал Orca -> как это произносится
SPOKEN = {
    'Ваш заказ заголовок 2 можно нажать.': 'Ваш заказ. Заголовок два. Можно нажать.',
    'Ваш заказ. можно нажать.': 'Ваш заказ. Можно нажать.',
    'Капучино 300 мл, овсяное молоко 320 ₽ за порцию.':
        'Капучино, триста миллилитров, овсяное молоко, триста двадцать рублей за порцию.',
    'Убрать одну порцию кнопка неактивно. можно нажать.': 'Убрать одну порцию, кнопка, неактивно. Можно нажать.',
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

def run(cmd):
    r = subprocess.run([str(c) for c in cmd], capture_output=True, text=True)
    if r.returncode: sys.exit(r.stderr[-2000:])

def narrate(text):
    sys.path.insert(0, str(VG / 'src')); sys.path.insert(0, str(VG / 'scripts'))
    from promo_short import narrate as vg_narrate
    return vg_narrate(text, VOICE, 'ru')

def seconds(p):
    with wave.open(str(p)) as w: return w.getnframes() / w.getframerate()

def segment(src, a, b, wav, dur, out, delay=0.0):
    """Кусок [a, b) исходника; до dur — стоп-кадр; звук — wav через delay секунд (или тишина)."""
    hold = max(0.0, dur - (b - a))
    vf = f'trim=start={a:.3f}:end={b:.3f},setpts=PTS-STARTPTS,tpad=stop_mode=clone:stop_duration={hold:.3f},fps={FPS}'
    ain = ['-i', wav] if wav else ['-f', 'lavfi', '-i', 'anullsrc=r=22050:cl=mono']
    ms = int(delay * 1000)
    run(['ffmpeg', '-v', 'error', '-y', '-i', src, *ain, '-filter_complex',
         f'[0:v]{vf}[v];[1:a]aresample=48000,adelay={ms}:all=1,aformat=channel_layouts=stereo,apad,atrim=0:{dur:.3f}[a]',
         '-map', '[v]', '-map', '[a]', '-t', f'{dur:.3f}', '-c:v', 'libx264', '-preset', 'medium', '-crf', '20',
         '-pix_fmt', 'yuv420p', '-r', str(FPS), '-c:a', 'pcm_s16le', out])

def build(v, tmp):
    src = SRC / f'screen_reader_{v}.mp4'
    end = float(subprocess.check_output(['ffprobe', '-v', 'error', '-show_entries', 'format=duration',
                                         '-of', 'csv=p=0', src]))
    start = float((S / f'rec_{v}.start').read_text())
    keys = [float(l.split()[0]) - start for l in open(S / f'rec_{v}.keys')]
    items = speech(v)
    end = min(end, keys[-1] + 5.0)  # после последнего нажатия хватит 5 с, дальше тишина
    # кусок реплики начинается с нажатия клавиши, которое её вызвало: стоп-кадр
    # держит экран до следующего нажатия, а голос идёт с той же задержкой, что у Orca
    cut = []
    for t, _ in items:
        k = [x for x in keys if t - 1.5 <= x <= t]
        cut.append(max(k) - 0.04 if k else t)
    parts = [tmp / f'{v}_00.mkv']
    segment(src, 0, cut[0], None, cut[0], parts[0])
    total = cut[0]
    for i, (t, txt) in enumerate(items):
        a, b = cut[i], cut[i + 1] if i + 1 < len(items) else end
        say = spoken(txt); wav = narrate(say); delay = t - a
        last = 1.5 if i + 1 == len(items) else 0.0  # ролик не обрывается сразу после фразы
        dur = max(b - a, delay + seconds(wav) + TAIL + last)
        parts.append(tmp / f'{v}_{i + 1:02d}.mkv'); segment(src, a, b, wav, dur, parts[-1], delay)
        print(f'{v} {t:5.1f}s → {total + delay:5.1f}s  реплика {seconds(wav):3.1f}s, стоп-кадр {max(0, dur - (b - a)):3.1f}s  {say}')
        total += dur
    return parts

def main():
    import tempfile
    tmp = Path(tempfile.mkdtemp(prefix='revoice_'))
    allparts = []
    for v in ['before', 'after']:
        parts = build(v, tmp); allparts += parts
        concat(parts, OUT / f'screen_reader_{v}.mp4', tmp / f'{v}.txt')
    concat(allparts, OUT / 'screen_reader_before_after.mp4', tmp / 'all.txt')

def concat(parts, out, lst):
    lst.write_text(''.join(f"file '{p}'\n" for p in parts))
    run(['ffmpeg', '-v', 'error', '-y', '-f', 'concat', '-safe', '0', '-i', lst, '-c:v', 'copy',
         '-af', 'loudnorm=I=-16:TP=-1.5', '-c:a', 'aac', '-b:a', '160k', '-ar', '48000', '-movflags', '+faststart', out])

if __name__ == '__main__':
    main()
