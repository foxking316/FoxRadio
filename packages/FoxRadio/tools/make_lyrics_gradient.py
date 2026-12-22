# -*- coding: utf-8 -*-
import os, re
from PIL import Image, ImageDraw, ImageFont, ImageFilter
# 包内工具：packages/FoxRadio/tools/make_lyrics_gradient.py
# 读取 ../assets/lrc/*.lrc，按行里的 @/assets/lyrics/... 路径输出
tool_dir = os.path.dirname(os.path.abspath(__file__))
package_root = os.path.dirname(tool_dir)
base = os.path.join(package_root, "assets", "lrc")
outdir = os.path.join(package_root, "assets", "lyrics")
W,HH=2000,150
H=HH*2
MAIN_FONT=r"C:\Windows\Fonts\msyhbd.ttc"
TRANS_FONT=r"C:\Windows\Fonts\msyh.ttc"
def fit_font(path, size, text, max_w=W-80):
    while size > 18:
        f=ImageFont.truetype(path, size)
        if f.getlength(text) <= max_w:
            return f
        size -= 2
    return ImageFont.truetype(path, 18)
SUN=[(255,79,216),(255,138,92),(255,230,109)]
CYAN=[(95,251,241),(120,180,255),(179,136,255)]

def lerp_grad(stops,t):
    n=len(stops)-1; f=t*n; i=min(int(f),n-1); u=f-i
    a=stops[i]; b=stops[i+1]
    return tuple(int(a[k]+(b[k]-a[k])*u) for k in range(3))

def gradient_rgba(stops,w,h):
    g=Image.new("RGBA",(w,h))
    px=g.load()
    for x in range(w):
        c=lerp_grad(stops,x/max(1,w-1))
        for y in range(h):
            px[x,y]=(c[0],c[1],c[2],255)
    return g

sun=gradient_rgba(SUN,W,HH)
cyan=gradient_rgba(CYAN,W,HH)

def mask_text(text,font,y):
    m=Image.new("L",(W,HH),0); tw=int(font.getlength(text)); x=(W-tw)//2
    ImageDraw.Draw(m).text((x,y),text,font=font,fill=255)
    return m,x

def draw_base(im, texts):
    d=ImageDraw.Draw(im)
    for text,font,y in texts:
        if not text: continue
        tw=int(font.getlength(text)); x=(W-tw)//2
        d.text((x,y),text,font=font,fill=(200,200,206,165),stroke_width=4,stroke_fill=(10,8,24,215))

def draw_sung(im, texts, grads):
    d=ImageDraw.Draw(im)
    for (text,font,y),grad in zip(texts,grads):
        if not text: continue
        m,x=mask_text(text,font,y)
        glow_mask=m.filter(ImageFilter.GaussianBlur(9))
        glow_mask=Image.eval(glow_mask, lambda v:int(v*0.45))
        glow=grad.copy(); glow.putalpha(glow_mask); im.alpha_composite(glow)
        d.text((x,y),text,font=font,fill=(0,0,0,0),stroke_width=4,stroke_fill=(10,8,24,225))
        fill=grad.copy(); fill.putalpha(m); im.alpha_composite(fill)

def render_lrc(lrcfile):
    p=os.path.join(base,lrcfile)
    lines=open(p,encoding="utf-8").read().splitlines()
    seen={}
    for ln in lines:
        m=re.match(r'^\[(\d+:\d+\.\d+)\](.*)$',ln)
        if not m: continue
        parts=m.group(2).split("||")
        if len(parts)<3: continue
        main,trans,img=parts[0],parts[1],parts[2]
        if not img or img in seen: continue
        seen[img]=True
        fm=fit_font(MAIN_FONT,48,main)
        texts=[]
        if trans:
            ft=fit_font(TRANS_FONT,36,trans)
            texts=[(main,fm,4),(trans,ft,80)]
        else:
            texts=[(main,fm,46)]
        top=Image.new("RGBA",(W,HH),(0,0,0,0)); draw_base(top,texts)
        bot=Image.new("RGBA",(W,HH),(0,0,0,0)); draw_sung(bot,texts,[sun,cyan][:len(texts)])
        out=Image.new("RGBA",(W,H),(0,0,0,0))
        out.alpha_composite(top,(0,0)); out.alpha_composite(bot,(0,HH))
        out.save(os.path.join(package_root, img[2:] if img.startswith("@/") else img))
    return len(seen)

for fn in sorted(os.listdir(base)):
    if fn.lower().endswith(".lrc"):
        print(fn, render_lrc(fn))