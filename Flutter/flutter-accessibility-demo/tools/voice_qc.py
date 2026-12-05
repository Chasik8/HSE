"""Проверка озвучки перед сборкой ролика — те же проверки, что в VideoGenerator.

1. Ударения и «проглоченные» звуки: videogen stress-qc (SHORTS_FORMAT.md §9) —
   ударения Vosk против ruaccent, плюс битые записи словаря Vosk (dict-drop).
   Исправления — в VideoGenerator/core/assets/tts/stress_ru.yaml или «+» в тексте.
2. Разборчивость: каждая реплика синтезируется (кеш TTS VideoGenerator) и
   распознаётся обратно Vosk ASR (vosk-model-small-ru); WER выше порога — ошибка.

Запуск интерпретатором VideoGenerator:
  VideoGenerator/.venv/bin/python tools/voice_qc.py <A11Y_WORK> <render_vosk>
Код возврата 1 — есть проблемы.
"""
import json, re, subprocess, sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import revoice_vosk as R

ASR_MODEL = Path.home() / '.cache/vosk/vosk-model-small-ru-0.22'
MAX_WER = 0.15
# ASR пишет «итого» как «и того»: это не ошибка синтеза
ASR_SAME = {'и того': 'итого', 'не активно': 'неактивно', 'энтер': 'энтер'}


def norm(s):
    s = s.lower().replace('ё', 'е').replace('+', '')
    for a, b in ASR_SAME.items(): s = s.replace(a, b)
    return re.sub(r'[^а-я ]', ' ', s).split()


def wer(ref, hyp):
    a, b = norm(ref), norm(hyp)
    d = list(range(len(b) + 1))
    for i, x in enumerate(a, 1):
        p, d[0] = d[0], i
        for j, y in enumerate(b, 1):
            p, d[j] = d[j], min(d[j] + 1, d[j - 1] + 1, p + (x != y))
    return d[-1] / max(1, len(a))


def asr(model, wav):
    import vosk
    pcm = subprocess.run(['ffmpeg', '-v', 'error', '-i', str(wav), '-ac', '1', '-ar', '16000', '-f', 's16le', '-'],
                         capture_output=True, check=True).stdout
    r = vosk.KaldiRecognizer(model, 16000)
    for i in range(0, len(pcm), 8000): r.AcceptWaveform(pcm[i:i + 8000])
    return json.loads(r.FinalResult())['text']


def stress(lines):
    sys.path.insert(0, str(R.VG / 'src'))
    from videogen.tts import stress as S
    from videogen.tts.pronunciation import clean_narration
    from videogen.tts.stress_qc import Line, Reference, compare_line, dict_drop_findings
    from videogen.tts.vosk_tts import vosk_text
    sdict = S.load_stress_dict()
    ls = []
    for n, (voice, text) in enumerate(lines):
        t = ' '.join(clean_narration(text, language='ru').split())
        ls.append(Line('a11y', f'{n:02d}', t, vosk_text(t)))
    entries = S.load_vosk_entries({w for ln in ls for w in S.vosk_words(ln.spoken)}, S.vosk_dictionary_path())
    ref, found = Reference(), []
    try:
        for ln in ls:
            fs, _ = compare_line(ln, ref.accent(ln.spoken.replace('+', '')), entries, sdict, ref.omographs())
            found += fs
    finally:
        ref.save()
    return found + dict_drop_findings(ls, entries, sdict)


def main():
    R.setup(sys.argv[1:3])
    lines = list(dict.fromkeys(R.all_lines()))
    bad = 0
    print(f'== ударения ({len(lines)} реплик)')
    for f in stress(lines):
        d = getattr(f, '__dict__', {})
        sev = d.get('severity', '?')
        print(f'  {sev:7} {d.get("kind")}: {d.get("word")}  Vosk «{d.get("tts")}»  эталон «{d.get("ref")}»  исправление: {d.get("fix")}  в «{d.get("line", "")[:60]}»')
        if sev in ('high', 'medium'): bad += 1
    print('== обратное распознавание')
    import vosk
    vosk.SetLogLevel(-1)
    m = vosk.Model(str(ASR_MODEL))
    for voice, text in lines:
        hyp = asr(m, R.narrate(text, voice))
        w = wer(text, hyp)
        ok = w <= MAX_WER
        bad += not ok
        print(f'  {"OK  " if ok else "FAIL"} {w:.2f} {voice:17} {text}\n{"":10}ASR: {hyp}')
    print('ИТОГ:', 'проблем нет' if not bad else f'проблем: {bad}')
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
