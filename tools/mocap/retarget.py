import sys,json,os;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from bvh import *;from scipy.spatial.transform import Rotation as Ro,Slerp;from scipy.interpolate import CubicSpline;from scipy.ndimage import gaussian_filter1d
HERE=os.path.dirname(os.path.abspath(__file__))+'/';RJ=json.load(open(HERE+'rest.json'));FPS=60
REF=RJ['mc_fighter']['bones'];MS=RJ['mc_fighter']['motion_scale'];AN=RJ['anims']
MAIN=['Hips','Spine','Chest','UpperChest','Neck','Head']+[s+b for s in('Left','Right') for b in('Shoulder','UpperArm','LowerArm','Hand','UpperLeg','LowerLeg','Foot','Toes')]
FING=[b for b in REF if any(f in b for f in('Thumb','Index','Middle','Ring','Little'))]
GR={b:Ro.from_quat(REF[b]['q']) for b in REF};PR={b:np.array(REF[b]['p']) for b in REF};PAR={b:REF[b]['par'] for b in REF}
CMAP={'Hips':'Hips','Spine':'LowerBack','Chest':'Spine','UpperChest':'Spine1','Neck':'Neck','Head':'Head'}
AMAP={'Hips':'Hips','Spine':'ToSpine','Chest':'Spine','UpperChest':'Spine1','Neck':'Neck','Head':'Head'}
for s in('Left','Right'):
    for a,b in(('Shoulder','Shoulder'),('UpperArm','Arm'),('LowerArm','ForeArm'),('Hand','Hand'),('UpperLeg','UpLeg'),('LowerLeg','Leg'),('Foot','Foot'),('Toes','ToeBase')): CMAP[s+a]=AMAP[s+a]=s+b
CH={}
CAL_B=('LeftFoot','RightFoot','Hips','Spine','Chest','UpperChest','Neck','Head')
for s in('Left','Right'): CH.update({s+'UpperArm':s+'LowerArm',s+'LowerArm':s+'Hand',s+'UpperLeg':s+'LowerLeg',s+'LowerLeg':s+'Foot'})
def nz(v): return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
def mrot(a,b):
    a,b=nz(np.asarray(a,float)),nz(np.asarray(b,float));c=np.cross(a,b);s=np.linalg.norm(c);d=float(a@b)
    return Ro.identity() if s<1e-7 else Ro.from_rotvec(c/s*np.arctan2(s,d))
_c={}
def load(src):
    if src in _c: return _c[src]
    p=HERE+('cmu/'+src+'.bvh' if src[0].isdigit() else f'accad/{src.split("_")[0]}_bvh/{src}.bvh');v=Bvh(p);_c[src]=v;return v
CAL={'Male1':'Male1_A1_Stand','Male2':'Male2_A1_Stand','Female1':'Female1_A01_Stand','143':'143_32','135':'135_05','02':'02_01','35':'35_01','127':'127_04','128':'128_02','07':'07_01','08':'08_01','16':'16_31'}
_q={}
def flatfoot(src):
    """each performer's own 'foot flat on the floor' and 'standing upright', read from a standing or walking take"""
    k=src.split('_')[0]
    if k in _q: return _q[k]
    v=load(CAL[k]);mp=CMAP if src[0].isdigit() else AMAP;o={};st=0 if not src[0].isdigit() else 2
    for s in('Left','Right'):
        i=v.i(mp[s+'Foot']);p=v.P[st:,i];sp=np.linalg.norm(np.gradient(p,axis=0),axis=1);m=(sp<=np.percentile(sp,30))&(p[:,1]<=np.percentile(p[:,1],50));D=Ro.from_matrix(v.R[st:,i][m]);u=nz(D.inv().apply([0,1.,0]).mean(0));o[s+'Foot']=mrot([0,1,0],u)
    for b in('Hips','Spine','Chest','UpperChest','Neck','Head'):
        D=Ro.from_matrix(v.R[st:,v.i(mp[b])]);u=nz(D.inv().apply([0,1.,0]).mean(0));o[b]=mrot([0,1,0],u)
    print('calib',k,{b:round(float(np.degrees(q.magnitude())),1) for b,q in o.items()});_q[k]=o;return o
_s={}
def standcal(src):
    """ACCAD files name their own axes per joint: read every joint's meaning from the performer simply standing"""
    k=src.split('_')[0]
    if k in _s: return _s[k]
    v=load(CAL[k]);f=v.n//2;p=v.P[f];mp=AMAP;x=p[v.i('LeftUpLeg')]-p[v.i('RightUpLeg')];sh=p[v.i('LeftArm')]-p[v.i('RightArm')]
    yw=lambda q:np.arctan2(-q[2],q[0]);Y=Ro.from_rotvec([0,(yw(x)+yw(sh))/2,0]);o={}
    for bn in MAIN:
        i=v.i(mp[bn]);R0=Ro.from_matrix(v.R[f,i])
        if bn in CH: d=Y.inv().apply(nz(p[v.i(mp[CH[bn]])]-p[i]));T=Y*mrot(GR[bn].apply([0,1,0]),d)*GR[bn]
        elif bn.endswith('Foot'): d=p[v.i(mp[bn[:-4]+'Toes'])]-p[i];T=Ro.from_rotvec([0,np.arctan2(d[0],d[2]),0])*GR[bn]
        elif bn.endswith('Hand'): L=bn[:-4]+'LowerArm';d=Y.inv().apply(nz(p[i]-p[v.i(mp[L])]));T=Y*mrot(GR[L].apply([0,1,0]),d)*GR[bn]
        else: T=Y*GR[bn]
        o[bn]=R0.inv()*T
    _s[k]=o;return o
class Clip:
    """bone world rotations (scipy Rotation, F frames at 60 Hz) + hip path in metres of the reference body"""
    def __init__(c,src,a,b,mirror=False):
        v=load(src);acc=not src[0].isdigit();mp=AMAP if acc else CMAP
        leg=np.linalg.norm(v.off[[v.i('LeftLeg'),v.i('LeftFoot')]],axis=1).sum();tl=np.linalg.norm(PR['LeftUpperLeg']-PR['LeftLowerLeg'])+np.linalg.norm(PR['LeftLowerLeg']-PR['LeftFoot']);k=tl/leg
        a=max(a,1 if not acc else 0);b=min(b,v.n-1);t0=np.arange(v.n)/v.fps;n=int(round((b-a)/v.fps*FPS))+1;t=np.clip(a/v.fps+np.arange(n)/FPS,0,t0[-1]);c.n=n
        lo,hi=max(0,a-3),min(v.n,b+4);tt=t0[lo:hi];sm=1.0 if acc else .8
        P=gaussian_filter1d(v.P[lo:hi,0],sm*.6,axis=0);c.hip=CubicSpline(tt,P)(t)*k
        zero=v.off;zc={i:[j for j,p in enumerate(v.par) if p==i] for i in range(len(v.names))}
        def zdir(i,j): return v.off[j]
        c.R={}
        for bn in MAIN:
            i=v.i(mp[bn]);R=Ro.from_matrix(v.R[lo:hi,i]);R=Slerp(tt,R)(t)
            al=Ro.identity()
            if bn in CH: al=mrot(GR[bn].apply([0,1,0]),zdir(i,v.i(mp[CH[bn]])))
            if bn in CAL_B and not acc: al=flatfoot(src)[bn]
            c.R[bn]=R*standcal(src)[bn] if acc else R*al*GR[bn]
        for s in('Left','Right'):       # toes: only their bend against the foot
            d=(c.R[s+'Foot'].inv()*c.R[s+'Toes']);rest=GR[s+'Foot'].inv()*GR[s+'Toes'];e=(rest.inv()*d).as_rotvec();e=e-np.median(e,0)*0;ang=np.clip(e[:,0],-.7,.7) if acc else np.zeros(n);c.R[s+'Toes']=c.R[s+'Foot']*rest*Ro.from_rotvec(np.outer(ang,[1,0,0])*0)
        c.floor(v,k,mp)
        if mirror: c.mirror()
    def floor(c,v,k,mp):
        c.hip[:,1]-=np.percentile(c.sole(),6)
    def sole(c,P=None,each=False):
        P=P or c.fk();o={}
        for s in('Left','Right'):
            D=c.R[s+'Foot']*GR[s+'Foot'].inv();h=PR[s+'Foot'][1];o[s]=P[s+'Foot'][:,1]+np.minimum(D.apply([0,-h,.17])[:,1],D.apply([0,-h,-.05])[:,1])
        return o if each else np.minimum(o['Left'],o['Right'])
    def fk(c):
        P={'Hips':c.hip.copy()}
        for bn in MAIN[1:]:
            p=PAR[bn];o=GR[p].inv().apply(PR[bn]-PR[p]);P[bn]=P[p]+c.R[p].apply(o)
        return P
    def mirror(c):
        M=np.diag([-1.,1,1]);sw=lambda b:b.replace('Left','#').replace('Right','Left').replace('#','Right');N={}
        for bn in MAIN:
            D=(c.R[bn]*GR[bn].inv()).as_matrix();N[sw(bn)]=Ro.from_matrix(M@D@M)*GR[sw(bn)]
        c.R=N;c.hip=c.hip*[-1,1,1]
    def yaw(c,ang,about=None):
        q=Ro.from_rotvec([0,ang,0]);o=c.hip[0]*[1,0,1] if about is None else about;c.hip=q.apply(c.hip-o)
        for b in c.R: c.R[b]=q*c.R[b]
    def facing(c,i,bone='Hips'): f=(c.R[bone]*GR[bone].inv())[i].apply([0,0,1]);return np.arctan2(f[0],f[2])
    def time(c,src_t,dst_t,n=None):
        """retime: key times (s) in this clip -> times in the result, monotone smooth"""
        from scipy.interpolate import PchipInterpolator
        n=n or int(round(dst_t[-1]*FPS))+1;t=PchipInterpolator(dst_t,src_t)(np.minimum(np.arange(n)/FPS,dst_t[-1]));T=np.arange(c.n)/FPS;t=np.clip(t,0,T[-1])
        c.R={b:Slerp(T,r)(t) for b,r in c.R.items()};c.hip=CubicSpline(T,c.hip)(t);c.n=n
    def ik(c,tgt,side,P=None):
        """move a foot to world target, knee keeps its plane"""
        P=P or c.fk();U,L,F=side+'UpperLeg',side+'LowerLeg',side+'Foot';h,k,f=P[U],P[L],P[F];a=np.linalg.norm(PR[U]-PR[L]);b=np.linalg.norm(PR[L]-PR[F])
        d=tgt-h;D=np.linalg.norm(d,axis=1);mx=(a+b)*.998;lim=np.where(D>mx*.97,mx*(1-.03*np.exp(-(D/mx-.97)/.03)),D);d=nz(d)*lim[:,None];D=lim
        pole=k-h;ax=nz(d);pole=pole-ax*(pole*ax).sum(1)[:,None];wk=np.linalg.norm(pole,axis=1)
        fw=(c.R[U]*GR[U].inv()).apply([0,0,1]);fw=fw-ax*(fw*ax).sum(1)[:,None];pole=nz(pole+fw*.04)
        ca=np.clip((a*a+D*D-b*b)/(2*a*D),-1,1);nk=h+ax*(a*ca)[:,None]+pole*(a*np.sqrt(1-ca**2))[:,None];nf=h+d
        for bn,o0,o1,n0,n1 in((U,h,k,h,nk),(L,k,f,nk,nf)):
            u=nz(o1-o0);w=nz(n1-n0);x=np.cross(u,w);s=np.linalg.norm(x,axis=1);g=np.arctan2(s,(u*w).sum(1));c.R[bn]=Ro.from_rotvec(x/np.maximum(s,1e-9)[:,None]*g[:,None])*c.R[bn]
    def local(c):
        L={}
        for bn in MAIN: p=PAR[bn];L[bn]=c.R[bn] if p in('','Root') else c.R[p].inv()*c.R[bn]
        return L
def loop(c,pmin,pmax,start=None):
    """cut one clean cycle: best start/length, then spread the leftover difference over the cycle"""
    P=c.fk();B=[b for b in MAIN if b!='Hips'];X=np.concatenate([P[b]-P['Hips'] for b in B],1);Vv=np.gradient(X,axis=0)*6;F=np.concatenate([X,Vv],1);best=(1e9,0,0)
    for p in range(int(pmin*FPS),min(int(pmax*FPS),c.n-2)+1):
        for s in range(0,c.n-p-1) if start is None else [start]:
            e=np.linalg.norm(F[s]-F[s+p])
            if e<best[0]: best=(e,s,p)
    e,s,p=best;w=np.arange(p+1)/p
    v=(c.hip[s+p]-c.hip[s]);R={}
    for b in MAIN:
        r=c.R[b][s:s+p+1];d=(r[0]*r[-1].inv()).as_rotvec();R[b]=Ro.from_rotvec(np.outer(w-.5,d))*r
    H=c.hip[s:s+p+1].copy();H[:,1]-=(w-.5)*(H[-1,1]-H[0,1]);c.R=R;c.hip=H;c.n=p+1;c.err=e;c.per=p/FPS;c.vel=np.linalg.norm(v[[0,2]])/c.per;return c
def smooth(c,b,s):
    q=c.R[b].as_quat()
    for i in range(1,len(q)):
        if q[i]@q[i-1]<0: q[i]*=-1
    c.R[b]=Ro.from_quat(gaussian_filter1d(q,s,axis=0,mode='nearest'))
