import re, sys, datetime as dt
import os; S=os.environ.get('A11Y_WORK', os.path.expanduser('~/.cache/a11y-rec'))
# VOICE=vosk — внизу кадра пометка о переозвучке (tools/revoice_vosk.py); иначе голос — сам Orca
VOICE=os.environ.get('VOICE','orca')
def show(txt):
    # слова как в журнале Orca; пунктуация расставлена одинаково для обеих версий,
    # заглавная после точки, без переноса «заголовок / 2»
    txt=re.sub(r'([^\s.,:]) (кнопка|неактивно|заголовок)\b', r'\1, \2', txt)
    txt=re.sub(r'([^\s.,:]) (кнопка|неактивно|заголовок)\b', r'\1, \2', txt)
    txt=re.sub(r'([^\s.]) (можно нажать)', r'\1. \2', txt)
    txt=re.sub(r'\b(?!заголовок\b|итого\b)([а-яёА-ЯЁ]+) (\d)', r'\1, \2', txt)
    txt=re.sub(r'(^|[.!?] )(\w)', lambda m: m[1]+m[2].upper(), txt)
    return re.sub(r'(\w) (\d)', r'\1\\h\2', txt)
KEYNAME={'Down':'↓  следующий элемент','b':'B  следующая кнопка','Return':'Enter  нажать'}
NOTES={
 'before':{5:'Enter нажат, но ничего не изменилось:\\Nкнопка не получает фокус', 7:'Enter снова не сработал:\\Nзаказ не оформлен'},
 'after':{5:'Количество выросло,\\Nдиктор сам сообщил итог', 7:'Результат объявлен голосом,\\Nне только цветом'},
}
def ts(t):
    t=max(t,0); h=int(t//3600); m=int(t%3600//60); s=t%60
    return f'{h}:{m:02d}:{s:05.2f}'
def build(v, dur):
    start=float(open(f'{S}/rec_{v}.start').read())
    day=dt.datetime.fromtimestamp(start).date()
    speech=[]
    for line in open(f'{S}/rec_{v}.orca.log', encoding='utf-8', errors='replace'):
        m=re.match(r"(\d\d):(\d\d):(\d\d\.\d+) - SPEECH OUTPUT: '(.*?)' \{", line)
        if not m: continue
        t=dt.datetime.combine(day, dt.time(int(m[1]),int(m[2]),0)).timestamp()+float(m[3])-start
        txt=m[4].strip()
        if t<0 or not txt: continue
        if speech and t-speech[-1][0]<0.4:
            if txt not in speech[-1][1]: speech[-1][1]+=' '+txt
        else: speech.append([t,txt])
    keys=[(float(a)-start,k) for a,k in (l.split() for l in open(f'{S}/rec_{v}.keys'))]
    title = 'ДО правки' if v=='before' else 'ПОСЛЕ правки'
    color = '&H004040E0&' if v=='before' else '&H0050A030&'
    out=[f"""[Script Info]
ScriptType: v4.00+
PlayResX: 1152
PlayResY: 900
WrapStyle: 0

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Title,Roboto,64,{color},&H00FFFFFF&,&H00000000&,&H00000000&,1,0,0,0,100,100,0,0,1,0,0,7,480,20,40,1
Style: Sub,Roboto,26,&H00B0B0B0&,&H00FFFFFF&,&H00000000&,&H00000000&,0,0,0,0,100,100,0,0,1,0,0,7,480,20,120,1
Style: Label,Roboto,28,&H00A0A0A0&,&H00FFFFFF&,&H00000000&,&H00000000&,0,0,0,0,100,100,0,0,1,0,0,7,480,20,0,1
Style: Key,Roboto,40,&H0000D0FF&,&H00FFFFFF&,&H00000000&,&H00000000&,1,0,0,0,100,100,0,0,1,0,0,7,480,20,0,1
Style: Speech,Roboto,46,&H00FFFFFF&,&H00FFFFFF&,&H00000000&,&H00000000&,1,0,0,0,100,100,0,0,1,0,0,7,480,40,0,1
Style: Note,Roboto,34,{color},&H00FFFFFF&,&H00000000&,&H00000000&,1,0,0,0,100,100,0,0,1,0,0,7,480,20,0,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text"""]
    E=lambda a,b,st,txt: out.append(f'Dialogue: 0,{ts(a)},{ts(b)},{st},,0,0,0,,{txt}')
    E(0,dur,'Title',title)
    E(0,dur,'Sub','Экранный диктор Orca, Chromium, Flutter Web.\\NСценарий: добавить порцию и оформить заказ.')
    E(0,dur,'Label','{\\pos(480,230)}Нажата клавиша')
    E(0,dur,'Label','{\\pos(480,370)}Диктор говорит')
    for i,(t,k) in enumerate(keys):
        end = keys[i+1][0] if i+1<len(keys) else dur
        E(t,end,'Key','{\\pos(480,275)}'+KEYNAME.get(k,k)+f'{{\\fs26\\c&H00A0A0A0&\\b0}}   нажатие {i+1} из {len(keys)}')
    # нажатия, после которых диктор промолчал (Enter в версии «до»)
    silent=[k for k,_ in keys if not any(k<=t<=k+1.5 for t,_ in speech)]
    nextkey=lambda t: min([k for k,_ in keys if k>t+0.05]+[dur])
    for i,(t,txt) in enumerate(speech):
        end = min([speech[i+1][0] if i+1<len(speech) else dur]+[k for k in silent if k>t])
        E(t,end,'Speech','{\\pos(480,415)\\q0}«'+show(txt)+'»')
    for k in silent:
        E(k+0.3,nextkey(k),'Speech','{\\pos(480,415)\\c&H00808080&\\i1}— тишина —')
    if VOICE=='vosk':
        E(0,dur,'Label','{\\pos(480,835)\\fs24}Фразы и их моменты — из журнала Orca. Голос Orca (espeak)\\Nпереозвучен Vosk-TTS; на длинных фразах — стоп-кадр.')
    for idx,note in NOTES[v].items():
        t=keys[idx][0]+1.2 if idx<len(keys) else keys[-1][0]
        E(t, nextkey(keys[idx][0]),'Note','{\\pos(480,640)}'+note)  # гаснет со следующим нажатием
    open(f'{S}/subs_{v}.ass','w').write('\n'.join(out)+'\n')
    print(v, [(round(t,1),x) for t,x in speech])
for v in ['before','after']:
    import subprocess
    d=float(subprocess.check_output(['ffprobe','-v','error','-show_entries','format=duration','-of','csv=p=0',f'{S}/rec_{v}.mkv']))
    build(v,d)
