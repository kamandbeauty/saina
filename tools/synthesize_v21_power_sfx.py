"""Generate original toy power sounds (Python 3, NumPy, ffmpeg/libvorbis)."""
import argparse
from pathlib import Path
import subprocess
import numpy as np

RATE = 48000
TAU = np.pi * 2

def noise(rng, n, lo, hi):
    frequencies = np.fft.rfftfreq(n, 1 / RATE)
    pulse = np.fft.rfft(rng.standard_normal(n))
    low = frequencies / max(1, lo)
    window = (low**2 / (1 + low**2)) / (1 + (frequencies / hi)**4)
    signal = np.fft.irfft(pulse * window, n=n)
    return signal / max(1e-9, np.std(signal))

def pop(t, onset, decay, attack=.0015):
    u = np.maximum(0, t-onset)
    return (1-np.exp(-u/attack)) * np.exp(-u/decay)

def chirp(t, f0, f1, glide, onset=0):
    u = np.maximum(0,t-onset)
    cycles = f1*u + (f0-f1)*glide * (-np.expm1(-u/glide))
    return np.sin(TAU*cycles)

def bomb(t, rng, mega):
    scale = 1.0 if mega else .77
    bend = rng.uniform(.94,1.08)
    bass = chirp(t, 123*bend, 57*bend, .039) * pop(t, 0, .138*scale, .004)
    speaker = chirp(t, 260*bend, 116*bend, .048) * pop(t, .003, .103*scale, .004)
    body = noise(rng,len(t),95,920)*pop(t,.002,.123*scale,.007)
    crack = noise(rng,len(t),1300,6200)*pop(t,.001,.019,.0016)
    y = .44*bass + .24*speaker + .23*body + .19*crack
    if mega:
        for i, dt in enumerate((.054,.111,.166)):
            trail = chirp(t,(220-35*i)*bend,(105-9*i)*bend,.071,dt)
            y += (.17-.035*i)*trail*pop(t,dt,.123,.012)
        y += .12*noise(rng,len(t),255,1520)*pop(t,.105,.177,.019)
    for k in range(8 if mega else 5):
        dt = (.044 + k*(.039 if mega else .028)) + rng.uniform(0,.026)
        freq = rng.choice([784,1047,1175,1397,1568,2093,2349]) * bend
        chime = chirp(t,freq*1.024,freq,.012,dt) + .20 * chirp(t,2.008*freq,2*freq,.014,dt)
        y += (.062 - .004*k)*chime*pop(t,dt, .056 if mega else .04, .002)
    return y

def rocket(t,rng):
    bend = rng.uniform(.95,1.06)
    span = t[-1]
    launch = .30*chirp(t,390*bend,176*bend,.015) * pop(t,0,.033)
    launch += .13*noise(rng,len(t),1180,5600)*pop(t,0,.014)
    u = np.clip((t-.012)/(span*.82),0,1)
    pitch = bend*(315 + 735*u + 190*np.sin(np.pi*u))
    phase = TAU*np.cumsum(pitch)/RATE
    wind = noise(rng,len(t),430,3620)
    curve = np.sin(np.pi*u)**1.05 * np.exp(-.6*u)
    y = launch + curve*(.29*wind + .195*np.sin(phase) + .07*np.sin(phase*2.013))
    for k in range(4):
        dt = .10 + k*.034 + rng.uniform(0,.013)
        freq = (1175+205*k)*bend
        y += (.068-.009*k)*chirp(t,freq*1.026,freq,.015,dt)*pop(t,dt,.052,.003)
    return y

def encode(y, path, peak_db):
    # Gentle saturation controls sharp transients before deterministic gain staging.
    y = np.tanh(y*1.19)
    trim = int(.023*RATE)
    y[-trim:] *= np.linspace(1,0,trim)
    target = 10**(peak_db/20)  # small allowance for lossy decoding overshoot
    y *= target / max(np.max(np.abs(y)), 1e-9)
    subprocess.run(["ffmpeg","-v","error","-y","-f","f32le","-ar",str(RATE),
                    "-ac","1","-i","pipe:0","-c:a","libvorbis","-q:a","5",
                    str(path)], input=y.astype("<f4").tobytes(), check=True)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out",type=Path,default=Path(__file__).resolve().parents[1]/"assets/sfx-v21")
    args = parser.parse_args()
    args.out.mkdir(parents=True,exist_ok=True)
    for kind, durations, seed in (("bomb",(.51,.55),73102),
                                  ("mega-bomb",(.80,.86),39486),
                                  ("rocket",(.33,.365),15374)):
        for i, duration in enumerate(durations,1):
            t = np.arange(round(duration*RATE),dtype=np.float64) / RATE
            rng = np.random.default_rng(seed+i)
            y = rocket(t,rng) if kind=="rocket" else bomb(t,rng,kind=="mega-bomb")
            peak_db = {"bomb": (-4.3, -4.4), "mega-bomb": (-4.4, -5.0), "rocket": (-4.2, -4.3)}[kind][i - 1]
            encode(y,args.out/f"{kind}-{i}.ogg", peak_db)

if __name__ == "__main__":
    main()
