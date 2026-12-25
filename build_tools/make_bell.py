"""A Maasai cattle bell, hammered from sheet iron: short, dull, a little out of tune -> village/bell.wav"""
import numpy as np,wave,os
R=22050; t=np.arange(int(R*.55))/R; rng=np.random.default_rng(3); y=np.zeros(len(t))
for at,g in ((0,1.),(.13,.45),(.21,.25)):
    q=np.clip(t-at,0,None); on=(t>=at)
    for f,a,d in ((612,1.,.11),(934,.8,.085),(1395,.55,.06),(1871,.5,.045),(2640,.35,.03),(3480,.25,.02)): y+=on*g*a*np.sin(2*np.pi*f*q+rng.uniform(0,6))*np.exp(-q/d)*(1-np.exp(-q/.0008))
    y+=on*g*.5*rng.normal(0,1,len(t))*np.exp(-q/.004)
y*=np.clip((t[-1]-t)/.03,0,1); y=(y/np.abs(y).max()*.6*32767).astype('<i2')
with wave.open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','village','bell.wav'),'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes(y.tobytes())
