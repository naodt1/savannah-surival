"""Trims the two real recordings into game sounds and writes each roar's loudness curve to audio/roars.json, which drives the jaw."""
import wave,os,json,numpy as np
H=os.path.dirname(os.path.abspath(__file__)); R=44100
def load(n): w=wave.open(f'{H}/recordings/{n}.wav'); return np.frombuffer(w.readframes(w.getnframes()),'<i2')/32768.
def cut(x,a,b,fi=.02,fo=.12): y=x[int(a*R):int(b*R)].copy(); n=int(fi*R); y[:n]*=np.linspace(0,1,n); n=int(fo*R); y[-n:]*=np.linspace(1,0,n)**2; return y
def save(n,y,pk): y=y/np.abs(y).max()*pk; w=wave.open(f'{H}/../audio/{n}.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((y*32767).astype('<i2').tobytes()); w.close(); print(n,round(len(y)/R,2),'s')
def lp(x,fc): X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/R); return np.fft.irfft(X/(1+(f/fc)**2),len(x))
r=load('roar'); s=load('snarl'); b=load('bout'); info={}
def roar(n,y,lead,floor,tail=1.0):
    """lead = silence first, so the mouth opens before the sound; echo = open plain"""
    dry=np.concatenate([np.zeros(int(lead*R)),y,np.zeros(int(tail*R))]); wet=dry.copy(); soft=lp(dry,1100)
    if tail>.5:
        for d,a in ((.09,.13),(.19,.10),(.34,.075),(.55,.05),(.8,.03)): k=int(d*R); wet[k:]+=soft[:-k]*a
    save(n,wet,.97); h=int(.05*R); e=np.array([np.sqrt((dry[i:i+h]**2).mean()) for i in range(0,len(dry)-int((tail-.25)*R),h)]); e=np.clip((20*np.log10(e/e.max()+1e-6)-floor)/(-floor-2),0,1)
    e=np.maximum(e,np.concatenate([e[2:],[0,0]])*.9); e=np.convolve(np.pad(e,1,mode='edge'),[.25,.5,.25],'valid'); e[-1]=0; info[n]=dict(env=[round(float(v),2) for v in e],hit=round(float(np.argmax(e>.6)*.05),2))
roar('roar1',cut(r,.05,1.95,fo=.25),0.,-15)
roar('roar2',cut(b,29.15,30.75,fo=.4),.3,-17)
roar('roar3',cut(b,36.55,37.95,fo=.4),.3,-17)
roar('bout',cut(b,9.4,26.5,.05,.5),.35,-25,.3)
json.dump(info,open(f'{H}/../audio/roars.json','w'))
save('snarl1',cut(s,1.15,2.36),.9); save('snarl2',cut(s,3.93,5.05),.9); save('growl',cut(s,2.42,3.90,.05,.3),.6); save('call',cut(s,.27,.85,.02,.15),.7)
for n,i in info.items(): print(n,'hit',i['hit'],'len',len(i['env'])*.05)
# ambience: stereo, last 6 s crossfaded under the first 6 s so it loops without a seam
w=wave.open(f'{H}/recordings/savanna.wav'); q=w.getframerate(); x=np.frombuffer(w.readframes(w.getnframes()),'<i2').reshape(-1,w.getnchannels())/32768.; x=x[int(1.0*q):int(-1.2*q)]; n=6*q
t=np.linspace(0,np.pi/2,n)[:,None]; y=x[:-n].copy(); y[:n]=y[:n]*np.sin(t)+x[-n:]*np.cos(t); y*=.9/np.abs(y).max()
w=wave.open(f'{H}/../audio/ambient.wav','wb'); w.setnchannels(x.shape[1]); w.setsampwidth(2); w.setframerate(q); w.writeframes((y*32767).astype('<i2').tobytes()); w.close()
print('ambient',round(len(y)/q,1),'s rms',round(20*np.log10(y.std()),1),'dB; step at the seam',round(float(np.abs(y[0]-y[-1]).max()),4),'typical step',round(float(np.abs(np.diff(y,axis=0)).mean()),4))
