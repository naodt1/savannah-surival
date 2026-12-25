"""The shapes of the big animals, given as anatomy: every form belongs to a bone. x right, y forward, z up, metres.
Used by sculpt_beasts.py (Blender: surface, UVs) and paint_beasts.py (python3: skeleton weights, skin)."""
import numpy as np
A=lambda *v:np.array(v,float)
def nrm(v): v=np.asarray(v,float); return v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def spline(x,xs,ys):
    """smooth curve through the points (Catmull-Rom slopes)"""
    xs=np.asarray(xs,float); ys=np.asarray(ys,float); m=np.gradient(ys,xs,axis=0); x=np.clip(x,xs[0],xs[-1]); i=np.clip(np.searchsorted(xs,x)-1,0,len(xs)-2); h=xs[i+1]-xs[i]; t=(x-xs[i])/h; h,t=[q.reshape(q.shape+(1,)*(ys.ndim-1)) for q in (h,t)]
    return (2*t**3-3*t*t+1)*ys[i]+(t**3-2*t*t+t)*h*m[i]+(3*t*t-2*t**3)*ys[i+1]+(t**3-t*t)*h*m[i+1]
class Form:
    """bone: a name, or [(name, y), ...] for a trunk shared along its length. side forms are mirrored (evaluated on |x|)."""
    def __init__(s,f,lo,hi,k,bone,cut=False): s.f,s.lo,s.hi,s.k,s.bone,s.cut=f,A(*lo),A(*hi),k,bone,cut
def cone(a,b,ra,rb,k,bone,flat=1.,cut=False):
    """a limb from a to b; flat < 1 makes it narrower from side to side"""
    a,b=A(*a),A(*b); d=b-a; L=d@d; r=max(ra,rb)
    def f(P): q=P-a; t=np.clip((q@d)/L,0,1); q=q-t[...,None]*d; q=q*A(1/flat,1,1); return np.sqrt((q*q).sum(-1))-(ra+(rb-ra)*t)
    return Form(f,np.minimum(a,b)-r,np.maximum(a,b)+r,k,bone,cut)
def ball(c,r,k,bone,pitch=0.,yaw=0.,cut=False):
    """an egg with three radii; pitch tips its front up"""
    c=A(*c); r=A(*(r if np.ndim(r) else (r,r,r))); cp,sp,cy,sy=np.cos(pitch),np.sin(pitch),np.cos(yaw),np.sin(yaw)
    def f(P):
        q=P-c; x=q[...,0]*cy+q[...,1]*sy; y=-q[...,0]*sy+q[...,1]*cy; z=q[...,2]; q=np.stack([x,y*cp+z*sp,-y*sp+z*cp],-1); k0=np.sqrt(((q/r)**2).sum(-1)); k1=np.sqrt(((q/r**2)**2).sum(-1)); return k0*(k0-1)/(k1+1e-9)
    m=r.max(); return Form(f,c-m,c+m,k,bone,cut)
def loft(rows,k,bone,n=2.2):
    """a trunk along y: rows of y, top z, bottom z, half width, how much narrower the top is (0..1)"""
    R=np.array(rows,float); R=R[np.argsort(R[:,0])]; y0,y1=R[0,0],R[-1,0]
    def f(P):
        y=P[...,1]; q=spline(y,R[:,0],R[:,1:]); top,bot,w,pk=[q[...,i] for i in range(4)]; zc=(top+bot)/2; h=np.maximum((top-bot)/2,.02); u=(P[...,2]-zc)/h; w=np.maximum(w,.02)*(1-pk*ss(-.4,1.,u)*.6)
        rr=((np.abs(P[...,0])/w)**n+np.abs(u)**n)**(1/n); d=(rr-1)*np.minimum(w,h); over=np.maximum(np.maximum(y0-y,y-y1),0); return np.where(over>0,np.sqrt(np.maximum(d,0)**2+over**2),d)
    W=R[:,3].max(); return Form(f,(-W,y0,R[:,2].min()),(W,y1,R[:,1].max()),k,bone)
def sheet(O,U,V_,poly,thick,bow,k,bone,rnd=.03):
    """a thin ear: outline in (u,v) on the plane O + u U + v V, bent by bow(u,v)"""
    O,U,V_=A(*O),nrm(U),nrm(V_); N=np.cross(U,V_); pg=np.array(poly,float); C=np.array([O+U*u+V_*v for u,v in poly])
    def f(P):
        q=P-O; u,v,n=q@U,q@V_,q@N; d=np.full(u.shape,1e9); ins=np.zeros(u.shape,bool)
        for i in range(len(pg)):
            a,b=pg[i],pg[(i+1)%len(pg)]; e=b-a; wx,wy=u-a[0],v-a[1]; t=np.clip((wx*e[0]+wy*e[1])/(e@e),0,1); d=np.minimum(d,np.hypot(wx-e[0]*t,wy-e[1]*t)); c=(a[1]>v)!=(b[1]>v); ins^=c&(u<(b[0]-a[0])*(v-a[1])/(b[1]-a[1]+1e-12)+a[0])
        e=np.where(ins,-d,d)-rnd; g=np.abs(n-bow(u,v))-thick; return smin(-np.minimum(-e,-g)*1.,np.maximum(e,g),.001)
    return Form(f,C.min(0)-.2,C.max(0)+.2,k,bone)
def curve(pts,n):
    p=np.array(pts,float); t=np.linspace(0,1,len(p)); return spline(np.linspace(0,1,n),t,p)
def field(forms,P,floor=None):
    """distance to the skin at the points P (..., 3)"""
    Q=P*A(1,1,1); Q=Q.copy(); Q[...,0]=np.abs(Q[...,0]); d=np.full(Q.shape[:-1],1e3); sh=Q.reshape(-1,3); dd=d.reshape(-1)
    for F in forms:
        m=.16+F.k; i=np.flatnonzero(((sh>F.lo-m)&(sh<F.hi+m)).all(1)); e=F.f(sh[i]); o=dd[i]
        dd[i]=-smin(-o,e,F.k) if F.cut else smin(o,e,F.k) if F.k>0 else np.minimum(o,e)
    if floor is not None: dd[:]=-smin(-dd,sh[:,2]-floor,.02)
    return dd.reshape(d.shape)

# ------------------------------------------------------------------------------------------------ elephant (a cow, 2.75 m at the shoulder)
def elephant():
    body=[('pelvis',-.80),('spine1',-.42),('spine2',.05),('chest',.62)]; F=[]
    F.append(loft([(-1.36,1.94,1.72,.10,.2),(-1.29,2.14,1.54,.31,.3),(-1.12,2.40,1.34,.49,.4),(-.84,2.585,1.17,.61,.45),(-.45,2.60,1.075,.70,.5),(0,2.58,1.085,.73,.55),(.40,2.68,1.155,.68,.6),(.72,2.74,1.26,.58,.6),(1.0,2.62,1.42,.44,.5),(1.18,2.46,1.62,.30,.4)],.02,body,2.15))
    F.append(cone((0,.80,2.18),(0,1.32,2.28),.50,.40,.16,[('chest',.82),('neck1',1.02),('neck2',1.22),('head',1.38)],.80))
    F.append(ball((.16,.62,2.42),(.24,.30,.36),.14,'chest')); F.append(ball((.27,-.86,2.12),(.30,.42,.46),.14,'pelvis'))      # shoulder blade, hips
    # skull: high double-domed brow, hollow temples, deep cheeks
    H='head'; F.append(ball((0,1.42,2.36),(.315,.38,.44),.10,H,-.35)); F.append(ball((.10,1.42,2.66),(.17,.22,.17),.10,H)); F.append(ball((0,1.62,2.12),(.235,.28,.34),.10,H,-.3)); F.append(ball((.215,1.36,2.05),(.13,.21,.26),.09,H))
    F.append(ball((.325,1.50,2.45),(.055,.12,.13),.09,H,cut=True)); F.append(ball((.265,1.62,2.285),(.060,.075,.052),.035,H)); F.append(ball((.297,1.635,2.292),(.030,.040,.016),.012,H,cut=True))
    F.append(cone((.12,1.62,1.96),(.185,1.84,1.76),.125,.092,.07,H))                                         # tusk sockets
    F.append(cone((0,1.42,1.90),(0,1.71,1.66),.150,.070,.07,H,.85))                                          # lower jaw
    T=curve([(0,1.70,2.12),(0,1.87,1.78),(0,1.965,1.40),(0,1.985,1.02),(0,1.975,.66),(0,2.00,.36),(0,2.10,.17),(0,2.20,.16)],22); r=np.interp(np.linspace(0,1,22),[0,.15,.4,.7,.93,1],[.225,.195,.150,.108,.070,.062])
    for i in range(21): F.append(cone(T[i],T[i+1],r[i],r[i+1],.03,'trunk%d'%min(1+int(i/21*5),5) if i>1 else H,.94))
    F.append(cone((.02,2.17,.165),(.02,2.26,.165),.017,.013,.01,'trunk5',cut=True)); F.append(ball((0,2.225,.205),(.022,.045,.022),.02,'trunk5'))
    # legs: pillars on wide cushions
    F.append(cone((.30,.66,2.05),(.36,.60,1.38),.37,.235,.13,'humerus',.72)); F.append(cone((.36,.60,1.38),(.345,.68,.66),.215,.158,.05,'forearm',.92)); F.append(cone((.345,.68,.66),(.345,.70,.20),.152,.165,.04,'hand')); F.append(cone((.345,.70,.20),(.345,.72,.06),.172,.196,.03,'ftoes'))
    F.append(cone((.28,-.82,1.90),(.36,-.68,1.16),.43,.265,.14,'femur',.78)); F.append(cone((.36,-.68,1.16),(.335,-.86,.58),.240,.150,.07,'tibia',.92)); F.append(cone((.335,-.86,.58),(.335,-.86,.20),.147,.154,.04,'foot')); F.append(cone((.335,-.86,.20),(.335,-.84,.06),.152,.176,.03,'htoes'))
    F.append(ball((.36,.50,1.36),(.10,.14,.17),.07,'humerus')); F.append(ball((.37,-.58,1.20),(.12,.12,.18),.07,'femur'))
    for x,y,rr,b in ((.345,.72,.196,'ftoes'),(.335,-.84,.176,'htoes')):
        for a in (-62,-31,0,31,62)[(0 if b=='ftoes' else 1):(5 if b=='ftoes' else 4)]: q=np.radians(a); F.append(ball((x+np.sin(q)*rr*.93,y+np.cos(q)*rr*.93,.058),(.036,.036,.050),.012,b,0,-q))
    # ears, shaped like the map of Africa, folded over along the top
    pg=[(u*1.14,v*1.14) for u,v in [(0,.12),(.14,.24),(.34,.27),(.55,.20),(.70,.04),(.755,-.16),(.72,-.36),(.61,-.54),(.49,-.72),(.40,-.92),(.30,-1.0),(.22,-.90),(.15,-.72),(.05,-.55),(0,-.40)]]
    bow=lambda u,v:.10*np.sin(np.clip(u,0,.9)*3.3)+.020*np.sin(v*17+u*6)*ss(.30,.75,u)+.13*ss(.12,.30,v)*u-.05*ss(-.5,-1.,v)
    F.append(sheet((.315,1.24,2.40),(.62,-.785,0),(-.10,-.04,.99),pg,.0145,bow,.030,'ear',.012))
    F.append(cone((.26,1.34,2.55),(.33,1.24,2.0),.06,.05,.08,H))
    Tl=curve([(0,-1.30,2.16),(0,-1.40,1.98),(0,-1.42,1.62),(0,-1.41,1.18)],10);
    for i in range(9): F.append(cone(Tl[i],Tl[i+1],.075-.0048*i,.0702-.0048*i,.03,'tail%d'%(1+i//3)))
    J=dict(pelvis=(0,-.80,2.10),spine1=(0,-.42,2.16),spine2=(0,.05,2.16),chest=(0,.62,2.14),neck1=(0,1.00,2.24),neck2=(0,1.20,2.28),head=(0,1.36,2.30),nose=(0,1.80,1.95),
        humerus=(.30,.62,2.0),forearm=(.36,.60,1.38),hand=(.345,.68,.66),ftoes=(.345,.70,.17),ftip=(.345,.88,.03),femur=(.28,-.80,1.88),tibia=(.36,-.68,1.16),foot=(.335,-.86,.58),htoes=(.335,-.86,.17),htip=(.335,-.70,.03),
        ear=(.315,1.24,2.30),eartip=(.75,.70,2.30),tail1=Tl[0],tail2=Tl[3],tail3=Tl[6],tailtip=Tl[9]); q=[T[2],T[6],T[10],T[14],T[18],T[21]]
    for i in range(5): J['trunk%d'%(i+1)]=q[i]
    J['trunktip']=q[5]
    tusk=(curve([(.165,1.76,1.84),(.215,1.95,1.68),(.262,2.18,1.60),(.275,2.40,1.625),(.255,2.56,1.71)],22),np.interp(np.linspace(0,1,22),[0,.5,.85,1],[.054,.046,.026,.004]))
    return dict(forms=F,J=J,vox=.0135,box=((-1.02,-1.62,-.05),(1.02,2.42,2.95)),horns=[(tusk,'head',True)],eyes=[((.282,1.63,2.292),.030,'head')],tris=15000,size=1.75)

# ------------------------------------------------------------------------------------------------ giraffe (4.8 m)
def giraffe():
    body=[('pelvis',-.52),('spine1',-.25),('spine2',.06),('chest',.42)]; F=[]
    F.append(loft([(-.93,2.38,2.14,.05,.2),(-.85,2.48,2.03,.155,.3),(-.66,2.59,1.93,.25,.45),(-.42,2.66,1.86,.295,.5),(-.10,2.75,1.785,.325,.55),(.20,2.89,1.73,.325,.65),(.42,3.00,1.73,.29,.75),(.62,2.98,1.87,.235,.7),(.78,2.88,2.06,.16,.6),(.86,2.76,2.22,.08,.5)],.02,body,2.1))
    F.append(ball((.15,.48,2.36),(.13,.21,.38),.10,'chest',.25)); F.append(ball((.155,-.55,2.22),(.155,.27,.30),.10,'pelvis')); F.append(ball((0,.70,2.16),(.13,.13,.22),.10,'chest'))
    N=curve([(0,.58,2.62),(0,.82,2.98),(0,1.05,3.38),(0,1.27,3.80),(0,1.46,4.20)],15); r=np.interp(np.linspace(0,1,15),[0,.12,.3,.6,1],[.350,.272,.192,.136,.104]); nb=['chest','neck1','neck1','neck1','neck1','neck1','neck1','neck2','neck2','neck2','neck2','neck2','neck2','neck2']
    for i in range(14): F.append(cone(N[i],N[i+1],r[i],r[i+1],.05,nb[i],.60+.02*i))
    H='head'; F.append(ball((0,1.53,4.30),(.098,.155,.118),.05,H,-.45)); F.append(cone((0,1.62,4.27),(0,1.93,4.055),.092,.058,.05,H,.88)); F.append(ball((0,1.955,4.045),(.060,.075,.056),.035,H,-.5)); F.append(cone((0,1.55,4.17),(0,1.90,3.985),.062,.036,.035,H,.8))
    F.append(ball((0,1.655,4.345),(.034,.075,.032),.05,H,-.55)); F.append(ball((.082,1.615,4.292),(.034,.050,.036),.022,H)); F.append(ball((.108,1.622,4.292),(.022,.030,.014),.008,H,cut=True))
    F.append(cone((.055,1.50,4.38),(.068,1.43,4.545),.032,.024,.022,H)); F.append(ball((.069,1.425,4.555),(.030,.030,.026),.012,H))                                                                   # ossicones
    F.append(ball((.030,2.010,4.066),(.008,.018,.007),.008,H,-.9,cut=True)); F.append(cone((.03,1.99,4.005),(.052,1.82,4.075),.006,.004,.008,H,cut=True))                                                  # nostrils, lips
    F.append(ball((.190,1.445,4.335),(.105,.018,.043),.018,'ear',0,-.30)); F.append(ball((.185,1.466,4.335),(.078,.012,.026),.008,'ear',0,-.30,cut=True))
    F.append(cone((.16,.50,2.42),(.170,.40,1.86),.165,.112,.09,'humerus',.75)); F.append(cone((.170,.40,1.86),(.150,.47,1.03),.108,.060,.04,'forearm',.90)); F.append(ball((.150,.485,1.00),(.056,.066,.095),.03,'forearm')); F.append(cone((.150,.47,1.00),(.150,.465,.26),.050,.040,.02,'hand')); F.append(ball((.150,.462,.245),(.046,.056,.058),.02,'hand'))
    F.append(cone((.150,.475,.22),(.150,.535,.085),.040,.050,.02,'ftoes')); F.append(cone((.150,.520,.10),(.150,.565,.030),.056,.074,.012,'ftoes'))
    F.append(cone((.15,-.57,2.20),(.200,-.38,1.66),.225,.132,.10,'femur',.72)); F.append(cone((.200,-.38,1.66),(.160,-.625,1.04),.122,.052,.06,'tibia',.82)); F.append(ball((.160,-.640,1.03),(.044,.058,.088),.03,'tibia')); F.append(cone((.160,-.630,1.03),(.160,-.615,.26),.047,.039,.02,'foot')); F.append(ball((.160,-.622,.245),(.043,.053,.055),.02,'foot'))
    F.append(cone((.160,-.61,.22),(.160,-.555,.085),.038,.048,.02,'htoes')); F.append(cone((.160,-.57,.10),(.160,-.530,.030),.053,.070,.012,'htoes'))
    F.append(ball((.150,.603,.03),(.006,.05,.08),.012,'ftoes',cut=True)); F.append(ball((.160,-.485,.03),(.006,.05,.08),.012,'htoes',cut=True))
    Tl=curve([(0,-.90,2.42),(0,-1.0,2.26),(0,-1.02,1.98),(0,-1.01,1.66)],10)
    for i in range(9): F.append(cone(Tl[i],Tl[i+1],.045-.003*i,.042-.003*i,.03,'tail%d'%(1+i//3)))
    J=dict(pelvis=(0,-.52,2.40),spine1=(0,-.25,2.46),spine2=(0,.06,2.50),chest=(0,.42,2.56),neck1=N[1],neck2=N[7],head=(0,1.48,4.24),nose=(0,1.98,4.03),
        humerus=(.16,.52,2.36),forearm=(.170,.40,1.86),hand=(.150,.47,1.00),ftoes=(.150,.465,.24),ftip=(.150,.58,.03),femur=(.15,-.55,2.18),tibia=(.200,-.38,1.66),foot=(.160,-.630,1.02),htoes=(.160,-.622,.24),htip=(.160,-.51,.03),
        ear=(.095,1.45,4.33),eartip=(.29,1.42,4.35),tail1=Tl[0],tail2=Tl[3],tail3=Tl[6],tailtip=Tl[9])
    return dict(forms=F,J=J,vox=.0105,box=((-.46,-1.20,-.04),(.46,2.14,4.70)),horns=[],eyes=[((.094,1.62,4.292),.0285,'head')],tris=13000,size=2.0)

# ------------------------------------------------------------------------------------------------ black rhino (1.6 m)
def rhino():
    body=[('pelvis',-.72),('spine1',-.40),('spine2',-.02),('chest',.42)]; F=[]
    F.append(loft([(-1.17,1.26,.94,.10,.2),(-1.10,1.38,.82,.25,.3),(-.92,1.50,.70,.38,.4),(-.65,1.555,.615,.455,.45),(-.30,1.50,.565,.50,.45),(.05,1.475,.56,.505,.5),(.36,1.565,.585,.455,.6),(.60,1.60,.66,.38,.65),(.80,1.52,.78,.29,.6),(.95,1.42,.90,.19,.5)],.02,body,2.15))
    F.append(cone((0,.66,1.20),(0,1.14,1.18),.350,.245,.12,[('chest',.68),('neck1',.84),('neck2',1.02),('head',1.18)],.76)); F.append(ball((0,.62,1.46),(.13,.28,.15),.12,'chest'))
    F.append(ball((.22,.52,1.10),(.19,.25,.38),.11,'chest')); F.append(ball((.22,-.72,1.12),(.24,.36,.38),.12,'pelvis'))
    H='head'; F.append(ball((0,1.19,1.27),(.185,.20,.21),.08,H,-.4)); F.append(cone((0,1.22,1.19),(0,1.62,1.045),.182,.142,.08,H,.88)); F.append(cone((0,1.62,1.06),(0,1.79,.985),.146,.122,.06,H,.95)); F.append(ball((0,1.655,1.125),(.112,.15,.085),.05,H,-.32))
    F.append(cone((0,1.84,.955),(0,1.885,.885),.080,.044,.05,H,.9)); F.append(cone((0,1.20,1.03),(0,1.74,.880),.155,.070,.07,H,.84)); F.append(ball((.13,1.24,1.10),(.075,.15,.13),.06,H))                                   # hooked lip, jaw, cheek
    F.append(cone((.055,1.86,.888),(.112,1.60,.945),.008,.006,.014,H,cut=True)); F.append(ball((.092,1.785,1.010),(.020,.032,.017),.014,H,.3,cut=True)); F.append(ball((.150,1.415,1.205),(.040,.066,.046),.032,H)); F.append(ball((.184,1.425,1.205),(.022,.026,.011),.008,H,cut=True))
    F.append(cone((.105,1.10,1.40),(.150,1.075,1.50),.036,.052,.03,'ear')); F.append(cone((.150,1.075,1.50),(.175,1.065,1.63),.054,.018,.02,'ear')); F.append(cone((.168,1.115,1.47),(.182,1.095,1.60),.030,.008,.012,'ear',cut=True))
    F.append(cone((.23,.56,1.12),(.285,.46,.74),.235,.150,.09,'humerus',.80)); F.append(cone((.285,.46,.74),(.265,.545,.40),.142,.098,.04,'forearm')); F.append(cone((.265,.545,.40),(.265,.555,.17),.092,.098,.03,'hand')); F.append(cone((.265,.555,.17),(.265,.585,.055),.102,.122,.02,'ftoes'))
    F.append(cone((.21,-.72,1.12),(.300,-.52,.76),.290,.165,.10,'femur',.80)); F.append(cone((.300,-.52,.76),(.260,-.79,.42),.160,.104,.06,'tibia',.92)); F.append(cone((.260,-.79,.42),(.260,-.765,.17),.100,.102,.03,'foot')); F.append(cone((.260,-.765,.17),(.260,-.735,.055),.106,.122,.02,'htoes'))
    for x,y,rr,b in ((.265,.585,.122,'ftoes'),(.260,-.735,.114,'htoes')):
        for a in (-58,0,58): q=np.radians(a); F.append(ball((x+np.sin(q)*rr*.88,y+np.cos(q)*rr*.90,.048),(.042,.036,.046),.010,b,0,-q))
    # folds of thick skin: behind the shoulder, before the thigh, round the neck
    for pts,rr,b in (([(.02,.18,1.53),(.36,.20,1.29),(.500,.18,.95),(.40,.16,.64)],.020,'spine2'),([(.05,-.42,1.56),(.42,-.40,1.24),(.495,-.34,.92),(.40,-.26,.63)],.020,'spine1')):
        c=curve(pts,9)
        for i in range(8): F.append(cone(c[i],c[i+1],rr,rr,.055,b,cut=True))
    Tl=curve([(0,-1.12,1.28),(0,-1.20,1.16),(0,-1.22,.98),(0,-1.21,.78)],10)
    for i in range(9): F.append(cone(Tl[i],Tl[i+1],.045-.0028*i,.0422-.0028*i,.025,'tail%d'%(1+i//3)))
    J=dict(pelvis=(0,-.72,1.18),spine1=(0,-.40,1.18),spine2=(0,-.02,1.17),chest=(0,.42,1.20),neck1=(0,.80,1.22),neck2=(0,.99,1.22),head=(0,1.15,1.23),nose=(0,1.88,.95),
        humerus=(.23,.54,1.08),forearm=(.285,.46,.74),hand=(.265,.545,.40),ftoes=(.265,.555,.15),ftip=(.265,.68,.03),femur=(.21,-.72,1.10),tibia=(.300,-.52,.76),foot=(.260,-.80,.42),htoes=(.260,-.765,.15),htip=(.260,-.63,.03),
        ear=(.105,1.10,1.41),eartip=(.175,1.065,1.62),tail1=Tl[0],tail2=Tl[3],tail3=Tl[6],tailtip=Tl[9])
    h1=(curve([(0,1.735,1.10),(0,1.785,1.23),(0,1.820,1.35),(0,1.825,1.46),(0,1.795,1.555)],22),np.interp(np.linspace(0,1,22),[0,.08,.3,.7,1],[.098,.080,.058,.030,.003])); h2=(curve([(0,1.53,1.17),(0,1.550,1.25),(0,1.562,1.33),(0,1.558,1.395)],14),np.interp(np.linspace(0,1,14),[0,.12,.5,1],[.080,.064,.038,.003]))
    return dict(forms=F,J=J,vox=.0085,box=((-.62,-1.34,-.04),(.62,1.98,1.74)),horns=[(h1,'head',False),(h2,'head',False)],eyes=[((.166,1.424,1.205),.0215,'head')],tris=13000,size=1.0)
ALL=dict(elephant=elephant,giraffe=giraffe,rhino=rhino)
def _cattle(): import cattle; return cattle.cattle()
ALL['cattle']=_cattle
