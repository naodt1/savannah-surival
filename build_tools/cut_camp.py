"""Cuts the campers' takes (ElevenLabs, one take per voice with long pauses) into single lines -> audio/people/lines, and the camp's sounds -> audio/people. Needs ffmpeg.
python3 build_tools/cut_camp.py <folder with <voice>.mp3 and the sounds>"""
import sys,os,subprocess,wave,numpy as np
H=os.path.dirname(os.path.abspath(__file__)); A=f'{H}/../audio/people'; R=44100; D=sys.argv[1]
# name: loudness wanted (whispers stay softer than screams), text only to check the length against
T={
'l':[('cl_zip1',-21,'Did you zip the tent?'),('cl_zip3',-20,"That's what you said yesterday. There was a baboon in my suitcase, Dave."),('cl_forever',-21,'I could live like this forever.'),('cl_bucket',-20,'It was a bucket, Helen. A bucket with holes in it.'),('cl_hear',-23,'Did you hear that?'),('cl_wake',-22,'Dave. Dave! Wake up!'),('cl_bags',-14.5,'Leave the bags! Leave the bags!'),('cl_got',-14.5,"It's got the tent! It's got the tent!"),('cl_shield',-18,'You hid behind me. You actually hid behind me.'),('l_looks',-23,"No. He's looking at your sandwich.")],
'k':[('ck_point',-20,"That's the whole point."),('ck_zip2',-21,'Yes, I zipped the tent.'),('ck_knee',-20,'I have a bad knee, Steve.'),('ck_wind',-23,"It's just the wind. It is the wind, right?"),('ck_five',-22,'Five more minutes.'),('ck_kitty',-22,'Nice kitty. Good kitty.'),('ck_trousers',-15,'Where are my trousers? Has anyone seen my trousers?'),('ck_hey',-16,'Hey!'),('ck_drive',-14.5,'Drive! Drive! Drive!'),('ck_sausage',-22,"He's eating the sausages."),('ck_behind',-19,'I was checking what was behind you.'),('ck_him',-21,"It's him again. It's the same lion!"),('k_pet',-20,'Can I get out and pet it?')],
'p':[('cp_indoors',-20,'Indoors.'),('cp_shower',-20,'You cried about the shower this morning.'),('cp_noise1',-21,'What was that noise?'),('cp_noise3',-21,'And that one?'),('cp_stop',-20,'Stop it. I have to sleep out here.'),('cp_outside',-22,'There is something outside the tent.'),('cp_occupied',-14.5,"Occupied! It's occupied!"),('cp_home',-15,'I want to go home!'),('cp_hotel',-20,'Next year, a hotel. With walls.'),('p_charge',-21,'What do we do if it charges?'),('p_spy',-21,"Grass. It's always grass.")],
'j':[('cj_steak',-19,'So, how do you like your steak?'),('cj_faster',-20,"If a lion comes, I don't have to be faster than the lion. I only have to be faster than you."),('cj_know',-19,'I know.'),('cj_shoe',-20,'And in the morning, when they opened the tent, there was nothing left. Only one, small, shoe.'),('cj_dave',-22,'Dave? Is that you?'),('cj_breath',-22,"It's breathing. Why is it breathing?"),('cj_run',-14.5,"He said don't run! Run!"),('cj_sandwich',-15,"Go away! There's no food in here! There's a sandwich. Take the sandwich!"),('cj_manual',-14.5,"It's a manual! I can't drive a manual!"),('cj_let',-22,'Let him. Let him have the sausages.'),('cj_alive',-17,"We're alive! Best holiday ever!"),('j_looks',-23,'Is he looking at me?'),('j_spy',-21,'I spy, with my little eye, something beginning with G.')],
'n':[('cn_wifi',-19,'Hi everyone! So we are literally in the middle of nowhere, and there is, no, wifi.'),('cn_same',-20,'Same.'),('cn_move',-20,'Guys? Something is moving over there.'),('cn_rec',-22,"Oh my God. I'm still recording."),('cn_channel',-14.5,'This is so not going on my channel!'),('cn_bigger',-14.5,"Take Dave! He's bigger!"),('cn_views',-18,'Okay. That is getting a million views.'),('cn_filter',-19,'Sunrise, coffee, giraffe. No filter. Okay, one filter.')],
'h':[('ch_book1',-20,'I have read every book about lions. They never come near a fire. Never.'),('ch_sleep',-20,'Technically, a lion sleeps twenty hours a day.'),('ch_ante',-22,'Probably an antelope. Quite harmless.'),('ch_real',-22,'That is a lion. That is an actual lion.'),('ch_wrong',-15,'The book was wrong! The book was wrong!'),('ch_gin',-15,"You won't like me! I'm mostly gin!"),('ch_learn',-15,'Then learn!'),('ch_bacon',-22,'That was the good bacon.'),('ch_never',-19,'I was never really worried.'),('ch_tea',-20,'A proper cup of tea, and not a lion in sight. Marvellous.')],
'g':[('cg_book2',-20,'The lions have not read the book, sir.'),('cg_frog',-20,'That was a frog, madam.'),('cg_notfrog',-20,'That, was not a frog.'),('cg_cook',-20,'Na mimi naogopa wakipika.'),('cg_quiet',-21,'Quiet. Everyone, quiet.'),('cg_norun',-20,'Nobody run. Whatever you do, do not run.'),('cg_car',-14.5,'To the car! Everybody, to the car!'),('cg_never',-19,'This happens, almost never.'),('cg_back',-20,'He came back. The same one.'),('g_pet',-20,'You can. Once.'),('g_charge',-20,'You give me a very good review. Very quickly.'),('cg_fire',-20,'Stay close to the fire tonight. And please, nobody walks to the toilet alone.')],
'w':[('cw_mouse',-20,'Wageni hawa wanaogopa hata panya.'),('cw_who',-17,'Nani huko?'),('cw_go',-14.5,'Toka hapa! Nenda zako!'),('cw_told',-15.5,'Nilisema! Nilisema simba atakuja!'),('cw_night',-21,'Usiku mwema. Mimi niko macho.'),('cw_gone',-19,'Wote wamekimbia. Mimi niko peke yangu.')]}
def load(f): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar',str(R),'-f','f32le','-'],capture_output=True,check=True).stdout,'<f4').astype(float)
def loud(y):
    p=subprocess.run(['ffmpeg','-hide_banner','-nostats','-f','f32le','-ar',str(R),'-ac','1','-i','-','-af','apad=pad_dur=3,ebur128=peak=true','-f','null','-'],input=y.astype('<f4').tobytes(),capture_output=True).stderr.decode(); return float(p.rsplit('I:',1)[1].split('LUFS')[0])
def put(n,y,want):
    y=y*10**((want-loud(y))/20); y=np.where(np.abs(y)>.6,np.sign(y)*(.6+.32*np.tanh((np.abs(y)-.6)/.32)),y)
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(R),'-ac','1','-i','-','-b:a','96k',f'{A}/lines/{n}.mp3'],input=y.astype('<f4').tobytes(),check=True)
CUTS={}
for v,lines in T.items():
    x=load(f'{D}/{v}.mp3'); m=int(.01*R); e=np.array([np.sqrt((x[i:i+m]**2).mean()) for i in range(0,len(x)-m,m)]); e=np.convolve(e,np.ones(5)/5,'same'); q=e<max(np.percentile(e,95)*.012,.0012); on=np.flatnonzero(~q); a,b=on[0],on[-1]; gaps=[]; i=a
    while i<b:
        if q[i]:
            j=i
            while q[j]: j+=1
            gaps.append((j-i,i,j)); i=j
        else: i+=1
    # the pauses that split the take so that every piece is as long as its text asks for
    want=np.array([len(t[2])+6.0 for t in lines]); gaps=sorted((g for g in gaps if g[0]>=22),key=lambda g:g[1]); st=[a]+[g[2] for g in gaps]; en=[g[1] for g in gaps]+[b]; n=len(lines); m2=len(st); rate=want.sum()/sum(en[i]-st[i] for i in range(m2)); best={(0,0):(0,None)}
    for k in range(1,n+1):
        for j in range(k,m2+1):
            c=[]
            for i in range(k-1,j):
                if (k-1,i) not in best: continue
                d=(en[j-1]-st[i])*rate; s=best[(k-1,i)][0]+np.log(max(d,1)/want[k-1])**2-(min(gaps[i-1][0],120)*.012 if i>0 else 0); c.append((s,i))
            if c: best[(k,j)]=min(c)
    j=m2; cut=[]
    for k in range(n,0,-1): i=best[(k,j)][1]; cut.append((st[i],en[j-1])); j=i
    cut.reverse(); CUTS[v]=[(s*.01,f*.01) for s,f in cut]; inner=[g[0]*.01 for g in gaps if not any(g[2]==c[0] for c in cut)]; print(v,'takes',m2,'lines',n,'shortest pause between lines %.2f'%min((cut[i+1][0]-cut[i][1])*.01 for i in range(n-1)),'longest inside %.2f'%max(inner+[0]))
    for (name,lv,text),(s,f) in zip(lines,cut):
        y=x[max(int((s-4)*m),0):int((f+12)*m)].copy(); k=int(.02*R); y[:k]*=np.linspace(0,1,k); k=int(.09*R); y[-k:]*=np.linspace(1,0,k); put(name,y,lv); print('   %-12s %5.2f s  %4.1f letters/s'%(name,len(y)/R,len(text)/(len(y)/R)))
def sound(src,n,pk,a=0,b=None,loop=False):
    y=load(f'{D}/{src}.mp3')[int(a*R):None if b is None else int(b*R)].copy()
    if loop: k=int(.8*R); t=np.linspace(0,np.pi/2,k); z=y[:-k].copy(); z[:k]=z[:k]*np.sin(t)+y[-k:]*np.cos(t); y=z
    else: k=int(.01*R); y[:k]*=np.linspace(0,1,k); k=int(.15*R); y[-k:]*=np.linspace(1,0,k)
    y*=pk/np.abs(y).max(); w=wave.open(f'{A}/{n}.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((y*32767).astype('<i2').tobytes()); w.close(); print(n,round(len(y)/R,2),'s, %.1f dB'%(20*np.log10(y.std())))
sound('shake1','shake1',.85); sound('shake2','shake2',.85); sound('zip','zip',.6); sound('box','coolbox',.8); sound('fire','campfire',.6,loop=True); sound('snore','snore',.6,loop=True)
