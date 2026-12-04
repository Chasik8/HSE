import json, os, shutil, sys
from playwright.sync_api import sync_playwright
import os; S=os.environ.get('A11Y_WORK', os.path.expanduser('~/.cache/a11y-rec')); OUT=sys.argv[1]
def run(fs, shots):
    d=f'{S}/profile-{fs}'; shutil.rmtree(d, ignore_errors=True); os.makedirs(d+'/Default')
    json.dump({"webkit":{"webprefs":{"default_font_size":fs}}}, open(d+'/Default/Preferences','w'))
    with sync_playwright() as p:
        c = p.chromium.launch_persistent_context(d, executable_path='/usr/bin/chromium', viewport={'width':412,'height':860})
        pg = c.new_page()
        for v,name,w,h,scroll in shots:
            pg.set_viewport_size({'width':w,'height':h})
            pg.goto(f'http://localhost:8765/?v={v}'); pg.wait_for_timeout(3500)
            if scroll:
                pg.mouse.move(w/2,h/2); pg.mouse.wheel(0,2000); pg.wait_for_timeout(800)
            pg.screenshot(path=f'{OUT}/{name}.png')
            print(name, pg.evaluate("getComputedStyle(document.documentElement).fontSize"))
        c.close()
run(16, [('before','before_text100',412,860,False),('after','after_text100',412,860,False)])
run(32, [('before','before_text200',412,860,False),('after','after_text200',412,860,False),
         ('after','after_text200_small_top',360,640,False),('after','after_text200_small_scrolled',360,640,True)])
