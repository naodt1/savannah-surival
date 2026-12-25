"""An East African zebu cow (1.22 m at the withers, 1.42 m at the hump), given as anatomy like the shapes in beasts.py.
cattle(): the forms for sculpt_beasts.py.  skin(): the maps for paint_beasts.py - no colours but masks, so that prey/cattle.gdshader can give every animal its own coat."""
import numpy as np
from beasts import A,nrm,ss,Form,cone,ball,loft,sheet,curve
SC=A(1.,.93,1.05)
def cattle():
    body=[('pelvis',-.62),('spine1',-.34),('spine2',.0),('chest',.42)]; F=[]
    F.append(loft([(-.925,1.10,1.00,.04,.2),(-.86,1.165,.86,.125,.4),(-.74,1.200,.735,.190,.55),(-.56,1.215,.635,.222,.6),(-.35,1.200,.560,.255,.6),(-.08,1.182,.520,.282,.55),(.18,1.195,.530,.262,.65),(.38,1.225,.552,.215,.8),(.54,1.19,.585,.170,.7),(.67,1.09,.65,.115,.5),(.735,.99,.76,.05,.5)],.02,body,2.15))
    # hooks, pins and the hollow of the flank: a lean animal
    F.append(ball((.165,-.545,1.135),(.050,.095,.042),.070,'pelvis',.1)); F.append(ball((.085,-.885,1.065),(.040,.055,.045),.045,'pelvis')); F.append(ball((.300,-.40,1.075),(.075,.120,.075),.085,'spine1',cut=True)); F.append(ball((.215,-.74,1.16),(.060,.13,.06),.07,'pelvis',cut=True))
    F.append(ball((.105,.42,1.00),(.085,.135,.230),.075,'chest',-.25)); F.append(ball((.095,.60,.80),(.080,.095,.130),.07,'chest'))      # shoulder blade, point of the shoulder
    F.append(ball((0,.400,1.235),(.070,.215,.130),.080,'chest',-.10)); F.append(ball((0,.325,1.315),(.052,.125,.082),.075,'chest',.12))       # the hump leans back
    F.append(ball((0,.66,.625),(.075,.13,.090),.07,'chest'))                                                                            # brisket
    F.append(cone((0,.52,1.045),(0,.955,1.225),.192,.112,.085,[('chest',.52),('neck1',.66),('neck2',.80),('head',.98)],.58)); F.append(cone((0,.62,.84),(0,.96,1.13),.105,.075,.09,[('chest',.60),('neck1',.72),('neck2',.86),('head',1.02)],.62))
    # the dewlap: a loose fold from the chin to between the forelegs
    pg=[(1.080,1.050),(1.030,.955),(.965,.845),(.905,.715),(.850,.600),(.775,.515),(.665,.478),(.540,.500),(.50,.62),(.66,.80),(.86,1.02),(1.0,1.10)]
    F.append(sheet((0,0,0),(0,1,0),(0,0,1),pg,.011,lambda u,v:.006*np.sin(u*30+v*11)*ss(1.08,.9,v),.055,[('chest',.62),('neck1',.76),('neck2',.88),('head',1.06)],.016))
    H='head'
    F.append(ball((0,1.015,1.300),(.098,.105,.092),.045,H,-.7)); F.append(cone((0,1.040,1.280),(0,1.285,1.085),.094,.066,.045,H,1.0)); F.append(ball((0,1.330,1.052),(.079,.058,.063),.030,H,-.35))
    F.append(cone((0,1.010,1.175),(0,1.290,1.005),.088,.043,.045,H,.80)); F.append(ball((.062,1.060,1.165),(.035,.085,.070),.045,H,-.5)); F.append(ball((0,.985,1.372),(.066,.040,.026),.040,H))     # jaw, cheek, poll
    F.append(ball((.080,1.112,1.262),(.030,.046,.026),.026,H,-.6)); F.append(ball((.105,1.118,1.244),(.018,.030,.0150),.008,H,-.5,cut=True)); F.append(cone((.068,1.17,1.165),(.060,1.27,1.09),.018,.012,.030,H))
    F.append(ball((.046,1.374,1.075),(.017,.020,.012),.010,H,-.9,cut=True)); F.append(cone((.014,1.392,1.012),(.074,1.280,1.030),.0045,.0035,.008,H,cut=True))                                              # nostrils, lips
    # ears held out level, a little drooping, cupped to the front
    F.append(cone((.090,.985,1.310),(.135,.975,1.306),.026,.032,.022,'ear')); F.append(ball((.192,.968,1.288),(.090,.019,.044),.016,'ear',0,-.16)); F.append(ball((.196,.991,1.288),(.072,.014,.029),.008,'ear',0,-.16,cut=True))
    F.append(cone((.105,.54,.96),(.140,.415,.715),.135,.085,.070,'humerus',.70)); F.append(cone((.140,.415,.715),(.128,.455,.405),.080,.041,.035,'forearm',.88)); F.append(ball((.128,.465,.392),(.039,.043,.062),.022,'forearm'))
    F.append(cone((.128,.458,.375),(.128,.452,.150),.0290,.0275,.016,'hand')); F.append(ball((.128,.450,.138),(.034,.040,.040),.016,'hand')); F.append(ball((.128,.415,.118),(.026,.017,.020),.010,'hand'))
    F.append(cone((.128,.455,.125),(.128,.488,.070),.0310,.036,.014,'ftoes')); F.append(cone((.128,.480,.062),(.128,.513,.020),.043,.052,.010,'ftoes')); F.append(cone((.128,.560,.10),(.128,.575,-.01),.007,.008,.008,'ftoes',cut=True))
    F.append(cone((.105,-.66,1.00),(.158,-.47,.735),(.185),.112,.080,'femur',.60)); F.append(ball((.092,-.765,.900),(.078,.120,.225),.07,'femur')); F.append(cone((.158,-.47,.735),(.128,-.735,.475),.104,.038,.045,'tibia',.72)); F.append(ball((.128,-.752,.470),(.029,.043,.060),.020,'tibia')); F.append(cone((.128,-.735,.560),(.115,-.690,.74),.030,.075,.06,'tibia',.7))      # hock and its tendon
    F.append(cone((.128,-.742,.455),(.128,-.728,.150),.0315,.0275,.016,'foot')); F.append(ball((.128,-.728,.138),(.033,.040,.040),.016,'foot')); F.append(ball((.128,-.764,.118),(.026,.017,.020),.010,'foot'))
    F.append(cone((.128,-.722,.125),(.128,-.690,.070),.0310,.035,.014,'htoes')); F.append(cone((.128,-.698,.062),(.128,-.665,.020),.042,.050,.010,'htoes')); F.append(cone((.128,-.617,.10),(.128,-.603,-.01),.007,.008,.008,'htoes',cut=True))
    F.append(ball((.040,-.560,.605),(.060,.090,.060),.045,'spine1')); F.append(cone((.045,-.53,.565),(.047,-.525,.528),.011,.008,.012,'spine1')); F.append(cone((.045,-.61,.565),(.047,-.612,.530),.011,.008,.012,'spine1'))      # a small udder
    Tl=curve([(0,-.880,1.165),(0,-.950,1.085),(0,-.965,.86),(0,-.955,.56)],10)
    for i in range(9): F.append(cone(Tl[i],Tl[i+1],.030-.0021*i,.0279-.0021*i,.022,'tail%d'%(1+i//3)))
    J=dict(pelvis=(0,-.62,1.06),spine1=(0,-.34,1.07),spine2=(0,.0,1.07),chest=(0,.40,1.08),neck1=(0,.63,1.09),neck2=(0,.80,1.165),head=(0,.980,1.275),nose=(0,1.385,1.03),
        humerus=(.115,.545,.93),forearm=(.140,.415,.715),hand=(.128,.460,.395),ftoes=(.128,.450,.135),ftip=(.128,.530,.025),femur=(.110,-.63,.97),tibia=(.158,-.47,.735),foot=(.128,-.742,.470),htoes=(.128,-.728,.135),htip=(.128,-.648,.025),
        ear=(.090,.985,1.310),eartip=(.275,.955,1.280),tail1=Tl[0],tail2=Tl[3],tail3=Tl[6],tailtip=Tl[9])
    for f in F:      # a little taller and shorter than the drawing
        f.f=(lambda g:lambda P:g(P/SC))(f.f); f.lo=f.lo*SC; f.hi=f.hi*SC
        if not isinstance(f.bone,str): f.bone=[(n,y*SC[1]) for n,y in f.bone]
    J={k:tuple(A(*v)*SC) for k,v in J.items()}
    return dict(forms=F,J=J,vox=.0070,box=((-.36,-.97,-.03),(.36,1.36,1.56)),horns=[(horn(0),'head',True)],eyes=[(tuple(A(.0935,1.117,1.244)*SC),.0235,'head')],tris=12500,size=.80)
def horn(k):
    """0 a wide lyre, 1 a long crescent, 2 short and thick"""
    c,r=[([(.050,.975,1.365),(.135,.962,1.400),(.235,.955,1.490),(.285,.975,1.625),(.268,1.005,1.765),(.232,1.015,1.860)],.0315),([(.050,.975,1.365),(.150,.960,1.385),(.275,.960,1.450),(.355,.990,1.570),(.375,1.030,1.700),(.350,1.055,1.810)],.0330),([(.050,.975,1.365),(.110,.968,1.388),(.170,.968,1.435),(.200,.985,1.505),(.198,1.000,1.560)],.0300)][k]
    n=26; return curve(c,n)*SC,np.interp(np.linspace(0,1,n),[0,.06,.35,.75,.94,1],[r*1.14,r,r*.82,r*.50,r*.20,.002])
def skin(p,n,on,ao,noise,fbm,eyes):
    """R how light the hair is, G how dark the points are (legs, face, hump, tail), B how pale (belly, inner legs, rings round eye and muzzle), H relief"""
    p=p/SC; eyes=[(A(*c)/SC,r0,b) for c,r0,b in eyes]
    x,y,z=np.abs(p[:,0]),p[:,1],p[:,2]; head=on('head'); neck=on('neck1','neck2'); ear=on('ear_R','ear_L'); tail=on('tail1','tail2','tail3'); fore=on('forearm_R','forearm_L','hand_R','hand_L','ftoes_R','ftoes_L'); hind=on('tibia_R','tibia_L','foot_R','foot_L','htoes_R','htoes_L'); legs=np.clip(fore+hind,0,1); trunk=on('spine1','spine2','chest')*(z>.6)
    hair=noise(p*A(3.,1.,1.6),95,2); rough=noise(p*A(2.5,1.,1.4),38,5); H=.00055*hair+.0005*rough+.0010*fbm(p,11,3)
    rib=np.sin((y+.22*(z-.85)-.02)*2*np.pi/.078)*ss(-.36,-.26,y)*ss(.24,.12,y)*ss(.60,.72,z)*ss(1.12,1.02,z)*ss(.12,.20,x); H+=.0013*rib
    lap=ss(.045,.012,x)*ss(.52,.62,y)*ss(1.10,1.02,z)*(1-head*.5); fold=np.sin((y*.86+z*.42)*2*np.pi/.047+3*noise(p,7,1)); H+=.0030*lap*fold; fn=neck*ss(.45,.8,-np.abs(n[:,2])+1)*np.sin((y*.93-z*.36)*2*np.pi/.052+5*noise(p,6,4)); H+=.0014*np.clip(fn,-1,.4)*(1-lap)
    wr=head*np.sin(((y-1.0)*.62-(z-1.2)*.78)*2*np.pi/.021+4*noise(p,16,3))*ss(.06,.0,np.abs(y-1.15))*ss(.075,.05,x); H+=.0005*wr
    crease=np.clip(-(lap*fold+.6*np.clip(fn,-1,0)+.22*rib)*.5,0,1)
    L=(.78+.20*hair+.22*rough+.18*fbm(p,6,9))*(1-.26*crease); L*=.40+.60*ao
    for c0,r0,_ in eyes: e=np.linalg.norm(np.stack([x,y,z],1)-A(*c0),axis=1); L*=1-.8*ss(r0*1.8,r0*1.12,e)
    wob=fbm(p,5,6)*.10
    G=np.clip(ss(.52+wob,.30+wob,z)*legs*.75+ss(1.18,1.32,y+wob*.3)*head*.75+ss(1.28,1.40,z)*(1-head)*(1-ear)*(y<.65)*.65+tail*ss(.95,.65,z)+ear*ss(.18,.27,x)*.8+neck*ss(1.0,.75,z)*.28+on('chest')*ss(.80,.58,z)*.25+head*ss(1.34,1.25,z)*.10,0,1)
    ring=np.zeros(len(p))
    for c0,r0,_ in eyes: e=np.linalg.norm(np.stack([x,y,z],1)-A(*c0),axis=1); ring=np.maximum(ring,ss(r0*2.9,r0*1.7,e))
    muz=head*np.exp(-((y-1.285+.35*(z-1.05))/.030)**2)
    B=np.clip(ss(.45,.95,-n[:,2]+wob)*ss(.80,.62,z)*(1-legs)*.9+legs*ss(.02,-.6,n[:,0]*np.sign(p[:,0]))*ss(.25,.45,z)*.6+ring*.55+muz*.8+ear*ss(.0,.5,n[:,1])*.55+head*ss(1.16,1.05,z)*ss(1.26,1.1,y)*.4,0,1)
    return np.stack([L,G,B],1),H
def rest(P):
    """where the skin is on a standing animal, kept with every corner of the mesh: the coat pattern hangs on this. w: how much of the hump"""
    Q=P/SC; h=ss(1.20,1.36,Q[:,2])*ss(.10,.22,Q[:,1])*ss(.66,.56,Q[:,1]); return np.concatenate([Q[:,[0]],Q[:,[2]],-Q[:,[1]],h[:,None]],1)
def more_horns(write,cv,bone):
    """the other two shapes, as parts of their own: every animal shows one"""
    for k in (1,2):
        v,nn,uv,f,o=[],[],[],[],0
        for sg in (1,-1):
            K,r0=horn(k); K=K*A(sg,1,1); t=nrm(np.gradient(K,axis=0)); sd=nrm(np.cross(t,A(1,.05,0))); bt=np.cross(t,sd); m=14; L=len(K)
            for i in range(L):
                for j in range(m+1): a=2*np.pi*j/m; dr=sd[i]*np.cos(a)+bt[i]*np.sin(a); v.append(K[i]+dr*r0[i]); nn.append(dr); uv.append((j/m*.72+.01,i/(L-1)*.97+.015))
            for i in range(L-1):
                for j in range(m): q=o+i*(m+1)+j; f+=[(q,q+1,q+m+1),(q+1,q+m+2,q+m+1)]
            o+=L*(m+1)
        v,nn,uv,f=map(np.array,(v,nn,uv,f)); fn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); w=(fn*nn[f[:,0]]).sum(1)<0; f[w]=f[w][:,::-1]; b=np.zeros((len(v),4),int); b[:,0]=bone; h=np.zeros((len(v),4)); h[:,0]=1
        write('horn%d'%(k+1),cv(v),cv(nn),nrm(np.cross(cv(nn),A(.3,.5,.8))),uv,f[:,[0,2,1]],b,h)
