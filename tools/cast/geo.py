# geo.py : reading models, and finding the camera from which a model matches its drawing
import json,struct,os,numpy as np
from PIL import Image
W=os.path.expanduser('~/Projects/ncp-cast-work')
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32};NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def glb(p):
    b=open(p,'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);B=b[28+n:]
    def acc(i):
        a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];c=NC[a['type']];t=np.dtype(CT[a['componentType']]);o=v.get('byteOffset',0)+a.get('byteOffset',0);st=v.get('byteStride',0) or t.itemsize*c
        r=np.frombuffer(B,np.uint8,(a['count']-1)*st+t.itemsize*c,o);r=np.lib.stride_tricks.as_strided(r,(a['count'],t.itemsize*c),(st,1)).copy().view(t).reshape(a['count'],c)
        return r.astype(np.float32)/np.iinfo(t).max if a.get('normalized') else r
    q=j['meshes'][0]['primitives'][0];A=q['attributes']
    return dict(v=acc(A['POSITION']).astype(np.float64),n=acc(A['NORMAL']) if 'NORMAL' in A else None,f=acc(q['indices']).reshape(-1,3).astype(np.int64),c=acc(A['COLOR_0'])[:,:3] if 'COLOR_0' in A else None)
def dense(i):   # the dense model of a character; a fox comes looking at us and is turned side-on, nose to the left, as it was drawn
    g=glb(f'm3/{i}_hi.glb')
    if 'fox' in i: v=g['v'];g['v']=np.stack([-v[:,2],v[:,1],v[:,0]],1)
    return g
def normals(v,f):
    a=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]);n=np.zeros_like(v)
    for k in range(3): np.add.at(n,f[:,k],a)
    return n/np.maximum(np.linalg.norm(n,axis=1),1e-12)[:,None]
def project(v,q):   # q: scale px, 1/distance, tx, ty, pitch, yaw -> pixels and depth (larger is nearer)
    s,k,tx,ty,p,y=q;cp,sp,cy,sy=np.cos(p),np.sin(p),np.cos(y),np.sin(y)
    x=v[:,0]*cy+v[:,2]*sy;z=-v[:,0]*sy+v[:,2]*cy;yy=v[:,1]*cp-z*sp;z=v[:,1]*sp+z*cp;w=1/(1-k*z)
    return np.stack([x*w*s+tx,-yy*w*s+ty],1),z
def mask_of(img):   # the figure on its white ground: what the white cannot be reached from the border through
    import cv2
    a=np.asarray(img.convert('RGB')).astype(int);w=(a.min(2)>=247)
    # a soft shadow on the floor is ground too: near-grey, light, without edges, in the lowest part of the picture
    f=cv2.GaussianBlur(a.astype(np.float32),(0,0),1.5);g=np.hypot(cv2.Sobel(f.mean(2),cv2.CV_32F,1,0),cv2.Sobel(f.mean(2),cv2.CV_32F,0,1))/8;fox=a.shape[1]>a.shape[0];sh=(f.max(2)-f.min(2)<(26 if fox else 9))&(f.min(2)>=(150 if fox else 170))&(g<2.2);sh[:int((.7 if fox else .72)*len(sh))]=False;w=(w|sh).astype(np.uint8)
    h,l=cv2.connectedComponents(w,connectivity=4);edge=set(np.unique(np.concatenate([l[0],l[-1],l[:,0],l[:,-1]])))-{0}
    # and so is a flat white window between the feet, or under a fox's belly
    k,cc,st,ce=cv2.connectedComponentsWithStats(((a.min(2)>=(243 if fox else 246))&(g<1.2)).astype(np.uint8),connectivity=4)
    for i in range(1,k):
        if st[i,4]>1200 and ce[i,1]>(.45 if fox else .84)*len(a): edge|=set(np.unique(l[cc==i]))-{0};w[cc==i]=1
    h,l2=cv2.connectedComponents(w,connectivity=4);edge=set(np.unique(l2[np.isin(l,list(edge))]))-{0};l=l2
    bg=np.isin(l,list(edge))&(w>0);m=(~bg).astype(np.uint8);n,l,st,_=cv2.connectedComponentsWithStats(m);return l==1+np.argmax(st[1:,4])
def fit_camera(v,m):
    import cv2
    from scipy.optimize import minimize
    h,w=m.shape;q=4;H,Wd=h//q,w//q;M=cv2.resize(m.astype(np.uint8),(Wd,H),interpolation=cv2.INTER_AREA)>0
    dout=cv2.distanceTransform((~M).astype(np.uint8),cv2.DIST_L2,3);r=np.random.default_rng(1);p=v[r.permutation(len(v))[:60000]]
    ys,xs=np.nonzero(M);top,bot=ys.min(),ys.max();s0=(bot-top)/np.ptp(v[:,1]);x0=np.array([s0,.25,(xs.min()+xs.max())/2,(top+bot)/2+s0*(v[:,1].max()+v[:,1].min())/2,0,0])
    k3=np.ones((3,3),np.uint8);sc=np.array([s0*.03,.15,3,3,.04,.03])
    def loss(t):
        u,_=project(p,x0+t*sc);i=np.round(u).astype(int);ok=(i[:,0]>=0)&(i[:,0]<Wd)&(i[:,1]>=0)&(i[:,1]<H);R=np.zeros((H,Wd),np.uint8);R[i[ok,1],i[ok,0]]=1;R=cv2.erode(cv2.dilate(R,k3,iterations=2),k3,iterations=2)>0
        din=cv2.distanceTransform((~R).astype(np.uint8),cv2.DIST_L2,3)
        return (dout[R]).sum()/R.sum()+(din[M]).sum()/M.sum()+.002*(t**2).sum()+(5*(~ok).mean())
    best=None;rg=np.random.default_rng(3);I=np.eye(6)
    for k in(-.7,.3,1.3):           # near, middling and far eyes; then settle the best one
        st=np.array([0,k,0,0,.5*(k+.7),0]);z=minimize(loss,st,method='Nelder-Mead',options=dict(maxiter=350,maxfev=450,xatol=.005,fatol=1e-5,initial_simplex=np.vstack([st]+[st+I[i]*.9 for i in range(6)])))
        if best is None or z.fun<best.fun: best=z
    for r_ in(.6,.3):
        z=minimize(loss,best.x,method='Nelder-Mead',options=dict(maxiter=400,maxfev=500,xatol=.003,fatol=1e-5,initial_simplex=np.vstack([best.x]+[best.x+I[i]*r_*(1 if rg.random()<.5 else -1) for i in range(6)])))
        if z.fun<best.fun: best=z
    x=x0+best.x*sc;x[[0,2,3]]*=q;x[2:4]+=(q-1)/2;u,_=project(v,x);i=np.round(u).astype(int);ok=(i[:,0]>=0)&(i[:,0]<w)&(i[:,1]>=0)&(i[:,1]<h);R=np.zeros((h,w),np.uint8);R[i[ok,1],i[ok,0]]=1;R=cv2.erode(cv2.dilate(R,k3,iterations=3),k3,iterations=3)>0
    return x,(R&m).sum()/(R|m).sum(),R

def filled(v,n,c,f,px):   # extra points on every triangle that is larger than a pixel (px: pixels per unit), so that a picture made of points has no holes
    e=np.max([np.linalg.norm(v[f[:,a]]-v[f[:,b]],axis=1) for a,b in((0,1),(1,2),(2,0))],0)*px;V,N,C=[v],[n],[c];k=np.clip(np.ceil(e/1.1).astype(int),1,40)
    for q in np.unique(k):
        if q<2: continue
        t=f[k==q];i,j=np.meshgrid(np.arange(q+1),np.arange(q+1));m=(i+j<=q);b=np.stack([i[m],j[m],q-i[m]-j[m]],1)/q;b=b[b.max(1)<1]
        for a,o in((v,V),(n,N),(c,C)): o.append(np.einsum('tkc,sk->tsc',a[t],b).reshape(-1,3))
    return np.concatenate(V),np.concatenate(N),np.concatenate(C).astype(np.float32)
def splat(v,n,c,x,shape,r=2):   # what the drawing's eye sees of the model: colour, depth, and which vertices show
    import cv2
    h,w=shape;u,z=project(v,x);cp,sp,cy,sy=np.cos(x[4]),np.sin(x[4]),np.cos(x[5]),np.sin(x[5]);nz=n[:,1]*sp+(-n[:,0]*sy+n[:,2]*cy)*cp
    D=np.full((h+8,w+8),-9.,np.float32);C=np.zeros((h+8,w+8,3),np.float32);i=np.round(u).astype(int)+4;ok=(i[:,0]>=r)&(i[:,0]<w+8-r)&(i[:,1]>=r)&(i[:,1]<h+8-r)&(nz>0);o=np.nonzero(ok)[0];o=o[np.argsort(z[o])]
    for dx in range(-r+1,r):
        for dy in range(-r+1,r):
            X,Y=i[o,0]+dx,i[o,1]+dy;E=np.full_like(D,-9.);E[Y,X]=z[o];Q=np.zeros_like(C);Q[Y,X]=c[o];b=E>D+(.004 if dx or dy else 0);D[b]=E[b];C[b]=Q[b]
    C,D=C[4:-4,4:-4],D[4:-4,4:-4];H=(D<-5)&(cv2.morphologyEx((D>-5).astype(np.uint8),cv2.MORPH_CLOSE,np.ones((5,5)))>0)   # pinholes between the points are closed
    if H.any():
        k=np.ones((5,5),np.float32);W=(D>-5).astype(np.float32);g=cv2.filter2D(W,-1,k)+1e-6;C=np.where(H[...,None],np.stack([cv2.filter2D(C[...,q]*W,-1,k)/g for q in range(3)],2),C);D=np.where(H,cv2.filter2D(D*W,-1,k)/g,D).astype(np.float32)
    return C.astype(np.float32),D,u,z,nz
def flow_to(draw,m,C,D,limit=16):  # per pixel of the model's picture: where that spot is in the drawing
    import cv2
    R=(D>-5)
    def prep(a,k):
        g=cv2.cvtColor((np.clip(a,0,1)*255).astype(np.uint8),cv2.COLOR_RGB2LAB).astype(np.float32);l=g[...,0];k=k.astype(np.float32);bl=lambda q,s:cv2.GaussianBlur(q,(0,0),s)
        mu=bl(l*k,24)/np.maximum(bl(k,24),.05);sd=np.sqrt(np.maximum(bl((l-mu)**2*k,24)/np.maximum(bl(k,24),.05),20));l=np.clip((l-mu)/sd*34+150,40,255)*k
        return bl(l,1.0).astype(np.uint8)
    A,B=prep(C,R),prep(draw,m);d=cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM);d.setFinestScale(1);d.setPatchSize(16);d.setPatchStride(4);d.setVariationalRefinementAlpha(40.)
    f=d.calc(A,B,None);b=d.calc(B,A,None);h,w=m.shape;gx,gy=np.meshgrid(np.arange(w,dtype=np.float32),np.arange(h,dtype=np.float32))
    back=cv2.remap(b,gx+f[...,0],gy+f[...,1],cv2.INTER_LINEAR);e=np.linalg.norm(f+back,axis=2);good=((e<3)&R&(np.linalg.norm(f,axis=2)<limit)).astype(np.float32)+1e-4
    return np.stack([cv2.GaussianBlur(f[...,k]*good,(0,0),7)/cv2.GaussianBlur(good,(0,0),7) for k in(0,1)],2),good>.5
