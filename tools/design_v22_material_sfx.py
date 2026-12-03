#!/usr/bin/env python3
"""Cut authentic CC0 foley into puzzle wood/ice voices (Python, NumPy, SciPy, FFmpeg)."""
from pathlib import Path
import subprocess
import sys
import urllib.request
import numpy as np
from scipy.signal import butter, sosfilt, find_peaks

SR = 48000
ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/sfx-v22'
SOURCES = {'wood':'221/221174_2121868', 'tray':'855/855118_12380230', 'ice':'342/342546_3562222'}


def load(name, storage):
    path = storage / (name + '.mp3')
    if not path.exists():
        url = f'https://cdn.freesound.org/previews/{SOURCES[name]}-hq.mp3'
        with urllib.request.urlopen(url,timeout=25) as response:
            path.write_bytes(response.read())
    buffer = subprocess.check_output(['ffmpeg','-v','error','-i',str(path),'-ac','1','-ar',str(SR),'-f','f32le','-'])
    return np.frombuffer(buffer,dtype='<f4').astype(np.float64)


def eq(x, hz, kind='bandpass'):
    return sosfilt(butter(2,hz,kind,fs=SR,output='sos'),x)


def hits(x):
    width=48
    detector=abs(eq(x,[200,11000])[:len(x)//width*width]).reshape(-1,width).max(axis=1)
    peaks=find_peaks(detector,distance=125,prominence=max(detector)*.065)[0]
    peaks=sorted((p for p in peaks if p>25 and p<len(detector)-180),key=lambda p:detector[p],reverse=True)
    hit=[]
    for p in peaks[:10]:
        onset=p-1
        while onset>=p-11 and detector[onset]>.065*detector[p]:
            onset-=1
        hit.append((onset-1)*width)
    return hit


def slice_hit(x, onset, duration, pitch=1., mode='full'):
    ns=round(duration*SR)
    cut=np.interp(onset+np.arange(ns)*pitch,np.arange(len(x)),x,left=0,right=0)
    if mode=='wood':
        base=eq(cut,[90,5300])
        base += .55*eq(cut,[160,820]) + .13*eq(cut,[850,4200])
    elif mode=='splinter':
        base=eq(cut,[620,7300])
    elif mode=='ice':
        base=eq(cut,[240,12500])
        base += .27*eq(cut,[1850,8200])
    else:
        base=eq(cut,[1300,14500])
    env=np.ones(ns)
    f=min(140,ns//4)
    env[:f]=np.linspace(0,1,f)
    f=min(round(.034*SR),ns//3)
    env[-f:]=np.cos(np.linspace(0,np.pi/2,f))**2
    base*=env
    return base/max(np.max(abs(base)),1e-8)


def add(out,when,clip, gain):
    pos=round(when*SR)
    n=min(len(clip),len(out)-pos)
    out[pos:pos+n]+=clip[:n]*gain


def build(which, shatter, i, recordings):
    end=({'wood':.225,'ice':.238}[which] if not shatter else {'wood':.414,'ice':.427}[which])+.012*i
    y=np.zeros(round(end*SR))
    if which=='wood':
        src,hh=recordings['wood']
        add(y,.001,slice_hit(src,hh[i],.143 if shatter else .124,.86+i*.055,'wood'),1.0)
        add(y,.003,slice_hit(src,hh[2+i],.125,.68+i*.03,'wood'),.49 if shatter else .43)
        pile=[(.044,4,.93,.49),(.071,5,.80,.62),(.111,2,1.02,.37),(.158,7,1.12,.28),(.209,8,1.02,.25),(.267,5,1.20,.17),(.322,7,1.18,.12)] if shatter else [(.045,4,1.05,.30),(.090,6,1.16,.16)]
        for t,k,p,g in pile:
            add(y,t+.005*i,slice_hit(src,hh[(k+i)%len(hh)],.090,p,'splinter' if t>.11 else 'wood'),g)
    else:
        src,hh=recordings['ice']
        tray,th=recordings['tray']
        add(y,.001,slice_hit(src,hh[i],.142,1.03+i*.05,'ice'),1)
        add(y,.008,slice_hit(tray,th[i%len(th)],.096,.94+i*.06,'ice'),.49 if shatter else .31)
        pile=[(.040,3,1.12,.53),(.068,4,1.22,.46),(.108,5,1.26,.40),(.141,6,1.29,.35),(.180,7,1.33,.27),(.228,8,1.38,.22),(.276,6,1.46,.17),(.325,7,1.34,.12)] if shatter else [(.043,2,1.23,.32),(.086,4,1.29,.16),(.119,3,1.31,.10)]
        for j,(t,k,p,g) in enumerate(pile):
            s,h=(tray,th) if j%3==2 else (src,hh)
            add(y,t+.004*i,slice_hit(s,h[(k+i)%len(h)],.093,p,'shards'),g)
    dry=y.copy()
    reflected=eq(dry,[350,5200])
    add(y,.019,reflected,.105)
    add(y,.033,reflected,.058)
    y=eq(y,65,'highpass')
    y=np.tanh(y*1.14)
    y*=10**(-2.8/20)/max(abs(y))
    y[-720:]*=np.linspace(1,0,720)
    return y.astype('<f4')


if __name__=='__main__':
    cache=Path(sys.argv[1]) if len(sys.argv)>1 else Path('/tmp/saina-v22-cc0')
    cache.mkdir(parents=True,exist_ok=True)
    OUT.mkdir(parents=True,exist_ok=True)
    sounds={}
    for name in SOURCES:
        recording=load(name,cache)
        offsets=hits(recording)
        if len(offsets)<2:
            raise RuntimeError(f'Could not identify sufficient recorded hits in {name}')
        print(name,[round(x/SR,4) for x in offsets])
        sounds[name]=recording,offsets
    for material in ('wood','ice'):
        for shatter in (False,True):
            for i in range(2):
                out=OUT/f"{material}-{'shatter' if shatter else 'crack'}-{i+1}.ogg"
                decoded=build(material,shatter,i,sounds)
                subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ac','1','-ar',str(SR),'-i','pipe:0','-c:a','libvorbis','-q:a','6','-map_metadata','-1',str(out)],input=decoded.tobytes(),check=True)
                print(out.name,out.stat().st_size)
