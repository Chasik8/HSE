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
S = SRC = OUT = None  # задаются в main()
VG = Path(os.environ.get('VIDEOGEN', Path.home() / 'windows/Projects/Python/VideoGenerator/core'))
VOICE, TAIL, FPS = 'vosk_ru_male_0', 0.45, 25
# Голос комментатора: другой (женский), чтобы его не путали с диктором; в кадре —
# плашка «Комментарий». Говорит на стоп-кадре, исходное видео не сдвигается.
COMMENT_VOICE = 'vosk_ru_female_1'
FONT = '/usr/share/fonts/truetype/roboto/unhinted/RobotoTTF/Roboto-Bold.ttf'
# (секунда исходной записи, текст). Если в эту секунду ещё говорит диктор —
# комментарий ждёт конца его фразы. None — в самом конце ролика.
COMMENTS = {
    'before': [
        (1.40, 'Версия до правки. Перехожу по экрану клавишами, диктор читает каждый элемент.'),
        (16.55, 'Вот уже три кнопки, и ни одна не названа. Нажимаю Enter на плюсе.'),
        (21.60, 'Ничего не произошло. Порция по-прежнему одна.'),
        (None, 'Нажимаю Enter на «Оформить». Снова тишина, заказ не оформлен.'),
    ],
    'after': [
        (1.40, 'Версия после правки. Нажимаю те же клавиши.'),
        (None, 'Каждая кнопка названа, а результат диктор сказал вслух.'),
    ],
}
# что сказал Orca -> как это произносится
SPOKEN = {
    'Ваш заказ заголовок 2 можно нажать.': 'Ваш заказ. Заголовок два. Можно нажать.',
    'Ваш заказ. можно нажать.': 'Ваш заказ. Можно нажать.',
    'Капучино 300 мл, овсяное молоко 320 ₽ за порцию.':
        'Капучино, триста миллилитров, овс+яное молоко, триста двадцать рублей за порцию.',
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

def narrate(text, voice=None):
    sys.path.insert(0, str(VG / 'src')); sys.path.insert(0, str(VG / 'scripts'))
    from promo_short import narrate as vg_narrate
    return vg_narrate(text, voice or VOICE, 'ru')

def seconds(p):
    with wave.open(str(p)) as w: return w.getnframes() / w.getframerate()

def segment(src, a, b, wav, dur, out, delay=0.0, caption=None):
    """Кусок [a, b) исходника; до dur — стоп-кадр; звук — wav через delay секунд (или тишина).
    caption — текст комментария: плашка поверх правой панели."""
    hold = max(0.0, dur - (b - a))
    vf = f'trim=start={a:.3f}:end={b:.3f},setpts=PTS-STARTPTS,tpad=stop_mode=clone:stop_duration={hold:.3f},fps={FPS}'
    if caption:
        txt = out.with_suffix('.txt'); txt.write_text(wrap(caption, 28, 640), encoding='utf-8')
        # ниже красной подсказки (y 640–715), поверх нижней сноски
        vf += (",drawbox=x=456:y=724:w=680:h=176:color=0x2E2448@1:t=fill"
               f",drawtext=fontfile={FONT}:text='КОММЕНТАРИЙ':fontsize=20:fontcolor=0xC9B8FF:x=480:y=738"
               f",drawtext=fontfile={FONT}:textfile={txt}:fontsize=28:line_spacing=7:fontcolor=white:x=480:y=768")
    ain = ['-i', wav] if wav else ['-f', 'lavfi', '-i', 'anullsrc=r=22050:cl=mono']
    ms = int(delay * 1000)
    run(['ffmpeg', '-v', 'error', '-y', '-i', src, *ain, '-filter_complex',
         f'[0:v]{vf}[v];[1:a]aresample=48000,adelay={ms}:all=1,aformat=channel_layouts=stereo,apad,atrim=0:{dur:.3f}[a]',
         '-map', '[v]', '-map', '[a]', '-t', f'{dur:.3f}', '-c:v', 'libx264', '-preset', 'medium', '-crf', '20',
         '-pix_fmt', 'yuv420p', '-r', str(FPS), '-c:a', 'pcm_s16le', out])

def said(text):
    """Текст комментария для голоса: латиницу Vosk не читает, «+» — ударение (VideoGenerator)."""
    return text.replace('Enter', 'Энтер')

def wrap(text, size, px):
    """Перенос по ширине в пикселях (шрифт FONT размера size), не больше 3 строк."""
    from PIL import ImageFont
    f = ImageFont.truetype(FONT, size)
    lines, cur = [], ''
    for w in text.split():
        nxt = f'{cur} {w}'.strip()
        if cur and f.getlength(nxt) > px: lines.append(cur); cur = w
        else: cur = nxt
    lines.append(cur)
    assert len(lines) <= 3, f'комментарий длиннее трёх строк: {text}'
    return '\n'.join(lines)

def plan(v):
    """Куски ролика: ('src', a, b, текст диктора, задержка) и ('comment', t, текст)."""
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
    parts = [['src', 0.0, cut[0], None, 0.0]]
    for i, (t, txt) in enumerate(items):
        parts.append(['src', cut[i], cut[i + 1] if i + 1 < len(items) else end, spoken(txt), t - cut[i]])
    for ct, ctext in COMMENTS[v]:
        if ct is None:
            parts.append(['comment', end - 0.05, ctext]); continue
        j = max(k for k, p in enumerate(parts) if p[0] == 'src' and p[1] <= ct)
        _, a, b, say, delay = parts[j]
        ct = min(ct, b - 0.05)
        parts[j:j + 1] = [['src', a, ct, say, delay], ['comment', ct, ctext], ['src', ct, b, None, 0.0]]
    return src, parts

def build(v, tmp):
    src, pl = plan(v)
    out, total = [], 0.0
    for n, p in enumerate(pl):
        f = tmp / f'{v}_{n:02d}.mkv'
        if p[0] == 'comment':
            _, t, text = p
            wav = narrate(said(text), COMMENT_VOICE)
            last = 1.0 if n + 1 == len(pl) else 0.0
            dur = 0.35 + seconds(wav) + 0.6 + last
            segment(src, t, t + 0.04, wav, dur, f, 0.35, caption=text.replace('+', ''))
            print(f'{v} комментарий  {total:5.1f}s  {seconds(wav):3.1f}s  {text}')
        else:
            _, a, b, say, delay = p
            if b - a < 0.01: continue
            wav = narrate(say) if say else None
            dur = max(b - a, delay + seconds(wav) + TAIL) if wav else b - a
            segment(src, a, b, wav, dur, f, delay)
            if say: print(f'{v} диктор       {total + delay:5.1f}s  {seconds(wav):3.1f}s  {say}')
        out.append(f); total += dur
    return out

def all_lines():
    """Все тексты, которые озвучиваются: [(голос, текст)] — для tools/voice_qc.py."""
    res = []
    for v in ['before', 'after']:
        _, pl = plan(v)
        res += [(VOICE, p[3]) for p in pl if p[0] == 'src' and p[3]]
        res += [(COMMENT_VOICE, said(p[2])) for p in pl if p[0] == 'comment']
    return res

def setup(argv):
    global S, SRC, OUT
    S, SRC, OUT = Path(argv[0]), Path(argv[1]), Path(argv[2]) if len(argv) > 2 else None

def main():
    import tempfile
    setup(sys.argv[1:])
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
