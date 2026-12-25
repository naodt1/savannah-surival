"""Cuts the sounds from Freesound and Pixabay (recordings/web) into game sounds. Needs ffmpeg. python3 build_tools/cut_web.py"""
import os,glob,subprocess,wave,numpy as np
H=os.path.dirname(os.path.abspath(__file__)); R=44100
def load(n,clean=0):
    f=glob.glob(f'{H}/recordings/web/{n}*')[0]; a=['-af',f'highpass=f=60,afftdn=nr={clean}:nf=-35:tn=1'] if clean else []
    return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,*a,'-ac','1','-ar',str(R),'-f','f32le','-'],capture_output=True,check=True).stdout,'<f4').astype(float)
def cut(x,a,b,fi=.01,fo=.08): y=x[int(a*R):int(b*R)].copy(); n=int(fi*R); y[:n]*=np.linspace(0,1,n); n=int(fo*R); y[-n:]*=np.linspace(1,0,n)**2; return y
def pitch(x,k): return np.interp(np.arange(0,len(x)-1,k),np.arange(len(x)),x)
def lp(x,fc): X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/R); return np.fft.irfft(X/(1+(f/fc)**4)**.5,len(x))
def even(x,k): return np.tanh(x/np.abs(x).max()*k)      # tames single clicks, lifts the rest
def save(n,y,pk): y=y/np.abs(y).max()*pk; w=wave.open(f'{H}/../audio/{n}.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((y*32767).astype('<i2').tobytes()); w.close(); print(n,round(len(y)/R,2),'s')
def mix(T,parts):
    o=np.zeros(int(T*R))
    for at,g,y in parts: i=int(at*R); m=min(len(y),len(o)-i); o[i:i+m]+=y[:m]*g/np.abs(y).max()
    return o
save('zebra',cut(load('850661',18),.05,1.75),.85)
save('whoop',cut(load('dragon-studio-hyena-laugh-1'),.05,1.65),.8); save('whoop2',cut(load('dragon-studio-hyena-laugh-3'),.05,1.15),.8)
b=load('u_ckpn'); save('bellow',cut(b,4.2,6.15,.04,.2),.85)
g=pitch(cut(b,4.45,5.05,.05,.25),1.32); save('gnu',mix(1.1,[(0,1,g),(.56,.7,pitch(g,1.06))]),.8)
save('impala',pitch(cut(load('dragon-studio-deer'),.44,1.05),1.12),.75)
save('warthog',cut(load('freesound_community-pig'),9.82,10.75,.03,.2),.75)
save('hiss',cut(load('dragon-studio-croc'),.6,1.95,.05,.25),.7)
save('wings',even(cut(load('freesound_community-birds'),4.22,5.4,.03,.5),6),.7)
d=load('freesound_community-dragging'); d=lp(d[int(.4*R):int(7.4*R)],4200); n=R; t=np.linspace(0,np.pi/2,n); y=d[:-n].copy(); y[:n]=y[:n]*np.sin(t)+d[-n:]*np.cos(t); save('drag',even(y,9),.6)       # loops without a seam
x=load('joentnt-walk-on-dirt-1'); k=np.argmax(np.abs(x))/R; save('step_hoof',lp(pitch(cut(x,max(k-.05,0),min(k+.22,len(x)/R),.01,.1),.8),2600),.8)
# a lion's paw: a soft pad that sinks into the ground, no heel and no click; the grass it brushes is a sound of its own
def hp(x,fc): return x-lp(x,fc)
rng=np.random.default_rng(4); dirt=[load(f'joentnt-walk-on-dirt-{i}') for i in (1,2,3)]
for i in range(6):
    n=int(.34*R); t=np.arange(n)/R; x=dirt[i%3]; k=int(np.argmax(np.abs(x))); q=x[max(k-int(.06*R),0):k+int(.2*R)]; q=lp(lp(pitch(q,.62+.05*(i//3)),260),420); q=np.pad(q,(0,n))[:n]; rise=np.clip(t/.035,0,1)**1.5
    f=rng.uniform(50,64); thud=np.sin(2*np.pi*(f*t+6*(1-np.exp(-t*22))))*np.exp(-t*rng.uniform(17,23)); dust=hp(lp(rng.normal(0,1,n),900),200)*np.exp(-((t-.05)/.045)**2)
    y=(q/np.abs(q).max()*.6+thud*.75+dust/np.abs(dust).max()*.10)*rise; y[-int(.08*R):]*=np.linspace(1,0,int(.08*R)); save(f'step{i+1}',y,.75)
leaf=load('freesound_community-footstep-grass-leaf',10); e=np.array([np.sqrt((leaf[i:i+2205]**2).mean()) for i in range(0,len(leaf)-2205,2205)]); tops=[]
for i in np.argsort(-e):
    if 6<i<len(e)-8 and all(abs(i-h)>8 for h in tops): tops.append(int(i))
    if len(tops)==4: break
own=[cut(leaf,h*.05-.12,h*.05+.30,.08,.2) for h in tops]+[cut(load(f'joentnt-walk-on-grass-{i}'),.02,.44,.08,.22) for i in (1,3)]
for i,y in enumerate(own): y=lp(hp(pitch(y,.86),600),4200); m=int(.05*R); y[:m]*=np.linspace(0,1,m); save(f'step_grass{i+1}',even(y,2.0),.6)
p=load('freesound_community-page'); k=np.argmax(np.abs(p))/R; save('page',even(cut(p,k-.32,k+.42,.05,.2),4),.5)
# the start of the game: hand drums for the eyes and the name, then a thumb piano as the sun comes up, with a far roar
j=load('adinkra'); e=np.array([np.abs(j[i:i+441]).max() for i in range(0,len(j)-441,441)]); hits=[]
for i in np.argsort(-e):
    if all(abs(i-h)>60 for h in hits): hits.append(int(i))
    if len(hits)==4: break
hit=[cut(j,max(h*.01-.02,0),h*.01+.9,.004,.6) for h in hits]; low=[lp(pitch(h,.55),700) for h in hit]
save('intro_card',mix(4.2,[(.32,.75,low[0]),(1.32,.55,hit[1]),(1.50,.35,hit[2]),(1.78,1.0,low[1]),(1.78,.5,hit[0])]),.6)
k=load('freesound_community-kalimba',12); w=wave.open(f'{H}/../audio/roar1.wav'); r=np.frombuffer(w.readframes(w.getnframes()),'<i2')/32768.; assert w.getframerate()==R
save('intro_logo',mix(8.4,[(0,.8,low[0]),(.1,1.0,cut(k,36.9,44.9,.03,1.2)),(2.55,.45,low[2]),(3.3,.30,lp(r,900)),(3.55,.6,low[1])]),.6)
# breath: single breaths out and in from a panting dog, slowed to the size of a lion's chest; lion.gd plays one with each heave
p=load('724909',14); m=int(.02*R); e=np.array([np.sqrt((p[i:i+m]**2).mean()) for i in range(0,len(p)-m,m)]); e=np.convolve(e,np.ones(3)/3,'same')
low=[i for i in range(4,len(e)-4) if e[i]==e[i-4:i+5].min()]; parts=[(e[a:b].max(),a*.02,b*.02) for a,b in zip(low,low[1:]) if .12<(b-a)*.02<.42]; loud=np.median([q[0] for q in parts])
def breath(a,b,k,fc): y=lp(hp(pitch(cut(p,a,b,.05,.07),k),110),fc); return y
outs=sorted((q for q in parts if q[0]>loud),key=lambda q:-q[2]+q[1])[:4]; ins=sorted((q for q in parts if q[0]<=loud),key=lambda q:-q[0])[:3]
deep=load('488348')      # the body of the breath: the deep growling breaths of "Lion.wav"; the panting only adds the air above them
def chest(a,b,k): y=hp(pitch(deep[int(a*R):int(b*R)],k),45); w=np.sin(np.linspace(0,np.pi,len(y)))**.8; return np.tanh(y*w/np.abs(y).max()*1.8)
def layer(big,air,g): n=max(len(big),len(air)); return mix(n/R,[((n-len(big))/2/R,1,big),((n-len(air))/2/R,g,air)])
for i,(q,(a,b)) in enumerate(zip(outs,[(58.2,59.1),(45.0,45.9),(66.9,67.8),(35.2,36.1)])): save(f'breath_out{i+1}',layer(chest(a,b,1.75),breath(q[1],q[2],.60,2600),.55),.7)
for i,(q,(a,b)) in enumerate(zip(ins,[(48.4,49.2),(38.1,38.9),(43.25,43.95)])): save(f'breath_in{i+1}',layer(chest(a,b,1.9),breath(q[1],q[2],.68,3000),.5),.4)
# elephants: three trumpets, and the rumble of one in the Serengeti at night over a deep growl
t=load('437949'); [save(f'elephant{i+1}',cut(t,a,b,.03,.25),.85) for i,(a,b) in enumerate([(3.55,6.15),(7.35,8.95),(9.45,10.75)])]
s=load('818986'); s=lp(lp(hp(hp(s,88),88),150),150)[int(5.0*R):int(9.8*R)]; g=lp(pitch(cut(t,18.45,20.45,.3,.6),.55),240); w=np.sin(np.linspace(0,np.pi,len(s)))**.7; save('rumble',mix(4.8,[(0,1,s*w),(.5,.55,g)]),.8)
# white rhinos at a waterhole: a blow through the nose and the growl of a fight
x=load('792852',10); save('rhino',mix(2.7,[(0,.8,cut(x,56.75,57.4,.02,.2)),(.62,1,cut(x,63.65,65.55,.08,.35))]),.85)
save('snort',lp(pitch(cut(load('538697'),7.72,8.32,.02,.12),.78),3800),.6)      # giraffe: the snort of a horse, from a bigger nose
# leopard: one real rasp, breathed out and in like a saw
q=load('346402')[int(.05*R):int(.38*R)]; q=cut(q,0,.33,.02,.08); back=hp(pitch(q[::-1].copy(),1.35),420); save('leopard',mix(3.7,[(i*.70+d,g*(1-.13*abs(i-2)),pitch(y,1+.03*(i%3-1))) for i in range(5) for d,g,y in ((0,1,q),(.37,.32,back))]),.8)
save('cheetah',cut(load('engyclick-ch',10),3.72,5.28,.03,.25),.75)
