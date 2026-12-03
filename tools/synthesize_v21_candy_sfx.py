"""Generate the three original candy break variants. Requires numpy and ffmpeg."""
import io
import subprocess
import wave
from pathlib import Path
import numpy as np

RATE = 48_000
OUT = Path(__file__).resolve().parents[1] / "assets" / "sfx-v21"
OUT.mkdir(parents=True, exist_ok=True)

def noise(rng, n, lo, hi):
    u = rng.normal(size=n)
    hz = np.fft.rfftfreq(n, 1/RATE)
    filt = (1 - np.exp(-(hz/lo)**4))*np.exp(-(hz/hi)**5)
    y = np.fft.irfft(np.fft.rfft(u)*filt, n)
    return y / max(y.std(),1e-8)

def render(seed):
    rng = np.random.default_rng(seed)
    n = round(.183 * RATE)
    t = np.arange(n) / RATE
    mix = np.zeros(n)

    def shell(at, amp, tone):
        k = round(at * RATE)
        u = t[:n-k]
        # A sugar crust cracks before the softer resonant body, followed by
        # tiny falling fragments. The noise bands retain detail on a phone.
        env = np.minimum(u/.00085, 1) * np.exp(-u/.013)
        snap = noise(rng, len(u), 1300, 9000) * env * .27
        body = np.sin(2*np.pi*tone*(u + .57*.007*(1-np.exp(-u/.007)))) * np.exp(-u/.024)
        body += .22 * np.sin(2*np.pi*tone*2.35*u) * np.exp(-u/.017)
        mix[k:] += amp * (snap + .28*body*np.minimum(u/.0018,1))
    shell(.001, 1, rng.uniform(430, 525))
    shell(rng.uniform(.012,.019), .36, rng.uniform(840,1100))
    shell(rng.uniform(.036,.054), .20, rng.uniform(970,1280))
    for k in range(5):
        d = .027 + k*.015 + rng.uniform(-.003, .003)
        off = round(d*RATE)
        u = t[:n-off]
        f = rng.uniform(1370, 2700)
        mix[off:] += .034*np.sin(2*np.pi*f*u) * np.minimum(u/.001,1) * np.exp(-u/(.012+.002*k))
    dry = mix.copy()
    for seconds, gain in [(.016,.11),(.029,.074),(.047,.036)]:
        k = round(seconds*RATE)
        mix[k:] += gain*dry[:-k]
    mix *= np.clip((t[-1]-t)/.023,0,1)
    mix -= np.mean(mix)
    mix *= np.clip((t[-1]-t)/.011,0,1)
    mix *= .59/max(abs(mix))
    return mix

def save(path, values):
    b = io.BytesIO()
    with wave.open(b, "wb") as w:
        w.setparams((1,2,RATE,len(values),"NONE","not compressed"))
        w.writeframes((values * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg","-v","error","-y","-i","pipe:0","-c:a","libvorbis","-q:a","6",str(path)],
                   input=b.getvalue(),check=True)

for ix in range(1,4):
    save(OUT / f"candy-break-{ix}.ogg", render(1792 + ix*23))
