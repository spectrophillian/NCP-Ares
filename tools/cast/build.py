# build.py [faces=12000] [tex=1024] ids ... : dense model + drawing -> m4/<id>.glb, the size the game wants, painted like the drawing
import sys,json,time,struct,io;sys.path.insert(0,'scripts')
from geo import *
import cv2,warp,xatlas,fast_simplification as fs;cv2.setNumThreads(3)
from scipy.spatial import cKDTree
fox=False;o=dict(faces='12000',tex='1024',debug='');ids=[]
for a in sys.argv[1:]:
    if '=' in a: k,v=a.split('=');o[k]=v
    else: ids.append(a)
pick=json.load(open('pick.json'));os.makedirs('m4',exist_ok=True)
ss=lambda a,b,t:(lambda q:q*q*(3-2*q))(np.clip((t-a)/(b-a),0,1))
srgb=lambda c:np.where(c<=.0031308,c*12.92,1.055*np.maximum(c,1e-6)**(1/2.4)-.055)
def lab(a): return cv2.cvtColor(np.clip(a,0,1).astype(np.float32).reshape(-1,1,3),cv2.COLOR_RGB2LAB).reshape(-1,3)
def unlab(a): return cv2.cvtColor(a.astype(np.float32).reshape(-1,1,3),cv2.COLOR_LAB2RGB).reshape(-1,3)
def swell(v,head,hand):   # parts that deserve more triangles and more paint are blown up while those are handed out
    if fox:
        e=np.ptp(v[:,0]);x0=v[:,0].min();k=1-ss(.17,.25,(v[:,0]-x0)/e);c=v[np.abs(v[:,0]-x0-.21*e)<.02*e].mean(0);return v+(v-c)*(k*(head-1))[:,None]
    h=v[:,1].max()-v[:,1].min();y=(v[:,1]-v[:,1].min())/h;r=v.copy();k=ss(.835,.875,y)*(np.abs(v[:,0]-np.median(v[y>.88,0]))<.16*h);c=np.array([np.median(v[y>.88,0]),v[:,1].min()+.84*h,np.median(v[y>.88,2])])
    r+=(v-c)*(k*(head-1))[:,None]
    for s in(-1,1):
        q=s*(v[:,0]-np.median(v[:,0]));e=q.max();w=e-.105*h;k=ss(w-.02*h,w+.015*h,q);c=v[np.abs(q-w)<.01*h].mean(0) if (np.abs(q-w)<.01*h).any() else v[np.argmax(q)];r+=(v-c)*(k*(hand-1))[:,None]
    return r
def adjacency(f,n):
    from scipy.sparse import coo_matrix
    e=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]);e=np.concatenate([e,e[:,::-1]]);A=coo_matrix((np.ones(len(e),np.float32),(e[:,0],e[:,1])),(n,n)).tocsr();A.data[:]=1;d=np.asarray(A.sum(1)).ravel();from scipy.sparse import diags;return diags(1/np.maximum(d,1))@A
def write_glb(p,v,n,uv,f,png):
    B=b'';V=[];A=[]
    def add(a,t,comp,tg=None,mm=False):
        nonlocal B
        B+=b'\0'*(-len(B)%4);V.append(dict(buffer=0,byteOffset=len(B),byteLength=a.nbytes,**({'target':tg} if tg else {})));B+=a.tobytes();A.append(dict(bufferView=len(V)-1,componentType=comp,count=len(a.reshape(-1)) if t=='SCALAR' else len(a),type=t,**({'min':a.min(0).tolist(),'max':a.max(0).tolist()} if mm else {})));return len(A)-1
    at=dict(POSITION=add(v.astype(np.float32),'VEC3',5126,34962,True),NORMAL=add(n.astype(np.float32),'VEC3',5126,34962),TEXCOORD_0=add(uv.astype(np.float32),'VEC2',5126,34962));ix=add(f.astype(np.uint32).reshape(-1),'SCALAR',5125,34963)
    B+=b'\0'*(-len(B)%4);V.append(dict(buffer=0,byteOffset=len(B),byteLength=len(png)));B+=png;B+=b'\0'*(-len(B)%4)
    j=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name='body')],meshes=[dict(primitives=[dict(attributes=at,indices=ix,material=0)])],materials=[dict(name='body',doubleSided=True,pbrMetallicRoughness=dict(baseColorTexture=dict(index=0),metallicFactor=0,roughnessFactor=.85))],textures=[dict(source=0,sampler=0)],samplers=[dict(magFilter=9729,minFilter=9987)],images=[dict(mimeType='image/png' if png[:4]==b'\x89PNG' else 'image/jpeg',bufferView=len(V)-1)],bufferViews=V,accessors=A,buffers=[dict(byteLength=len(B))])
    J=json.dumps(j).encode();J+=b' '*(-len(J)%4);open(p,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(J)+len(B))+struct.pack('<I4s',len(J),b'JSON')+J+struct.pack('<I4s',len(B),b'BIN\0')+B)
def tint(vox,dr,wd,p,fe,v,k=72):
    """the model's own colours are washed out. Sort what the drawing shows into patches of like colour and height, see how the drawing paints each, and paint the rest that way"""
    from scipy.cluster.vq import kmeans2
    h=np.ptp(v[:,1]);ft=lambda a,q:np.concatenate([a*[.7,1,1]/7.,q[:,1:2]/h*7],1);sel=np.nonzero(wd>.8)[0];sel=sel[np.random.default_rng(0).permutation(len(sel))[:30000]];X=ft(vox[sel],p[sel]);dl=dr[sel]-vox[sel]
    co=np.linalg.lstsq(np.concatenate([fe[sel],np.ones((len(sel),1))],1),dl[:,0]-dl[:,0].mean(),rcond=None)[0][:fe.shape[1]];dl[:,0]-=fe[sel]@co;cen,lb=kmeans2(X,k,minit='++',seed=1,iter=12);dm=np.array([np.median(dl[lb==i],0) if (lb==i).sum()>12 else [np.nan]*3 for i in range(k)]);cen,dm=cen[~np.isnan(dm[:,0])],dm[~np.isnan(dm[:,0])]
    out=np.empty_like(vox)
    for e in range(0,len(vox),60000):
        q=ft(vox[e:e+60000],p[e:e+60000]);d=((q[:,None]-cen[None])**2).sum(2);w=np.exp(-(d-d.min(1)[:,None])/.35);w/=w.sum(1)[:,None];out[e:e+60000]=vox[e:e+60000]+w@dm
    out[:,0]=np.clip(out[:,0]+np.clip(fe@co,-20,10),1,99);return out,co
def raster(uv,f,T):   # which triangle covers each texel, and where in it
    tri=np.full((T,T),-1,np.int32);bar=np.zeros((T,T,3),np.float32);p=uv*T-.5
    for i,t in enumerate(f):
        a,b,c=p[t];x0,y0=np.floor(np.minimum(np.minimum(a,b),c)-.7).astype(int);x1,y1=np.ceil(np.maximum(np.maximum(a,b),c)+.7).astype(int);x0,y0,x1,y1=max(x0,0),max(y0,0),min(x1,T-1),min(y1,T-1)
        d=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
        if abs(d)<1e-9 or x1<x0 or y1<y0: continue
        X,Y=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1));w0=((b[1]-c[1])*(X-c[0])+(c[0]-b[0])*(Y-c[1]))/d;w1=((c[1]-a[1])*(X-c[0])+(a[0]-c[0])*(Y-c[1]))/d;w2=1-w0-w1;e=.75/np.sqrt(abs(d));m=(w0>-e)&(w1>-e)&(w2>-e)
        inside=(w0>=0)&(w1>=0)&(w2>=0);old=tri[y0:y1+1,x0:x1+1];m&=inside|(old<0);old[m]=i;bar[y0:y1+1,x0:x1+1][m]=np.stack([w0,w1,w2],-1)[m]
    return tri,bar
def holes(i,A,m):   # white ground that shows between strands of hair is not part of the figure
    y=(json.load(open('heads.json')) if os.path.exists('heads.json') else {}).get(i,{}).get('holes')
    if not y: return m
    w=(A.min(2)>=.92)&m;w[y:]=False;w=cv2.dilate(cv2.morphologyEx(w.astype(np.uint8),cv2.MORPH_OPEN,np.ones((2,2))),np.ones((5,5)))>0;return m&~w
def fits(i,vx,c,p):   # 0 where the paint shows skin on hair, or something dark on the skin of the neck: the model's own colours say what is what
    import facefix as FF;F=FF.load(i);o=(json.load(open('heads.json')) if os.path.exists('heads.json') else {}).get(i,{})
    if F is None or not o.get('hair'): return np.ones(len(p))
    C=lambda q:np.hypot(q[:,1],q[:,2]);H=F['H'];top=(p[:,1]>F['low']-.10*H).astype(float);u,_=project(p,np.array(F['cam']));e=np.array(F['d'][:2]);E=abs(e[1,0]-e[0,0]);c0=e.mean(0);z=(p[:,2]>np.array(F['pts'])[:2,2].mean()-.045*H)
    oval=lambda dy,rx,ry:(1-ss(.9,1.08,np.hypot((u[:,0]-c0[0])/(rx*E),(u[:,1]-c0[1]-dy*E)/(ry*E))))*z      # the front of the face knows best itself: eyes, brows, brow line
    hair=np.maximum(1-ss(8,13,C(vx)),1-ss(20,29,vx[:,0]));dark=1-ss(20,29,vx[:,0]);skin=ss(13,18,C(vx))*ss(30,36,vx[:,0]);eye=np.array(F['pts'])[:2,1].mean();under=(p[:,1]<eye-.034*H)&(p[:,1]>F['low']-.05*H)
    a=np.maximum(hair*ss(13,19,C(c))*ss(33,43,c[:,0]),dark*ss(46,58,c[:,0]))*top*(1-oval(-.3,o.get('oval',1.),1.05));b=skin*(1-ss(16,25,c[:,0]))*under*(1-oval(.45,.72,1.25));return 1-np.maximum(a,b)
def facing(i,full,A,m,s,dn,wd,dr,mp,shape):   # the head is looked up through its own eye (facefix.py); near the collar the two readings run into one another
    import facefix as FF;F=FF.load(i)
    if F is None: return wd,dr
    hc=np.array(F['cam']);_,Dh,*_=splat(*full,hc,shape);qh,z,u=FF.where(F,s);k=FF.zone(F,s);cp,sp,cy,sy=np.cos(hc[4]),np.sin(hc[4]),np.cos(hc[5]),np.sin(hc[5]);face=dn[:,1]*sp+(-dn[:,0]*sy+dn[:,2]*cy)*cp
    vis=1-ss(.008,.018,mp(cv2.dilate(np.where(Dh>-5,Dh,-9),np.ones((3,3))),u)[:,0]-z);me=cv2.GaussianBlur(cv2.erode(m.astype(np.uint8),np.ones((3,3))).astype(np.float32),(0,0),1.);wh=vis*ss(.28,.6,face)*mp(me,qh)[:,0];dh=lab(mp(A,qh,cv2.INTER_CUBIC));k=k[:,None];return wd*(1-k[:,0])+wh*k[:,0],dr*(1-k)+dh*k
def make(i):
    global fox;fox='fox' in i
    t0=time.time();im=Image.open(f'draw/{i}_{pick.get(i,1)}.png').convert('RGB');m=mask_of(im);A=np.asarray(im).astype(np.float32)/255;g=dense(i);v,f=g['v'],g['f'];n=normals(v,f);c=srgb(g['c']).astype(np.float32);M=adjacency(f,len(v));c=M@(M@c);ns=n
    for _ in range(12): ns=M@ns
    ns/=np.maximum(np.linalg.norm(ns,axis=1),1e-9)[:,None]
    x,iou,_=fit_camera(v,m);full=filled(v,ns,c,f,x[0]);C,D,*_=splat(*full,x,m.shape);R=cv2.morphologyEx((D>-5).astype(np.uint8),cv2.MORPH_CLOSE,np.ones((5,5)))>0;C=np.where((D>-5)[...,None],C,cv2.medianBlur(C,5));FL=warp.fit(A,m,C,R).astype(np.float32);h,w=m.shape
    # ---- reduce, with head and hands blown up; every kept corner then goes back to its own place on the dense surface
    hd=json.load(open('heads.json')).get(i,{}) if os.path.exists('heads.json') else {};big=swell(v,hd.get('tris',1.75),1.45);lv,lf=fs.simplify(big.astype(np.float32),f.astype(np.int32),target_count=int(o['faces']),agg=3)
    for ag in(4,5,6,7,8):      # fur in loose tufts resists: press on
        if len(lf)>1.02*int(o['faces']): lv,lf=fs.simplify(lv.astype(np.float32),lf.astype(np.int32),target_count=int(o['faces']),agg=ag)
    lf=lf.astype(np.int64);d,j=cKDTree(big).query(lv,k=12,workers=2)
    fn=np.cross(lv[lf[:,1]]-lv[lf[:,0]],lv[lf[:,2]]-lv[lf[:,0]]);gn=np.zeros_like(lv,dtype=np.float64);[np.add.at(gn,lf[:,q],fn) for q in range(3)];gn/=np.maximum(np.linalg.norm(gn,axis=1),1e-12)[:,None]      # cloth has an outside and a lining a hair apart: take only points of the side this corner is on
    same=(ns[j]*gn[:,None]).sum(2)>.15;d=np.where(same|~same.any(1)[:,None],d,9.);wt=1/(d+1e-5)**2;wt*=np.arange(12)<np.maximum(3,(~same).argmin(1)+3)[:,None];wt/=wt.sum(1)[:,None];P=(v[j]*wt[...,None]).sum(1);a=P[lf];ok=np.linalg.norm(np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]),axis=1)>1e-9;lf=lf[ok]
    LN=(ns[j]*wt[...,None]).sum(1);LN/=np.maximum(np.linalg.norm(LN,axis=1),1e-9)[:,None]
    # ---- unwrap; the face gets more paint than a trouser leg
    at=xatlas.Atlas();at.add_mesh(swell(P,hd.get('paint',1.6),1.15).astype(np.float32),lf.astype(np.uint32),LN.astype(np.float32));co=xatlas.ChartOptions();co.max_cost=9.;co.normal_deviation_weight=.9;co.roundness_weight=.02;co.straightness_weight=3.;co.max_iterations=4;T=int(o['tex']);po=xatlas.PackOptions();po.resolution=T;po.padding=2;po.bilinear=True;po.create_image=False;at.generate(co,po);vm,tf,uv=at[0];uv=uv.astype(np.float64)
    if at.atlas_count>1: raise SystemExit(f'{i}: the paint does not fit on one sheet')
    V,N,Fc=P[vm],LN[vm],tf.astype(np.int64)
    # ---- paint
    tri,bar=raster(uv,Fc,T);yy,xx=np.nonzero(tri>=0);tr=Fc[tri[yy,xx]];b=bar[yy,xx].astype(np.float64);p=(V[tr]*b[...,None]).sum(1);pn=(N[tr]*b[...,None]).sum(1);pn/=np.maximum(np.linalg.norm(pn,axis=1),1e-9)[:,None]
    d,j=cKDTree(v).query(p,k=6,workers=3);al=(n[j]*pn[:,None]).sum(2);k=np.argmin(d+(al<.2)*.02,1);r=np.arange(len(p));q=j[r,k];dn=ns[q]*.5+pn*.5;dn/=np.maximum(np.linalg.norm(dn,axis=1),1e-9)[:,None];s=p-((p-v[q])*dn).sum(1)[:,None]*dn
    wt=np.exp(-(d/.0022)**2)*(al>.2)+1e-9;wt/=wt.sum(1)[:,None];vox=lab((c[j]*wt[...,None]).sum(1))
    mp=lambda a,q,it=cv2.INTER_LINEAR:np.concatenate([cv2.remap(a.astype(np.float32),q[e:e+30000,0].astype(np.float32).reshape(-1,1),q[e:e+30000,1].astype(np.float32).reshape(-1,1),it,borderMode=cv2.BORDER_REPLICATE).reshape(len(q[e:e+30000]),-1) for e in range(0,len(q),30000)])
    def see(x,D,FL,A,m,lo=.18,hi=.5):   # what one picture shows of each texel, and how far to trust it
        pu,pz=project(s,x);cp,sp,cy,sy=np.cos(x[4]),np.sin(x[4]),np.cos(x[5]),np.sin(x[5]);face=dn[:,1]*sp+(-dn[:,0]*sy+dn[:,2]*cy)*cp;far=np.where(D>-5,D,-9)
        vis=1-ss(.012,.026,mp(cv2.dilate(far,np.ones((3,3))),pu)[:,0]-pz);ju=(cv2.dilate(far,np.ones((5,5)))-cv2.erode(np.where(D>-5,D,9),np.ones((5,5))))>.05;inner=mp(1-cv2.GaussianBlur(ju.astype(np.float32),(0,0),1.),pu)[:,0]
        qu=pu+mp(FL,pu);me=cv2.GaussianBlur(cv2.erode(m.astype(np.uint8),np.ones((5,5))).astype(np.float32),(0,0),1.2);return vis*ss(lo,hi,face)*mp(me,qu)[:,0]*np.clip(inner,0,1),lab(mp(A,qu,cv2.INTER_CUBIC))
    m=holes(i,A,m);wd,dr=see(x,D,FL,A,m);wd,dr=facing(i,full,A,m,s,dn,wd,dr,mp,m.shape);wd=wd*fits(i,vox,dr,p)
    # ---- what the drawing cannot see: the model's own colour, moved the way the drawing moves the same colour nearby, and shaded by its folds
    cav=[];q_=v.copy();done=0
    for it in(6,40):
        for _ in range(it-done): q_=M@q_
        done=it;cav.append(((q_-v)*n).sum(1))
    cav=np.stack(cav,1);cs=cav.std(0)+1e-9;cav=np.clip(cav/cs,-3,3);fe=np.concatenate([cav[q],dn[:,1:2]],1)
    side,co_=tint(vox,dr,wd,p,fe,v)
    out=side;W=[];dbg=np.ones((len(p),3),np.float32)*.9
    for k in('left','right','back'):      # the painted views, the least trusted first
        if not os.path.exists(f'views/{i}_{k}.png'): continue
        import views;xk=views.camera(x,v,k,m.shape);Ck,Dk,Rk=views.render(*full,xk,m.shape);Ik=Image.open(f'views/{i}_{k}.png').convert('RGB');Ak=np.asarray(Ik).astype(np.float32)/255;mk=mask_of(Ik);wk,dk=see(xk,Dk,warp.fit(Ak,mk,Ck,Rk,near=24,most=0 if fox else 10).astype(np.float32),Ak,mk);wk=wk*fits(i,vox,dk,p);W.append(wk);dbg=dbg*(1-wk[:,None])+np.array(dict(left=[.1,.1,1],right=[.1,.8,1],back=[.1,.8,.1])[k])*wk[:,None];out=dk*wk[:,None]+out*(1-wk[:,None])
    out=dr*wd[:,None]+out*(1-wd[:,None]);dbg=dbg*(1-wd[:,None])+np.array([.9,.1,.1])*wd[:,None]
    # pits, folds and edges no picture looks into take the paint around them
    tot=1-(1-wd)
    for wk in W: tot=1-(1-tot)*(1-wk)
    kind=(np.hypot(vox[:,1],vox[:,2])<10.5)|(vox[:,0]<25);mixed=json.load(open('heads.json')).get(i,{}).get('hair') if os.path.exists('heads.json') else None;good=np.nonzero(tot>.75)[0];poor=np.nonzero(tot<.75)[0]
    if len(poor) and len(good)>50:
        kk=(lambda q:np.concatenate([p[q],pn[q]*.006]+([kind[q][:,None]*.05] if mixed else []),1));t_=cKDTree(kk(good));dd,jj=t_.query(kk(poor),k=10,workers=3);ww=np.exp(-(dd/(dd[:,:1]+.0015))**2);ww/=ww.sum(1)[:,None];near=(out[good][jj]*ww[...,None]).sum(1);a_=((1-ss(.012,.03,dd[:,0]))*(1-ss(.35,.75,tot[poor])))[:,None];out[poor]=near*a_+out[poor]*(1-a_)
    if o['debug']: out=lab(dbg.astype(np.float32));i=i+'_dbg'
    pass;X=np.zeros((T,T,3),np.float32);X[yy,xx]=unlab(out);cov=tri>=0
    _,l=cv2.distanceTransformWithLabels((~cov).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL);lut=np.zeros(l.max()+1,np.int64);lut[l[cov]]=np.nonzero(cov.ravel())[0];X=X.reshape(-1,3)[lut[l]].reshape(T,T,3)
    png=cv2.imencode('.png',(np.clip(X,0,1)[...,::-1]*255+.5).astype(np.uint8))[1].tobytes();write_glb(f'm4/{i}.glb',V,N,uv,Fc,png);np.savez_compressed(f'm4/{i}.npz',cam=x,verts=P,faces=lf)
    print(i,f'overlap {iou:.3f}',len(Fc),'triangles',len(V),'corners',at.chart_count,'patches',f'sheet {cov.mean():.2f} full, drawing on {(wd>.5).mean():.2f},',round(time.time()-t0,1),'s',flush=True)
if __name__=='__main__':
    for i in ids: make(i)
