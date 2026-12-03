"""Reproduce the candy-crack foley from two CC0 recordings; see docs/sfx-v22-candy-sources.md."""
import io
import subprocess
import sys
import wave
from pathlib import Path
import numpy as np

RATE = 48000
ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/sfx-v22"
if len(sys.argv) != 3:
    raise SystemExit("usage: python tools/design_v22_candy_sfx.py snap.mp3 chips.mp3")

def decode(path, hp):
    b = subprocess.check_output(["ffmpeg","-v","error","-i",path,"-ac","1","-ar",str(RATE),
                                 "-af",f"highpass=f={hp}","-f","f32le","pipe:1"])
    return np.frombuffer(b,dtype="<f4")

def piece(src, at, duration, ratio=1.0, pre_s=.006):
    t = round(at * RATE)
    zone=src[max(0,t-int(.015*RATE)):t+int(.015*RATE)]
    start=max(0,t-int(.015*RATE)+int(np.argmax(np.abs(zone)))-round(pre_s*RATE))
    n=round(duration*RATE)
    y=np.interp(np.arange(n)*ratio+start,np.arange(len(src)),src,right=0)
    k=min(250, n//4)
    y[:63]*=np.linspace(0,1,63)
    y[-k:]*=np.linspace(1,0,k)
    return y/max(abs(y).max(),1e-10)

def place(out,y,at,g):
    at=round(at*RATE)
    n=min(len(y),len(out)-at)
    if n>0:
        out[at:at+n]+=y[:n]*g

snap=decode(sys.argv[1],280)
chips=decode(sys.argv[2],430)
OUT.mkdir(parents=True,exist_ok=True)
for k,(initial,shards,tune) in enumerate([
    (.424,[2.16,3.83,13.22],.96),
    (1.598,[3.83,23.77,2.25],1.08),
    (1.748,[13.22,2.46,4.11],1.14),
],1):
    y=np.zeros(round(.235*RATE))
    t=np.arange(len(y))/RATE
    main=piece(snap,initial,.092,tune)
    place(y,main,.000,.76)
    # A quiet, short sugar-shell resonance under the real transient, not a beep.
    u=np.maximum(t-.005,0)
    body=(np.sin(2*np.pi*(380+28*k)*u)+.25*np.sin(2*np.pi*(911+55*k)*u)) * np.exp(-u/.018)
    y+=.19*body*np.clip(u/.0019,0,1)
    for lag,at,amt,warp in zip((.025,.052,.082),shards,(.26,.17,.10),(1.2,1.37,1.55)):
        place(y,piece(chips,at,.055,warp),lag,amt)
    raw=y.copy()
    place(y,raw,.024,.085)
    y=np.tanh(y*1.28)
    y-=np.mean(y)
    y*=np.clip((t[-1]-t)/.030,0,1)
    y*=.705/max(abs(y).max(),1e-10)
    pcm=io.BytesIO()
    with wave.open(pcm,'wb') as w:
        w.setparams((1,2,RATE,len(y),'NONE','not compressed'))
        w.writeframes((y*32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg','-v','error','-y','-i','pipe:0','-c:a','libvorbis','-q:a','7',
                    str(OUT/f'candy-break-{k}.ogg')],input=pcm.getvalue(),check=True)
