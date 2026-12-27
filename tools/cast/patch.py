# patch.py : small repairs by hand on finished models (m4/<id>.glb). Run after build.py, before rig.py
import sys,io;sys.path.insert(0,'scripts')
sys.argv=[sys.argv[0]]+sys.argv[1:]
import json,struct,numpy as np,cv2
from scipy.spatial import cKDTree
import build as B
def load(i):
    b=open(f'm4/{i}.glb','rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);D=b[28+n:]
    def ac(k): a=j['accessors'][k];v=j['bufferViews'][a['bufferView']];return np.frombuffer(D,{5126:'<f4',5125:'<u4'}[a['componentType']],a['count']*dict(SCALAR=1,VEC2=2,VEC3=3)[a['type']],v['byteOffset']).reshape(a['count'],-1).copy()
    p=j['meshes'][0]['primitives'][0];A=p['attributes'];v=j['bufferViews'][j['images'][0]['bufferView']];im=cv2.imdecode(np.frombuffer(D,np.uint8,v['byteLength'],v['byteOffset']),1)
    return ac(A['POSITION']).astype(float),ac(A['NORMAL']).astype(float),ac(A['TEXCOORD_0']).astype(float),ac(p['indices']).reshape(-1,3).astype(np.int64),im
def save(i,V,N,U,F,im): B.write_glb(f'm4/{i}.glb',V,N,U,F,cv2.imencode('.png',im)[1].tobytes())
def cloth_behind(V,N,U,F,im,x0,x1,y0,y1,back=-1,deep=.004,near=.06):   # fractions of the height, x to the figure's left, seen from behind (back=-1) or the front (1)
    lo=V.min(0);H=np.ptp(V[:,1]);cx=(V[:,0].min()+V[:,0].max())/2;X=(V[:,0]-cx)/H;Y=(V[:,1]-lo[1])/H;mx,my=(x0+x1)/2,(y0+y1)/2;k=(N[:,2]*back>.35)&(np.abs(X-mx)<near)&(np.abs(Y-my)<near+.03)&~((X>x0)&(X<x1)&(Y>y0)&(Y<y1))
    z=V[:,2]*back;k&=z>np.percentile(z[k],40)-.02*H;f=lambda a,b:np.stack([np.ones_like(a),a-mx,b-my,(a-mx)**2],1);c=np.linalg.lstsq(f(X[k],Y[k]),z[k],rcond=None)[0];gx,gy=np.meshgrid(np.linspace(x0,x1,3),np.linspace(y0,y1,4));gx,gy=gx.ravel(),gy.ravel();gz=(f(gx,gy)@c-deep*H)*back
    T=len(im);k2=k&(np.abs(Y-my)<.05);ft=F[k2[F].all(1)];ce=U[ft].mean(1);mu=cv2.blur(im.astype(np.float32),(13,13));sd=np.sqrt(np.maximum(cv2.blur(im.astype(np.float32)**2,(13,13))-mu**2,0)).sum(2);r_=np.clip((ce[:,1]*T).astype(int),0,T-1);c_=np.clip((ce[:,0]*T).astype(int),0,T-1);m_=mu[r_,c_];best=np.argmin(np.abs(m_-np.median(m_,0)).sum(1)+sd[r_,c_]);uv=ce[best];
    n=len(V);nv=np.stack([gx*H+cx,gy*H+lo[1],gz],1);nf=[]
    for r in range(3):
        for q in range(2): a=n+r*3+q;nf+=[(a,a+1,a+4),(a,a+4,a+3)]
    nf=np.array(nf);fn=np.cross(nv[1]-nv[0],nv[4]-nv[0]);nf=nf if fn[2]*back>0 else nf[:,::-1]
    return np.concatenate([V,nv]),np.concatenate([N,np.tile([0,0,float(back)],(len(nv),1))]),np.concatenate([U,np.tile(uv,(len(nv),1))]),np.concatenate([F,nf])
def unstain(V,N,U,F,im,zone,wrong):   # paint in a zone that has the wrong colour takes the colour around it
    T=len(im);tri,bar=B.raster(U,F,T);yy,xx=np.nonzero(tri>=0);t=F[tri[yy,xx]];b=bar[yy,xx][...,None];p=(V[t]*b).sum(1);n=(N[t]*b).sum(1);lo=V.min(0);H=np.ptp(V[:,1]);cx=(V[:,0].min()+V[:,0].max())/2;q=np.stack([(p[:,0]-cx)/H,(p[:,1]-lo[1])/H,p[:,2]/H],1);k=zone(q,n);L=cv2.cvtColor(im[yy,xx][:,None].astype(np.float32)/255,cv2.COLOR_BGR2LAB)[:,0];w=k&wrong(L)
    m=np.zeros((T,T),np.uint8);m[yy[w],xx[w]]=1;w=k&(cv2.dilate(m,np.ones((7,7)))[yy,xx]>0);g=k&~w;d,j=cKDTree(p[g]).query(p[w],k=24);out=im.copy();out[yy[w],xx[w]]=np.median(im[yy[g],xx[g]][j],1).astype(np.uint8);print('repainted',int(w.sum()),'texels');return out
def keeper():
    V,N,U,F,im=load('keeper');im=unstain(V,N,U,F,im,lambda q,n:(q[:,1]>.12)&(q[:,1]<.52)&(np.abs(q[:,0])<.135)&((np.abs(q[:,0])>.086)|(q[:,2]<np.median(V[:,2])/np.ptp(V[:,1])-.01)),lambda L:(L[:,0]>38)&(L[:,1]<26));V,N,U,F=cloth_behind(V,N,U,F,im,-.008,.019,.355,.437);save('keeper',V,N,U,F,im);print('keeper',len(F),'triangles')
def tint(V,N,U,F,im,zone,wrong,to):   # what has the wrong colour in a zone keeps its light and dark and gets the colour "to" (lightness factor, a, b)
    T=len(im);tri,bar=B.raster(U,F,T);yy,xx=np.nonzero(tri>=0);t=F[tri[yy,xx]];b=bar[yy,xx][...,None];p=(V[t]*b).sum(1);lo=V.min(0);H=np.ptp(V[:,1]);cx=(V[:,0].min()+V[:,0].max())/2;q=np.stack([(p[:,0]-cx)/H,(p[:,1]-lo[1])/H,(p[:,2]-np.median(V[:,2]))/H],1)
    L=cv2.cvtColor(im.astype(np.float32)/255,cv2.COLOR_BGR2LAB);k=np.zeros((T,T),np.float32);w=zone(q)&wrong(L[yy,xx]);k[yy[w],xx[w]]=1;k=cv2.GaussianBlur(cv2.dilate(cv2.morphologyEx(k,cv2.MORPH_OPEN,np.ones((2,2))),np.ones((5,5))),(0,0),1.)[...,None];z=np.zeros((T,T),np.float32);z[yy[zone(q)],xx[zone(q)]]=1;k*=cv2.dilate(z,np.ones((5,5)))[...,None];n=np.stack([L[...,0]*to[0]+to[3],np.full((T,T),to[1],np.float32),np.full((T,T),to[2],np.float32)],-1).astype(np.float32);o=cv2.cvtColor(L*(1-k)+n*k,cv2.COLOR_LAB2BGR);print('coloured',int(w.sum()),'texels');return np.clip(o*255+.5,0,255).astype(np.uint8)
def demonic_f():
    V,N,U,F,im=load('demonic_f');im=tint(V,N,U,F,im,lambda q:(q[:,1]>.12)&(q[:,1]<.60)&(np.abs(q[:,0])<.17),lambda L:(L[:,0]>30)&(np.hypot(L[:,1],L[:,2])<34)&(L[:,2]>1)&(L[:,1]>1),(.2,1.5,-2.,4.));save('demonic_f',V,N,U,F,im)
def old_m():
    V,N,U,F,im=load('old_m');im=tint(V,N,U,F,im,lambda q:(q[:,1]>.84)&(q[:,2]<-.035)&(np.abs(q[:,0])<.07),lambda L:(L[:,1]>4),(.55,.5,2.,38.));save('old_m',V,N,U,F,im)
def town_f():
    V,N,U,F,im=load('town_f');im=tint(V,N,U,F,im,lambda q:(q[:,1]>.17)&(q[:,1]<.55)&(np.abs(q[:,0])<np.where(q[:,1]<.40,.17,.115)),lambda L:(L[:,2]>12)&(L[:,1]<30)&(L[:,0]>25),(.35,38.,9.,4.));save('town_f',V,N,U,F,im)
def veiled():
    V,N,U,F,im=load('veiled');im=tint(V,N,U,F,im,lambda q:(q[:,1]>.79)&(q[:,1]<.96)&(np.abs(q[:,0])<.17),lambda L:(L[:,0]>36)|((L[:,2]>3.5)&(L[:,0]>8)),(.12,.5,.5,8.));save('veiled',V,N,U,F,im)
def lift(V,N,U,F,im,zone,r=.011,most=30):   # a shadow painted across bare skin is evened out; wrinkles finer than r stay
    T=len(im);tri,bar=B.raster(U,F,T);yy,xx=np.nonzero(tri>=0);t=F[tri[yy,xx]];b=bar[yy,xx][...,None];p=(V[t]*b).sum(1);lo=V.min(0);H=np.ptp(V[:,1]);cx=(V[:,0].min()+V[:,0].max())/2;q=np.stack([(p[:,0]-cx)/H,(p[:,1]-lo[1])/H,(p[:,2]-np.median(V[:,2]))/H],1)
    L=cv2.cvtColor(im.astype(np.float32)/255,cv2.COLOR_BGR2LAB);l=L[yy,xx];w=zone(q);k=w&(np.hypot(l[:,1],l[:,2])>12);d,j=cKDTree(q[k]).query(q[k],k=160,distance_upper_bound=r);ok=np.isfinite(d);j=np.where(ok,j,0);v=l[k];mu=(v[j]*ok[...,None]).sum(1)/ok.sum(1)[:,None];aim=np.percentile(mu,60,axis=0);y=q[k,1];edge=np.clip((y-y.min())/.012,0,1)[:,None];dl=(aim-mu)*[1,.8,.8];dl[:,0]=np.clip(dl[:,0],0,most);dl*=(dl[:,:1]>1.5);l[k]=v+dl*edge;L[yy,xx]=l
    o=np.clip(cv2.cvtColor(L,cv2.COLOR_LAB2BGR)*255+.5,0,255).astype(np.uint8);c=np.zeros((T,T),bool);c[yy,xx]=True;_,lb=cv2.distanceTransformWithLabels((~c).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL);lut=np.zeros(lb.max()+1,np.int64);lut[lb[c]]=np.nonzero(c.ravel())[0];print('evened out',int(k.sum()),'texels');return o.reshape(-1,3)[lut[lb]].reshape(T,T,3)
def nowhite(V,N,U,F,im,top=.5):   # bare background white below the belt: no trouser or boot of his is white
    return unstain(V,N,U,F,im,lambda q,n:q[:,1]<top,lambda L:(L[:,0]>62)&(np.hypot(L[:,1],L[:,2])<7))
def beast_master():
    V,N,U,F,im=load('beast_master');im=lift(V,N,U,F,im,lambda q:(q[:,1]>.932)&(np.abs(q[:,0])<.07));im=nowhite(V,N,U,F,im);save('beast_master',V,N,U,F,im)
def spot(V,N,U,F,im,at,rad,wrong,good,reach=.035):   # one stain, soft at its edge: takes the mean colour of the good skin round it. at: x to the figure's left, y up, z forward from the middle, in body heights
    T=len(im);tri,bar=B.raster(U,F,T);yy,xx=np.nonzero(tri>=0);t=F[tri[yy,xx]];b=bar[yy,xx][...,None];p=(V[t]*b).sum(1);lo,hi=V.min(0),V.max(0);H=hi[1]-lo[1];q=np.stack([(p[:,0]-(lo[0]+hi[0])/2)/H,(p[:,1]-lo[1])/H,(p[:,2]-(lo[2]+hi[2])/2)/H],1);L=cv2.cvtColor(im.astype(np.float32)/255,cv2.COLOR_BGR2LAB);l=L[yy,xx];d=np.linalg.norm((q-at)/rad,axis=1);w=(1-B.ss(.55,1.,d))*wrong(l);k=w>.01;g=(np.linalg.norm(q-at,axis=1)<reach)&good(l)&(w<.2);e,j=cKDTree(q[g]).query(q[k],k=90);c=1/(e+.004)**2;m=(l[g][j]*c[...,None]).sum(1)/c.sum(1)[:,None];l[k]=l[k]*(1-w[k,None])+m*w[k,None];L[yy,xx]=l;print('spot',int(k.sum()),'texels from',int(g.sum()))
    o=np.clip(cv2.cvtColor(L,cv2.COLOR_LAB2BGR)*255+.5,0,255).astype(np.uint8);c=np.zeros((T,T),bool);c[yy,xx]=True;_,lb=cv2.distanceTransformWithLabels((~c).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL);lut=np.zeros(lb.max()+1,np.int64);lut[lb[c]]=np.nonzero(c.ravel())[0];return o.reshape(-1,3)[lut[lb]].reshape(T,T,3)
def fangelder():
    V,N,U,F,im=load('fangelder');C=lambda l:np.hypot(l[:,1],l[:,2]);skin=lambda l:(C(l)>19)&(l[:,0]>47)
    im=spot(V,N,U,F,im,np.array([.030,.865,.034]),np.array([.013,.014,.013]),lambda l:np.maximum(1-B.ss(44,56,l[:,0]),1-B.ss(12,19,C(l))),skin)
    im=spot(V,N,U,F,im,np.array([.031,.846,.010]),np.array([.020,.022,.016]),lambda l:1-B.ss(15,23,C(l)),skin);save('fangelder',V,N,U,F,im)
if __name__=='__main__':
    for i in sys.argv[1:]: globals()[i]()
