"""out/<crocodile|guineafowl>_raw.npz -> out/<name>_static.bin (Godot axes, wing mask in the colour)."""
import numpy as np,os
O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'out')
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
for n,sc in (('crocodile',.92),('guineafowl',.82)):
    d=np.load(f'{O}/{n}_raw.npz'); V,F,uv=d['V']*sc,d['F'],d['uv']; w=np.zeros(len(V))
    if n=='crocodile':                                     # straighten the curved spine
        ys=np.linspace(V[:,1].min(),V[:,1].max(),24); mid=[np.median(V[np.abs(V[:,1]-y)<.12][:,0]) if (np.abs(V[:,1]-y)<.12).any() else 0 for y in ys]; mid=np.convolve(np.pad(mid,2,mode='edge'),np.ones(5)/5,'valid'); V[:,0]-=np.interp(V[:,1],ys,mid)
    else: V[:,0]-=np.median(V[V[:,2]<.18][:,0]); w=ss(0,.05,(np.abs(V[:,0])-.055)*.6+(V[:,2]-.20)*.8)*(V[:,1]<.20)
    _,k=np.unique(np.round(d['V']/2e-5).astype(np.int64),axis=0,return_inverse=True); k=k.ravel(); fn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); N=np.zeros((k.max()+1,3)); [np.add.at(N,k[F[:,j]],fn) for j in range(3)]; N=N[k]; N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-12
    cv=lambda a:np.stack([a[:,0],a[:,2],-a[:,1]],1); f=F[:,[0,2,1]]; print(n,V.min(0).round(2),V.max(0).round(2),'wing verts',int((w>.5).sum()))
    with open(f'{O}/{n}_static.bin','wb') as h:
        h.write(np.array([len(V),f.size],np.int32).tobytes())
        for a in (cv(V),cv(N),uv*[1,-1]+[0,1],w): h.write(np.ascontiguousarray(a,np.float32).tobytes())
        h.write(np.ascontiguousarray(f,np.int32).tobytes())
