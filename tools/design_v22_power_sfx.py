"""Design short candy-game cues from CC0 everyday objects.

Python 3 + NumPy + SciPy + ffmpeg/libvorbis. By default get the three public
Freesound playback previews into a temporary directory, or pass --sources
pointing to the same three MP3s for a reproducible offline build.
"""
import argparse
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import urllib.request
import numpy as np
from scipy import signal

FS = 48_000
CDN = "https://cdn.freesound.org/previews/"
SOURCES = ("458/458398_9159316", "449/449955_9159316", "802/802462_5287430")
def pcm(path):
    out = subprocess.check_output(["ffmpeg","-v","error","-i",str(path),
                                   "-ac","1","-ar",str(FS),"-f","f32le","pipe:1"])
    return np.frombuffer(out,dtype="<f4").astype(float)

def filter_band(x, lo, hi):
    return signal.sosfilt(signal.butter(2,[lo,hi],fs=FS,btype="bandpass",output="sos"),x)

def level(x):
    return x / max(np.max(np.abs(x)), 1e-8)

def slice_onset(x, before=.003, frac=.06):
    i = np.argmax(abs(x) >= frac*np.max(abs(x)))
    crop = x[max(0,i-round(FS*before)):].copy()
    f = min(len(crop),round(.0011*FS))
    crop[:f] *= np.linspace(0,1,f)
    return crop

def speed(x, ratio):
    return np.interp(np.arange(0,len(x),ratio), np.arange(len(x)), x)

def taper(x, start, end):
    y = x.copy()
    for sec, a in [(start,True),(end,False)]:
        n = min(len(x),round(sec*FS))
        if n: y[:n] *= np.linspace(0,1,n) if a else 1
        if n and not a: y[-n:] *= np.linspace(1,0,n)
    return y

def put(y, src, t, gain):
    i = round(t*FS)
    n = min(len(y)-i,len(src))
    if n > 0: y[i:i+n] += gain * src[:n]

def design(kind, alt, balloon, wood, swish):
    if kind == "rocket":
        y = np.zeros(round((.418 + .025*alt)*FS))
        tap = taper(level(filter_band(speed(wood,1.58+.1*alt),340,3600))[:4950],.001,.031)
        put(y,tap,.002,.25)
        src = slice_onset(filter_band(swish,205,7800),.044,.24)
        span = int((.36 + .023*alt)*FS)
        phase = np.linspace(0,1,span)
        src = np.interp((phase**1.26) * min(len(src)-1, 20050),np.arange(len(src)),src)
        body = level(filter_band(src,175,3000))
        grit = level(filter_band(src,1320,8000))
        wind = taper(.91*body+.33*grit,.034,.072)
        put(y,wind,.014,1)
        airy = taper(level(filter_band(speed(swish,1.82-.1*alt),1200,8800))[:9300],.026,.061)
        put(y,airy,.074,.24)
        return y

    mega = kind == "mega-bomb"
    y = np.zeros(round(((.87 if mega else .60) + .025*alt)*FS))
    f = 1.0 + .075*alt
    lead = taper(level(filter_band(speed(swish,1.65),330,5100))[:2300],.024,.012)
    put(y,lead,0,.13 if mega else .09)
    click = .031 if mega else .018
    pop = level(filter_band(speed(balloon,1.05*f),420,9850))
    punch = level(filter_band(speed(wood,.79*f),88,880))
    upper = level(filter_band(speed(wood,1.12*f),190,2800))
    put(y,taper(pop,.0007,.024),click,.79)
    put(y,taper(punch,.002,.039),click+.005,1.08)
    put(y,taper(upper,.002,.041),click+.013,.43)
    # Quiet overlapping walls and tiny scattered pieces, all actual recordings.
    for i, dt in enumerate((.072,.141,.227,.332) if mega else (.068,.117,.191)):
        cloud = level(filter_band(speed(wood,(.57+.10*i)*f),74+37*i,880+340*i))
        put(y,taper(cloud,.007,.072),click+dt,(.67 if mega else .32)*.65**i)
    for i, dt in enumerate((.108,.163,.244,.315,.394) if mega else (.090,.157,.246)):
        debris = level(filter_band(speed(balloon,(1.18+.21*i)/f),1100,6500))[:7300]
        put(y,taper(debris,.003,.052),click+dt,(.142 if mega else .113)*.78**i)
    tail = level(filter_band(speed(swish,.69 if mega else .96),320,2600))
    put(y,taper(tail,.056,.112),click+.042,.26 if mega else .18)
    return y

def encode(y,path):
    y = taper(np.tanh(y*1.50),.001,.045)
    gain = 10**(-2.9/20) / max(abs(y))
    for _ in range(2):
        subprocess.run(["ffmpeg","-v","error","-y","-f","f32le","-ar",str(FS),
                        "-ac","1","-i","pipe:0","-c:a","libvorbis","-q:a","6",str(path)],
                       input=(y*gain).astype("<f4").tobytes(),check=True)
        measured = 20*np.log10(max(abs(pcm(path))))
        if -3.1 < measured < -2.55:
            break
        gain *= 10**((-2.82-measured)/20)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sources",type=Path)
    parser.add_argument("--out",type=Path,default=Path(__file__).resolve().parents[1]/"assets/sfx-v22")
    args = parser.parse_args()
    args.out.mkdir(parents=True,exist_ok=True)
    with TemporaryDirectory() as work:
        sources = []
        for url in SOURCES:
            name = url.split("/")[-1]+".mp3"
            if args.sources:
                path = args.sources/name
            else:
                path = Path(work)/name
                with urllib.request.urlopen(CDN+url+"-hq.mp3",timeout=30) as response:
                    path.write_bytes(response.read())
            sources.append(pcm(path))
        balloon, wood, swish = sources
        balloon = slice_onset(balloon)
        wood = slice_onset(wood)
        for k in ("bomb","mega-bomb","rocket"):
            for alt in (0,1):
                encode(design(k,alt,balloon,wood,swish),args.out/f"{k}-{alt+1}.ogg")

if __name__ == "__main__":
    main()
