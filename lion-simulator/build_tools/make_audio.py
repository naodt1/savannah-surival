"""Synthesises the sound effects (numpy only)."""
import numpy as np,wave,os
R=32000; O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','audio'); rng=np.random.default_rng(3)
def save(n,x,pk=.9): x=x/np.abs(x).max()*pk; w=wave.open(f'{O}/{n}.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
def filt(x,fn): X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/R); return np.fft.irfft(X*fn(f),len(x))
def form(f,cs): return sum(g/(1+((f-c)/b)**2) for c,b,g in cs)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def smooth_noise(n,rate): k=int(n*rate/R)+3; return np.interp(np.arange(n)*rate/R,np.arange(k),rng.normal(0,1,k))
def growl(T,f0,env,rough=.5):
    n=int(T*R); t=np.arange(n)/R; f=np.interp(t/T,np.linspace(0,1,len(f0)),f0)*(1+.05*smooth_noise(n,35)); ph=np.cumsum(f)/R; saw=2*(ph%1)-1; pulse=np.exp(-6*(ph%1)); sub=.6+.4*np.sign(np.sin(np.pi*ph))
    ns=rng.normal(0,1,n); x=(saw*.6+pulse*1.4)*sub+ns*rough*(.35+pulse); x=filt(x,lambda f:form(f,[(170,90,1.),(430,130,1.),(820,200,.6),(1500,350,.28),(2700,600,.12)])*(f>35)); return np.tanh(x/np.std(x)*1.3)*np.interp(t/T,*env)
for i in (1,2,3):
    n=int(.22*R); t=np.arange(n)/R; th=np.sin(2*np.pi*(68+8*i)*t*np.exp(-t*4))*np.exp(-t*34); ru=filt(rng.normal(0,1,n),lambda f:np.exp(-((f-2600)/1700)**2))*np.exp(-t*30)*(1-np.exp(-t*300)); save(f'step{i}',th+ru/np.abs(ru).max()*.35)
n=int(1.0*R); t=np.arange(n)/R; b=filt(rng.normal(0,1,n),lambda f:form(f,[(500,250,1),(1400,500,.7),(2600,700,.3)])); e=np.exp(-((t-.2)/.09)**2)+.7*np.exp(-((t-.62)/.11)**2); save('pant',b*e,.5)

def call(T,f0,env,fm,nas):
    n=int(T*R); t=np.arange(n)/R; f=np.interp(t/T,np.linspace(0,1,len(f0)),f0)*(1+.02*smooth_noise(n,28)); ph=np.cumsum(f)/R; x=2*(ph%1)-1+.8*np.exp(-9*(ph%1))+rng.normal(0,nas,n); x=filt(x,lambda f:form(f,fm)*(f>50)); return np.tanh(x/np.std(x)*.9)*np.interp(t/T,*env)
g=call(.42,[96,124,110,82],([0,.12,.6,1],[0,1,.8,0]),[(330,90,1.),(760,140,.7),(1900,350,.18)],.25); save('gnu',np.concatenate([g,np.zeros(int(.12*R)),g[:int(.3*R)]*np.linspace(.7,0,int(.3*R))]),.8)
save('bellow',call(1.5,[78,96,104,98,70],([0,.12,.7,1],[0,1,.85,0]),[(260,80,1.),(620,130,.6),(1500,350,.15)],.4),.85)
z=lambda T:np.zeros(int(T*R))
a=call(.16,[420,760,520],([0,.2,.7,1],[0,1,.7,0]),[(900,220,1.),(1700,350,.7),(2900,500,.3)],.5); b=call(.13,[300,240],([0,.2,1],[0,1,0]),[(600,200,1.),(1300,300,.5)],1.2); save('zebra',np.concatenate([b*.6,z(.05),a,z(.07),b*.5,z(.05),a*.9,z(.07),b*.4,z(.05),a*.7]),.8)
n=int(.22*R); t=np.arange(n)/R; sn=filt(rng.normal(0,1,n),lambda f:form(f,[(1300,500,1),(3000,900,.7)])*(f>400))*np.exp(-t*16)*(1-np.exp(-t*400)); save('impala',np.concatenate([sn,z(.10),sn*.7]),.75)
g=[call(.12+.05*rng.random(),[92+20*rng.random(),70],([0,.2,.6,1],[0,1,.8,0]),[(260,90,1.),(700,180,.7),(1500,400,.3)],.7) for _ in range(5)]; save('warthog',np.concatenate([q for k in g for q in (k,z(.06))]),.7)
def whoop(T): return call(T,[270,280,300,380,620,700,480],([0,.1,.55,.85,1],[0,.5,.8,1,0]),[(500,220,1.),(1000,300,.6),(2000,500,.2)],.08)
save('whoop',np.concatenate([whoop(1.0),z(.25),whoop(.9)*.9]),.8)
n=int(1.1*R); t=np.arange(n)/R; w=filt(rng.normal(0,1,n),lambda f:form(f,[(500,300,1),(1500,700,.6)])*(f>120))*(.5+.5*np.sin(2*np.pi*13*t))**2*np.interp(t,[0,.05,.5,1.1],[0,1,.6,0]); save('wings',w,.7)
n=int(1.2*R); t=np.arange(n)/R; save('hiss',filt(rng.normal(0,1,n),lambda f:form(f,[(700,400,1),(2400,900,.8),(5000,1500,.4)]))*np.interp(t,[0,.12,.7,1.2],[0,1,.7,0]),.7)
n=int(2.0*R); x=filt(rng.normal(0,1,n),lambda f:form(f,[(240,160,1),(900,500,.45),(2600,1200,.22)])*(f>70)); k=np.arange(n)/n; m=.7+.2*np.sin(2*np.pi*3*k)+.12*np.sin(2*np.pi*7*k+1); save('drag',x*m,.6)      # a body through dry grass; loops
