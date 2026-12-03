#!/usr/bin/env python3
"""Saina V21 wood and ice procedural foley. Run with Python 3, NumPy, SciPy and FFmpeg."""
from pathlib import Path
import subprocess
import numpy as np
from scipy.signal import butter, sosfilt

SR = 48000
OUTPUT = Path(__file__).resolve().parents[1] / "assets/sfx-v21"
DURATION = {"wood-crack": .178, "wood-shatter": .337, "ice-crack": .195, "ice-shatter": .365}


def t_range(seconds):
    return np.arange(round(seconds * SR)) / SR


def noise(rng, t, band, decay, attack=.0008):
    source = rng.normal(0.0, 1.0, len(t))
    shaped = sosfilt(butter(2, band, 'bandpass', fs=SR, output='sos'), source)
    rms = max(1e-8, np.sqrt(np.mean(shaped**2)))
    return shaped / rms * (1.-np.exp(-t/attack)) * np.exp(-t/decay)


def modes(t, specs, attack=.00042):
    result = np.zeros(len(t))
    for frequency, decay, gain in specs:
        result += gain * np.sin(2*np.pi*frequency*t) * np.exp(-t/decay)
    return result * (1.-np.exp(-t/attack))


def mix_at(dest, when, layer, gain=1):
    start = round(when * SR)
    count = min(len(dest)-start, len(layer))
    if count > 0:
        dest[start:start+count] += layer[:count] * gain


def wood(rng, out, shattered):
    # Palm/beam impact, followed by a dry split along the grain.
    t = t_range(.12)
    z = rng.uniform(.91, 1.10)
    chest = modes(t, [(133*z,.030,.74),(240*z,.019,.53),(419*z,.014,.23),(758*z,.009,.12)])
    mix_at(out, .001, chest + .28*noise(rng,t,(95,920),.016), .96 if shattered else .83)
    for off, gain in [(0.007,.39),(.017,.30),(.028,.16)]:
        off += rng.uniform(-.002,.003)
        t = t_range(.045)
        shear = noise(rng,t,(750,5100),.0053,.00040) + .21*noise(rng,t,(2800,8400),.0025)
        mix_at(out,off,shear,gain)
    # Large broken slat hits, with smaller, non-pitched splinters falling around them.
    schedule = [(.034,.49),(.053,.42),(.089,.35),(.122,.19),(.151,.17),(.201,.13),(.239,.09),(.270,.06)] if shattered else [(.048,.22),(.074,.16),(.103,.091)]
    for off, gain in schedule:
        t = t_range(.075)
        z = rng.uniform(.79,1.26)
        knock = modes(t, [(268*z,.024,.72),(573*z,.018,.35),(923*z,.011,.30),(1653*z,.006,.12)])
        knock += .49 * noise(rng,t,(500*z,4770*z),.008)
        mix_at(out,off+rng.uniform(-.004,.006),knock,gain)
        if shattered:
            for _ in range(2):
                tiny = noise(rng,t,(1680*z,7500*z),.0034)
                mix_at(out,off+rng.uniform(.005,.033),tiny,gain*.39)


def ice(rng, out, shattered):
    t = t_range(.11)
    scale = rng.uniform(.92,1.10)
    pop = modes(t, [(459*scale,.017,.32),(1052*scale,.010,.34),(2354*scale,.013,.33),(5519*scale,.012,.17)])
    mix_at(out, .001, pop + .62*noise(rng,t,(1850,12100),.0058,.00030), .93)
    # Knife-edged crack propagation, audible without a booming low end.
    for off,gain in [(0.006,.48),(.016,.34),(.023,.22),(.037,.17)]:
        t = t_range(.038)
        split = noise(rng,t,(2280,13800),.0042,.00023)
        mix_at(out,off+rng.uniform(-.002,.003),split,gain)
    schedule = [(.025,.43),(.047,.39),(.074,.27),(.098,.23),(.123,.20),(.152,.163),(.177,.133),(.211,.115),(.249,.082),(.282,.077)] if shattered else [(.039,.25),(.065,.17),(.095,.12),(.119,.09)]
    for off, gain in schedule:
        t = t_range(.085)
        hz = rng.uniform(2270,3760)
        ring = modes(t,[(hz,.020,.78),(hz*1.621,.016,.41),(hz*2.489,.009,.29),(hz*3.23,.006,.11)])
        ring += .38*noise(rng,t,(3300,12450),.0064)
        mix_at(out,off+rng.uniform(-.004,.006),ring,gain)
    if shattered:
        hiss = noise(rng,t_range(.255),(5200,11500),.064,.006)
        mix_at(out,.021,hiss,.105)


def render(name, version):
    dur = DURATION[name] + (.012 if version == 2 else 0)
    rng = np.random.default_rng(4130 + (list(DURATION).index(name)*71) + version*11)
    dry = np.zeros(round(dur*SR))
    (wood if name.startswith('wood') else ice)(rng,dry,name.endswith('shatter'))
    room = sosfilt(butter(2,[290,6150],'bandpass',fs=SR,output='sos'), dry)
    signal = dry.copy()
    for off,gain in [(.0168,.102),(.0321,.068),(.0512,.037)]:
        mix_at(signal,off,room,gain)
    signal = sosfilt(butter(2,65,'highpass',fs=SR,output='sos'), signal)
    fade = min(round(.027*SR),len(signal))
    signal[-fade:] *= .5+.5*np.cos(np.linspace(0,np.pi,fade))
    signal = np.tanh(signal*1.06)
    signal *= 10**(-4.3/20) / max(np.abs(signal))
    return signal.astype('<f4')


if __name__ == '__main__':
    OUTPUT.mkdir(parents=True,exist_ok=True)
    for effect in DURATION:
        for version in (1,2):
            out = OUTPUT / f'{effect}-{version}.ogg'
            subprocess.run(['ffmpeg','-hide_banner','-loglevel','error','-y','-f','f32le','-ar',str(SR),
                            '-ac','1','-i','pipe:0','-c:a','libvorbis','-q:a','5',
                            '-map_metadata','-1',str(out)],input=render(effect,version).tobytes(),check=True)
            print(out.name,out.stat().st_size)
