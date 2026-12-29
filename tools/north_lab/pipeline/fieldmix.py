"""Rebuild short weapons and environment returns from North Shore source effects.
Usage: python fieldmix.py NORTH_LAB EFFECTS_FOLDER
Needs numpy and ffmpeg with libvorbis, plus side.wav, wood.wav and ridge.wav.
These are existing raw SFX from the project source library. Set NORTH_FFMPEG
to a custom executable if needed. To overwrite previously baked space files set
NORTH_REBUILD_LOCAL=1. The running project uses only the baked Ogg files.
"""
from pathlib import Path
import os, subprocess, sys
import numpy as np

ff = os.environ.get("NORTH_FFMPEG", "ffmpeg")
lab = Path(sys.argv[1]).resolve()
fx = lab/"sfx"
assert (lab/"review.gd").exists() and (fx/"FIELD_CALLS.txt").exists()
sr = 32000
def load(name):
    if "." not in name:
        src = lab/"art"/(name+"_report.wav")
    else:
        src = fx/("report."+name+".ogg")
    b = subprocess.check_output([ff,"-nostdin","-v","error","-i",str(src),"-ac","1","-ar",str(sr),"-f","f32le","-"])
    x = np.frombuffer(b,dtype="<f4").astype(float)
    # Remove the random lead-in and keep a 1.7 ms guard.
    i = np.argmax(np.abs(x)>.06*np.max(np.abs(x)))
    x = x[max(i-55,0):]
    x[:36] *= np.linspace(0,1,36)**1.5
    return x

def export(name,x):
    if x.ndim == 1:
        x = x[:,None]
    path = fx/("space."+name+".ogg")
    assert not path.exists() or os.getenv("NORTH_REBUILD_LOCAL")=="1"
    x[-int(.018*sr):] *= np.linspace(1,0,int(.018*sr))[:,None]**2
    subprocess.run([ff,"-v","error","-nostdin","-f","f32le","-ar",str(sr),"-ac",str(x.shape[1]),"-i","-",
                    "-map_metadata","-1","-c:a","libvorbis","-q:a","5","-y",str(path)],input=x.astype("<f4").tobytes(),check=True)
    return path

def response(x,sub,mids,top,hi=35.,lo=13860.):
    n = 2**int(np.ceil(np.log2(len(x)*2)))
    hz = np.fft.rfftfreq(n,1./sr)
    f = np.interp(hz,[0,75,220,510,1600,2900,4800,9800,15000],[.36,sub,sub,mids,mids,top,top,top*.78,.11])
    f *= (hz/(hi+hz))**2 / np.sqrt(1+(hz/lo)**8)
    return np.fft.irfft(np.fft.rfft(x,n)*f,n)[:len(x)]

sources = {name:load(name) for name in [
    "m4","romero","eagleS.0","eagleS.1","awmS.0","heavyH.0","nineS.0","nineS.1","pairS.0",
    "scopeS.0","suppP.0","suppP.1","suppP.2","suppL.0","suppL.1","boltA.1","awmS.1"
]}
# Fresh close recordings are stored with the private Sound source materials.
def source_clip(path, a, b):
    raw = subprocess.check_output([ff,"-nostdin","-v","error","-ss",str(a),"-to",str(b),"-i",str(path),"-ac","1","-ar",str(sr),"-f","f32le","-"])
    val = np.frombuffer(raw,dtype="<f4").astype(float)
    start=max(0,np.argmax(abs(val)>.059*np.max(abs(val)))-57)
    val=val[start:]
    val[:42]*=np.linspace(0.,1.,42)**1.8
    return val
audio=Path(sys.argv[2])
sources.update({"big":source_clip(audio/"side.wav",.28,1.05),"big2":source_clip(audio/"side.wav",3.37,4.33),
    "wood":source_clip(audio/"wood.wav",.042,1.08),"wood2":source_clip(audio/"wood.wav",3.66,4.52),
    "snap":source_clip(audio/"ridge.wav",.089,.881)})
# Existing crack, short pressure layer, high transient, speed, body, mid, air, length, second offset.
sounds = {
    "rim":("nineS.1","suppP.0","boltA.1",1.30,.72,1.,.95,.134,.017),
    "auto":("nineS.0","suppL.0","eagleS.0",1.08,.88,1.,1.26,.16,.032),
    "duty":("eagleS.0","nineS.1","suppP.2",1.135,1.04,.97,1.18,.16,.026),
    "wheel":("eagleS.1","pairS.0","nineS.0",1.11,1.07,.94,1.14,.2,.017),
    "signal":("suppL.0","romero","boltA.1",.93,1.1,.98,.53,.28,.051),
    "eagle":("big","heavyH.0","eagleS.0",1.042,1.16,1.06,1.23,.381,.042),
    "eagle2":("big2","heavyH.0","eagleS.1",.995,1.12,1.07,1.17,.381,.045),
    "smg":("nineS.0","m4","awmS.0",1.09,1.18,1.02,.78,.146,.014),
    "short":("m4","nineS.1","awmS.0",1.08,1.31,1.,.86,.174,.024),
    "ak":("wood","m4","awmS.0",.983,1.12,1.,1.18,.274,.053),
    "ar":("m4","suppL.0","wood2",1.027,.95,.97,1.11,.207,.035),
    "battle":("wood2","pairS.0","m4",.877,1.13,.94,1.23,.276,.047),
    "hunting":("pairS.0","romero","eagleS.0",.987,1.22,.98,.85,.248,.044),
    "single":("romero","pairS.0","awmS.0",1.,1.21,.97,1.08,.24,.054),
    "double":("pairS.0","heavyH.0","romero",.95,1.39,1.,.87,.27,.035),
    "marks":("awmS.0","heavyH.0","m4",.964,1.35,.95,1.19,.264,.044),
    "long":("wood2","heavyH.0","snap",.835,1.34,.96,1.29,.374,.041),
    "heavy":("heavyH.0","romero","snap",.932,1.24,.94,1.17,.382,.064),
    "smp":("suppP.0","suppP.2","boltA.1",1.08,1.02,.98,.72,.168,.036),
    "smh":("suppP.1","suppL.0","boltA.1",1.,1.27,1.,.76,.197,.024),
    "smr":("suppL.0","suppP.1","awmS.0",1.06,1.15,.94,.83,.16,.026),
    "sml":("suppL.1","suppL.0","awmS.0",1.,1.12,1.,.81,.25,.032),
    "smb":("scopeS.0","suppL.1","m4",1.,1.27,1.,.75,.235,.037),
    "arrow":("boltA.1","suppP.0","awmS.1",1.27,.28,.95,.88,.235,.025)
}
raw = {}
for name,(base,boom,chip,rate,body,mid,air,length,delay) in sounds.items():
    t = np.arange(round(sr*length))/sr
    def event(src,speed,lag=0.,decay=.11):
        x = sources[src]
        return np.interp((t-lag)*sr*speed,np.arange(len(x)),x,left=0.,right=0.)*np.exp(-np.maximum(0,t-lag)/decay)
    x=event(base,rate,decay=.219)
    if name in ["auto","duty","rim"]:
        # Keep the short pistol transient, add the body under the action noise.
        body *= 1.16
        air *= .96
    quiet=name.startswith("sm") and name!="smg"
    x=response(x,body,mid,air,hi=21.,lo=9500 if quiet else 14700)
    lower=event(boom,rate*.805,.002,.108)
    bottom=response(lower,2.51,.65,.08,hi=33.,lo=1350 if quiet else 2110)
    def match(y,r):
        return y*np.std(x)/(1e-10+np.std(y))*r
    onset=event(chip,rate*1.07,.0011,.027)
    x+=match(bottom,.17 if name in ["arrow","rim"] else .36 if name in ["auto","duty","smg"] else .51)
    x+=match(response(onset,.02,.42,1.07,hi=325.),.57 if not quiet else .14)
    x+=match(response(event(chip,rate*1.15,delay,.038),.29,.63,.78,hi=353.),.285 if name in ["eagle","eagle2","long","ar","ak","battle"] else .15)
    peak=np.max(np.abs(x))
    x=.889*np.tanh((x/peak)*1.39)
    x=x/max(np.max(abs(x)),.76)*.765
    raw[name]=x
    export("attack."+name,x)

# Signed and scattered early reflections with diffuse, frequency-damped decay.
# The curves are game mixing choices. Returns contain no copy of the direct onset.
spaces = {
    "room":(.586,[.009,.013,.018,.023,.029,.037,.051,.065],.017,.108,5980.,.62),
    "hall":(1.27,[.023,.036,.058,.083,.102,.146],.047,.226,3610.,.56),
    "street":(1.45,[.046,.074,.091,.126,.165,.22,.279],.071,.274,2950.,.53),
    "timber":(1.19,[.061,.089,.13,.16,.24],.060,.21,1370.,.35),
    "open":(1.95,[.122,.203,.347,.58],.073,.33,1660.,.207)
}
rng=np.random.default_rng(51538)
for clan,source in {"pistol":"duty","hand":"eagle","rifle":"ar","buck":"double","carbine":"smg","scope":"long","heavy":"heavy","low":"smr"}.items():
    x=raw[source][:sr//6]
    for place,(span,taps,start,decay,lp,gain) in spaces.items():
        t=np.arange(round(span*sr))/sr
        n=2**int(np.ceil(np.log2(len(t)+len(x))))
        fft=np.fft.rfft(x,n)
        a=rng.normal(0,1,len(t))
        layers=[]
        positions=rng.uniform(-.83,.83,len(taps))
        for side in (-1.,1.):
            seed=a*.42+rng.normal(0,.67,len(t))
            env=np.clip((t-start)/.037,0,1)*np.exp(-np.maximum(t-start,0)/decay)
            rand=seed*env/np.sqrt(decay*sr)
            wave=np.zeros(len(t))
            for i,v in enumerate(taps):
                loc=round((v+side*positions[i]*.00067)*sr)
                wave[loc]=(1.-i*.085)*(.57+.41*positions[i]*side)*(-1 if i%3 else 1)
            z=np.fft.irfft(fft*np.fft.rfft(wave,n),n)[:len(t)]
            y=np.fft.irfft(fft*np.fft.rfft(rand,n),n)[:len(t)]
            z=response(z,1.08,1.,.64,hi=57.,lo=lp*1.48)
            y=response(y,1.62,.88,.86,hi=58.,lo=lp)
            out=z*(.27 if place=="open" else .55)+y*(1.32 if place!="room" else 1.53)
            out[t<min(taps[0],start)-.0015]=0.
            layers.append(out)
        stereo=np.stack(layers,axis=1)
        stereo*=gain/(np.max(abs(stereo))+1e-9)
        export(clan+"."+place,stereo)
print(len(raw),"attacks",len(spaces)*8,"stereo returns")
