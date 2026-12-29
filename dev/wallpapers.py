#!/usr/bin/env python3
"""Dibuja los fondos de assets/wallpapers. Solo hace falta para cambiarlos.

Uso: wallpapers.py NOMBRE…

Necesita python-numpy y python-pillow.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[1] / "assets/wallpapers"
W,H=3840,2400
x,y=np.meshgrid(np.linspace(0,1.6,W,dtype=np.float32),np.linspace(0,1,H,dtype=np.float32))
hexc=lambda h: np.array([int(h[i:i+2],16) for i in (1,3,5)],np.float32)/255
def ramp(t,cols):
    t=np.clip(t,0,1)*(len(cols)-1); i=np.minimum(t.astype(int),len(cols)-2); f=(t-i)[...,None]; f=f*f*(3-2*f)
    c=np.stack([hexc(k) for k in cols]); return c[i]*(1-f)+c[i+1]*f
sm=lambda a,b,v: (lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
def save(im,n,grain=.004):
    # El grano evita escalones en los degradados.
    if grain: im=im+np.random.default_rng(1).normal(0,grain,(H,W,1)).astype(np.float32)
    Image.fromarray((np.clip(im,0,1)*255).astype(np.uint8)).save(OUT/f'atolon-{n}.jpg',quality=92,subsampling=0)
def lagoon():
    # Anillos de una laguna, como capas de papel que bajan hacia el centro.
    cx,cy=1.17,.36; a=np.arctan2(y-cy,x-cx); r=np.hypot((x-cx)*.92,(y-cy)*1.08)
    r=r+.022*np.sin(2*a+.7)+.016*np.sin(3*a-1.1)+.008*np.sin(5*a+2)
    cols=['#0a1a2a','#0c2436','#0e3145','#114356','#175a69','#22787f','#38a09c','#7fd8c8']
    edges=[1.12,.90,.71,.545,.40,.275,.165]
    im=np.broadcast_to(hexc(cols[0]),(H,W,3)).copy()
    for c,e in zip(cols[1:],edges):
        inside=sm(e+.0008,e-.0008,r)[...,None]
        base=hexc(c)*(1+.10*(y-x*.5))[...,None]
        depth=(1-.42*np.exp(-np.maximum(e-r,0)/.032))[...,None]     # sombra del borde de arriba
        im=im*(1-inside)+base*depth*inside
        lip=np.exp(-((r-e-.0016)/.0013)**2)[...,None]*.16; im=im+lip*hexc('#bff5ea')
    save(im,'lagoon')
def ribbons():
    # Cintas translúcidas que cruzan en diagonal.
    im=ramp(x*.45+y*.45,['#16143f','#2b2270','#3d2f96'])
    k=[(.20,.10,1.5,.2,'#5b3fd0','#3a49c9'),(.40,.11,1.35,1.0,'#9a55e0','#5a48d6'),(.60,.10,1.5,1.9,'#e27fd0','#8f52dc'),(.78,.09,1.3,2.7,'#ffab9f','#d86fcf'),(.95,.08,1.6,3.6,'#ffd0a6','#f58fae')]
    for b,amp,f,p,c1,c2 in k:
        top=b+.34*(.8-x)+amp*np.sin(f*x*2.4+p)
        above=np.maximum(top-y,0); im=im*(1-.30*np.exp(-above/.050)*(y<top))[...,None]
        inside=sm(-.0006,.0006,y-top)[...,None]*.93
        body=ramp((y-top)/.42,[c1,c2]); body=body+(np.exp(-np.maximum(y-top,0)/.012)*.10)[...,None]
        im=im*(1-inside)+body*inside
    save(im,'ribbons')
def dunes():
    # Dunas en capas, con el sol bajo.
    im=ramp(y*1.5,['#f6d9bd','#f8e6d0','#fbf0e2'])
    d=np.hypot(x-1.18,y-.27); im=im+(np.exp(-(d/.34)**2)*.10)[...,None]*hexc('#ffd9a8')
    disc=sm(.1115,.1105,d)[...,None]; im=im*(1-disc)+ramp((y-.16)/.22,['#f3a77c','#e98a63'])*disc
    layers=[(.47,.050,2.1,.3,'#f1cfae','#f7e2cb'),(.57,.070,1.7,2.0,'#e6b48d','#f2d3b4'),(.69,.075,2.3,4.1,'#d99a73','#ebbf9a'),(.81,.070,1.5,1.2,'#c67d5a','#e0a47e'),(.93,.060,2.0,3.2,'#a9614a','#cb8767')]
    for b,amp,f,p,c1,c2 in layers:
        top=b+amp*np.sin(f*x*2+p)+amp*.35*np.sin(f*x*4.3+p*2)
        above=np.maximum(top-y,0); im=im*(1-.16*np.exp(-above/.030)*(y<top))[...,None]
        inside=sm(-.0006,.0006,y-top)[...,None]; im=im*(1-inside)+ramp((y-top)/.26,[c2,c1])*inside
    save(im,'dunes')
def hills(im,layers,shade=.16,soft=.030):
    # Cada capa: altura, amplitud, frecuencia, fase, color de arriba y de abajo.
    for b,amp,f,p,c1,c2 in layers:
        top=b+amp*np.sin(f*x*2+p)+amp*.35*np.sin(f*x*4.3+p*2)
        im=im*(1-shade*np.exp(-np.maximum(top-y,0)/soft)*(y<top))[...,None]
        inside=sm(-.0006,.0006,y-top)[...,None]; im=im*(1-inside)+ramp((y-top)/.30,[c1,c2])*inside
    return im
def peaks(im,layers):
    # Montañas: crestas en punta, con niebla en la base.
    for b,amp,seed,c1,c2 in layers:
        ridge=sum(np.abs(np.interp(x[0]*f,np.arange(40),np.random.default_rng(seed+k).random(40))-.5)*a for k,(f,a) in enumerate([(2.2,1.3),(5.1,.5),(11,.20),(25,.07)]))
        top=(b-amp*ridge)[None,:]
        inside=sm(-.0007,.0007,y-top)[...,None]; im=im*(1-inside)+ramp((y-top)/.34,[c1,c2])*inside
    return im
def aurora():
    # Cortinas de luz sobre las montañas.
    im=ramp(y*1.2,['#070b1c','#0b1730','#123049','#1c4a5c'])
    stars=np.random.default_rng(7); n=520; sx,sy,sr=stars.random(n)*1.6,stars.random(n)**1.4*.62,stars.random(n)
    for a,b,r in zip(sx,sy,sr):
        cx,cy,k=int(a/1.6*W),int(b*H),6
        ys,xs=slice(max(cy-k,0),cy+k),slice(max(cx-k,0),cx+k)
        d=np.hypot((x[ys,xs]-a),(y[ys,xs]-b)); im[ys,xs]+=(np.exp(-(d/(.0004+.0005*r))**2)*(.25+.55*r))[...,None]
    for b,amp,f,p,h,c,k in [(.55,.08,1.5,.4,.46,'#37e0a0',.62),(.42,.07,2.1,2.2,.34,'#3fb8d8',.42),(.60,.06,1.8,4.0,.50,'#8a5cf0',.42)]:
        base=b+amp*np.sin(f*x*2+p)+amp*.45*np.sin(f*x*5+p*2); up=base-y
        rays=.62+.38*np.sin(x*60+7*np.sin(x*6+p)+3*np.sin(x*17))*np.sin(x*23+p)
        glow=np.where(up>0,np.exp(-up/(h*.42)),np.exp(up/.020))*(.45+.55*rays)*(.55+.45*np.sin(x*2.4+p))
        im=im+glow[...,None]*hexc(c)*k
    im=peaks(im,[(.90,.30,5,'#123447','#0f2c3e'),(1.02,.32,14,'#0b2130','#0a1b28'),(1.12,.26,31,'#060f19','#050b13')])
    save(im,'aurora')
def shore():
    # La orilla vista desde arriba: agua, espuma y arena.
    e=x*.62-y*.50+.050*np.sin(4.2*y+1.8*x+.6)+.022*np.sin(9*y-3*x+2)
    im=ramp((e+.42)/1.0,['#0b3f56','#0f6277','#1c8d99','#4fc0b8','#a5e3d2'])
    wet=[(.44,'#cfeee0','#e9d9bb'),(.52,'#e4cda6','#e8d3ae'),(.60,'#efdcba','#f6e8cd')]
    for t,(b,c1,c2) in enumerate(wet):
        edge=b+.018*np.sin(7*y+t*2.1)+.010*np.sin(15*y+x*4+t); d=e-edge
        im=im*(1-.20*np.exp(-np.maximum(-d,0)/.020)*(d<0))[...,None]
        inside=sm(-.0006,.0006,d)[...,None]; im=im*(1-inside)+ramp(d/.22,[c1,c2])*inside
    for b,k,w in [(.10,.16,.0030),(.24,.26,.0035),(.36,.55,.0045)]:
        edge=b+.026*np.sin(6*y+b*20)+.012*np.sin(14*y+x*5+b*9); d=e-edge
        im=im+(np.exp(-(d/w)**2)*k+np.where(d<0,np.exp(d/.030),0)*k*.28)[...,None]*hexc('#f4fffb')
    save(im,'shore')
def night():
    # Cerros bajo la luna.
    im=ramp(y*1.25,['#12123a','#23225e','#4b3d8c','#8a62ac'])
    d=np.hypot(x-.42,y-.28); im=im+(np.exp(-(d/.30)**2)*.20)[...,None]*hexc('#b9a8ff')
    disc=sm(.0905,.0895,d)[...,None]; im=im*(1-disc)+ramp((y-.19)/.18,['#fdf3e4','#e6d3ea'])*disc
    im=hills(im,[(.56,.045,1.9,1.1,'#7a5aa8','#6a4f9c'),(.65,.060,1.6,3.0,'#55448f','#473a80'),(.76,.065,2.1,5.0,'#38306f','#2d2860'),(.88,.055,1.7,.6,'#221f4e','#1a183f'),(.97,.045,2.3,2.4,'#131230','#0e0d25')],.20,.035)
    save(im,'night')
def forest():
    # Montañas verdes entre la niebla.
    im=ramp(y*1.3,['#dfeadf','#cfe2d4','#b4d3c3'])
    d=np.hypot(x-1.10,y-.24); im=im+(np.exp(-(d/.36)**2)*.10)[...,None]*hexc('#fff6d8')
    im=peaks(im,[(.70,.24,5,'#9cc4b1','#b9d6c5'),(.82,.26,14,'#6ba28d','#94bfaa'),(.95,.27,31,'#3f7c69','#6fa48f'),(1.07,.26,44,'#235748','#427a67'),(1.17,.24,58,'#123a31','#1c4b3f')])
    save(im,'forest')
def folds(name,base,layers,light,shade):
    # Hojas grandes superpuestas, casi de un solo color.
    im=ramp(x*.4+y*.4,base)
    for b,amp,f,p,c1,c2 in layers:
        top=b+.62*(.8-x)+amp*np.sin(f*x*2+p); above=np.maximum(top-y,0)
        im=im*(1-shade*np.exp(-above/.060)*(y<top))[...,None]
        inside=sm(-.0006,.0006,y-top)[...,None]; body=ramp((y-top)/.50,[c1,c2])+(np.exp(-np.maximum(y-top,0)/.0016)*light)[...,None]
        im=im*(1-inside)+body*inside
    save(im,name)
def graphite():
    folds('graphite',['#0f1114','#16191d'],[(.05,.07,1.1,.3,'#1b1f24','#15181c'),(.34,.08,1.0,1.4,'#23282e','#191d21'),(.63,.08,1.1,2.6,'#2d333a','#1f2328'),(.95,.07,1.0,3.9,'#383f47','#272c32')],.045,.45)
def mist():
    folds('mist',['#dfe3e8','#e8ebef'],[(.05,.07,1.0,2.0,'#e9ecf0','#e1e5ea'),(.34,.08,1.1,3.2,'#f0f2f5','#e6e9ee'),(.63,.08,1.0,4.4,'#f6f7f9','#eceff2'),(.95,.07,1.1,5.6,'#fcfcfd','#f1f3f6')],.03,.13)
def abyss():
    # Cintas de azul profundo a morado, casi sin luz.
    im=ramp(x*.45+y*.45,['#03040d','#060818','#0a0a22'])
    k=[(.16,.10,1.4,.5,'#0a1436','#070c22'),(.38,.11,1.3,1.5,'#141a52','#0b1030'),(.60,.10,1.5,2.4,'#2a1a63','#140f3a'),(.80,.09,1.3,3.3,'#3d1c6e','#1d1045'),(.98,.08,1.6,4.2,'#1c1246','#0b0820')]
    for b,amp,f,p,c1,c2 in k:
        top=b+.34*(.8-x)+amp*np.sin(f*x*2.4+p); above=np.maximum(top-y,0)
        im=im*(1-.55*np.exp(-above/.055)*(y<top))[...,None]
        inside=sm(-.0006,.0006,y-top)[...,None]
        body=ramp((y-top)/.40,[c1,c2])+(np.exp(-np.maximum(y-top,0)/.0018)*.10)[...,None]*hexc('#8f7bff')
        im=im*(1-inside)+body*inside
    save(im*.78,'abyss')
def grove():
    # Capas de verde muy oscuro que bajan hacia una luz tenue.
    a=np.arctan2(y-.70,x-.44); r=np.hypot((x-.44)*.86,(y-.70)*1.05)
    r=r+.026*np.sin(2*a+2.1)+.011*np.sin(3*a+.4)+.006*np.sin(5*a+1)
    cols=['#020606','#04100e','#061a16','#08251d','#0b3226','#0f4231','#17593f']
    im=np.broadcast_to(hexc(cols[0]),(H,W,3)).copy()
    for c,e in zip(cols[1:],[1.02,.80,.61,.44,.29,.165]):
        inside=sm(e+.0008,e-.0008,r)[...,None]
        depth=(1-.60*np.exp(-np.maximum(e-r,0)/.040))[...,None]
        im=im*(1-inside)+hexc(c)*depth*inside+(np.exp(-((r-e-.0014)/.0012)**2)*.075)[...,None]*hexc('#6fe0a8')
    save(im,'grove')
def oled():
    # Líneas de luz sobre negro puro: en una pantalla OLED, casi todo queda apagado.
    im=np.zeros((H,W,3),np.float32)
    hue=np.clip(x/1.6*.75+y*.25,0,1); light=ramp(hue,['#2f7bff','#5a55ff','#a44cf0','#4f8fe0','#2fe0a0'])
    for k in range(9):
        t=k/8; line=.60+(t-.5)*.30*(.35+.65*np.sin(x*2.0+.5)**2)+.13*np.sin(x*3.1+.6+t*.9)+.035*np.sin(x*7+t*2.4)
        d=np.abs(y-line); on=(1-abs(t-.5)*.9)*(.70+.30*np.sin(np.pi*np.clip(x/1.6,0,1)))
        glow=np.maximum(np.exp(-(d/.0011)**2)*.95+np.exp(-d/.0065)*.20-.012,0)*on
        im=im+glow[...,None]*light
    save(im,'oled',0)
if __name__=='__main__':
    for name in sys.argv[1:]:
        globals()[name]()
