from retarget import *
OUT={};GAITS={}
def curl(k,thumb=None):
    """finger poses between straight (0) and the game's fist (1)"""
    L={}
    for b in FING:
        r0=GR[PAR[b]].inv()*GR[b] if PAR[b] in GR else GR[b];q=AN['Idle'].get('%GeneralSkeleton:'+b+'|2')
        if q is None:
            q=AN['Idle'].get('%GeneralSkeleton:'+b.replace('Little','Ring')+'|2')
        r1=Ro.from_quat(q);kk=k*(1+{'Index':-.12,'Middle':0,'Ring':.08,'Little':.15}.get(b[4 if b.startswith('Left') else 5:].replace('Proximal','').replace('Intermediate','').replace('Distal',''),0)) if 'Thumb' not in b else (thumb if thumb is not None else k)
        L[b]=r0*Ro.from_rotvec((r0.inv()*r1).as_rotvec()*min(kk,1))
    return L
def hands(c,k=.75):
    """captured wrists are noisy: ease them toward the forearm line"""
    for s in('Left','Right'):
        F,H=s+'LowerArm',s+'Hand';rest=GR[F].inv()*GR[H];d=(c.R[F].inv()*c.R[H]);dv=(rest.inv()*d).as_rotvec();a=np.linalg.norm(dv,axis=1,keepdims=True);dv=dv*np.minimum(1,.6/np.maximum(a,1e-6))*k;c.R[H]=c.R[F]*rest*Ro.from_rotvec(dv);smooth(c,H,1.5)
GUARD=(-.08,.62,.78)
def blade(c,keys,body=False,roll=.65):
    """right hand from the sword's point of view. keys: (time, blade direction: x = the fighter's left, y up, z ahead);
    body=True measures them from the chest (spins). The wrist keeps to what a wrist can do and the forearm rolls with it."""
    P=c.fk();fa=nz(P['RightHand']-P['RightLowerArm']);t=np.arange(c.n)/FPS;T=np.array([k[0] for k in keys],float);D=nz(np.array([k[1] for k in keys],float))
    if len(T)==1: d=np.repeat(D,c.n,0)
    else:
        from scipy.interpolate import PchipInterpolator
        d=[D[0]]
        for a,b in zip(D,D[1:]): d.append(b)
        # great-circle interpolation with eased timing
        d=np.zeros((c.n,3))
        for q in range(c.n):
            i=int(np.clip(np.searchsorted(T,t[q],'right')-1,0,len(T)-2));u=np.clip((t[q]-T[i])/(T[i+1]-T[i]),0,1);r=mrot(D[i],D[i+1]).as_rotvec();d[q]=Ro.from_rotvec(r*u).apply(D[i])
        d=nz(gaussian_filter1d(d,1.6,axis=0,mode='nearest'))
    if body:
        f=(c.R['UpperChest']*GR['UpperChest'].inv()).apply([0,0,1]);y=np.unwrap(np.arctan2(f[:,0],f[:,2]));d=Ro.from_rotvec(np.outer(gaussian_filter1d(y,2,mode='nearest'),[0,1,0])).apply(d)
    co=(d*fa).sum(1);o=d-fa*co[:,None];o=nz(o+1e-4*np.array([0,1,0]));an=np.clip(np.arccos(np.clip(co,-1,1)),np.radians(28),np.radians(112));bl=fa*np.cos(an)[:,None]+o*np.sin(an)[:,None];bl=nz(gaussian_filter1d(bl,1.2,axis=0,mode='nearest'))
    grip(c,bl,fa,roll)
def grip(c,bl,fa,roll):
    hy=nz(fa-bl*(fa*bl).sum(1)[:,None]);c.R['RightHand']=Ro.from_matrix(np.stack([bl,hy,np.cross(bl,hy)],2))
    x=nz(bl-fa*(bl*fa).sum(1)[:,None]);N=Ro.from_matrix(np.stack([x,fa,np.cross(x,fa)],2));rest=GR['RightLowerArm'].inv()*GR['RightHand'];want=N*rest.inv();L=c.R['RightLowerArm']
    tw=(want*L.inv()).as_rotvec();a=(tw*fa).sum(1);a=(a+np.pi)%(2*np.pi)-np.pi;a=gaussian_filter1d(np.unwrap(a),2,mode='nearest');c.R['RightLowerArm']=Ro.from_rotvec(fa*(a*roll)[:,None])*L
def lockfeet(c,spd=.55,lift=.045):
    """pin planted feet so they neither slide nor sink"""
    P=c.fk()
    T={}
    for s in('Left','Right'):
        f=P[s+'Foot'];sp=np.linalg.norm(np.gradient(gaussian_filter1d(f,1.5,axis=0),axis=0),axis=1)*FPS;pl=(sp<spd)&(f[:,1]<PR[s+'Foot'][1]+lift+.03);t=f.copy();w=np.zeros(c.n);i=0
        while i<c.n:
            if pl[i]:
                j=i
                while j<c.n and pl[j]: j+=1
                if j-i>=4: m=np.median(f[i:j],0);m[1]=max(PR[s+'Foot'][1],min(m[1],PR[s+'Foot'][1]+lift));t[i:j]=m;w[i:j]=1
                i=j
            else: i+=1
        # blend out of the pin over 5 frames
        idx=np.arange(c.n);d=np.abs(idx[:,None]-idx[w>0][None]).min(1) if (w>0).any() else np.full(c.n,99);off=np.zeros_like(f)
        if (w>0).any(): near=idx[w>0][np.abs(idx[:,None]-idx[w>0][None]).argmin(1)];off=(t-f)[near]*np.clip(1-d/6,0,1)[:,None]**1.5
        T[s]=f+off;T[s][:,1]=np.maximum(T[s][:,1],PR[s+'Foot'][1]-.005)
    for s in T: c.ik(T[s],s)
def put(name,c,fing,loopit=False,extract=False,**m):
    L=c.local();h=c.hip.copy();o=h[0]*[1,0,1];h=h-o;rot={b:L[b].as_quat() for b in MAIN}
    for b,q in rot.items():
        for i in range(1,len(q)):
            if q[i]@q[i-1]<0: q[i]*=-1
    OUT[name]=dict(n=c.n,fps=FPS,loop=loopit,extract=extract,rot={b:np.round(q,5).tolist() for b,q in rot.items()},hip=np.round(h/MS,5).tolist(),fing={b:np.round(r.as_quat(),5).tolist() for b,r in fing.items()},**m)
    print(f'{name:22s} {(c.n-1)/FPS:.2f}s',{k:(round(v,2) if isinstance(v,float) else v) for k,v in m.items()},'hip',np.round(h[-1],2),'err',round(getattr(c,'err',0),2))
# ───────── gaits
def gait(name,src,a,b,pmin,pmax,stretch=1.0,drop=0.0,cadence=1.0,lean=0.0,arms=1.0,f=.45,mirror=False,plant=0):
    c=src if isinstance(src,Clip) else Clip(src,a,b,mirror);d=c.hip[-1]-c.hip[0];c.yaw(-np.arctan2(d[0],d[2]));loop(c,pmin,pmax)
    d=c.hip[-1]-c.hip[0];c.yaw(-np.arctan2(d[0],d[2]))
    v=(c.hip[-1,2]-c.hip[0,2])/c.per;hands(c,.5)
    P=c.fk();T={s:P[s+'Foot'].copy() for s in('Left','Right')}
    c.hip[:,1]-=drop
    if lean:
        for b in('Spine','Chest','UpperChest','Neck','Head','LeftShoulder','LeftUpperArm','LeftLowerArm','LeftHand','RightShoulder','RightUpperArm','RightLowerArm','RightHand'): c.R[b]=Ro.from_rotvec([lean,0,0])*c.R[b]
        c.R['Neck']=Ro.from_rotvec([-lean*.4,0,0])*c.R['Neck'];c.R['Head']=Ro.from_rotvec([-lean*.85,0,0])*c.R['Head']
    base=np.outer(np.arange(c.n)/FPS,[0,0,v]);cen=c.hip-base;cz=cen[:,2].mean()
    for s in T:
        t=T[s];rel=t[:,2]-base[:,2]-cz;t=t.copy();t[:,2]=rel*stretch+base[:,2]+cz;t[:,1]=np.maximum(t[:,1],PR[s+'Foot'][1]-.02);T[s]=t
        if plant:       # the recording skates: hold the foot still on the ground for this many frames, and ease in and out of it
            m=c.n-1;q=t[:m]-base[:m];w=v*stretch;toe=P[s+'Toes'][:m,1]-P[s+'Foot'][:m,1]+q[:,1]
            cost=[max(toe[(k+j)%m] for j in range(plant)) for k in range(m)];k0=int(np.argmin(cost));ii=(k0+np.arange(plant))%m;mid=(plant-1)/2
            zz=np.median(q[ii,2]+w*(np.arange(plant)-mid)/FPS);off=np.zeros((m,2))
            for i in range(m):
                j=(i-k0+m//2)%m-m//2;e=np.clip(j,0,plant-1);a=(k0+e)%m;u=np.clip(1-abs(j-e)/6,0,1);u=u*u*(3-2*u)
                off[i]=u*(zz-w*(e-mid)/FPS-q[a,2]),u*(PR[s+'Toes'][1]-toe[a])
            off=np.r_[off,off[:1]];t[:,2]+=off[:,0];t[:,1]=np.maximum(t[:,1]+off[:,1],PR[s+'Foot'][1]-.02);print('plant',s,'from',k0,'moved',np.abs(off).max(0).round(2))
        c.ik(t,s)
    c.hip=c.hip-base+0;c.hip[:,[0,2]]-=c.hip[:,[0,2]].mean(0);h0=c.hip[0].copy()
    vv=v*stretch*cadence
    if cadence!=1: n=int(round(c.per/cadence*FPS))+1;T0=np.arange(c.n)/FPS;c.time(T0[[0,-1]],[0,(n-1)/FPS],n)
    # left foot strikes at phase 0 in every gait, so changing gait keeps step
    P=c.fk();z=P['LeftFoot'][:-1,2]-P['RightFoot'][:-1,2];k=int(z.argmax());ix=np.r_[np.arange(k,c.n-1),np.arange(0,k+1)]
    c.R={b:r[ix] for b,r in c.R.items()};c.hip=c.hip[ix]
    GAITS[name]=c;keep=c.hip[0]*[1,0,1];put(name,c,curl(f),True,speed=float(vv),steps=float(2/((c.n-1)/FPS)));OUT[name]['hip']=(np.round((np.array(OUT[name]['hip'])*MS+keep)/MS,5)).tolist()
gait('Walk','Male2_B3_Walk',5,125,.95,1.35,1.0,0,1.0)
gait('Jog_Fwd','Male1_C03_Run',0,44,.6,.85,1.22,.025,1.0,.04,f=.7)
gait('Sprint','143_01',2,48,.4,.62,1.3,.045,1.0,.10,f=.8)
LIMB=dict(CH)
class Meshy(Clip):
    """an in-place walk exported from Meshy on its UE5 Mannequin skeleton (sample_fbx.py -> json), given back its forward travel"""
    MAP={'Hips':'pelvis','Spine':'spine_01','Chest':'spine_02','UpperChest':'spine_03','Neck':'neck_01','Head':'head'}
    for s,e in(('Left','_l'),('Right','_r')):
        for a,b in(('Shoulder','clavicle'),('UpperArm','upperarm'),('LowerArm','lowerarm'),('Hand','hand'),('UpperLeg','thigh'),('LowerLeg','calf'),('Foot','foot'),('Toes','ball')): MAP[s+a]=b+e
    def reach(c,side,tgt):
        """bend the arm so the wrist lands on tgt; the elbow keeps its plane and the hand its angle"""
        P=c.fk();U,L,H=side+'UpperArm',side+'LowerArm',side+'Hand';h,k,f=P[U],P[L],P[H];a=np.linalg.norm(PR[U]-PR[L]);b=np.linalg.norm(PR[L]-PR[H])
        d=tgt-h;D=np.clip(np.linalg.norm(d,axis=1),abs(a-b)+.02,(a+b)*.995);x=nz(d);o=k-h;o=nz(o-x*(o*x).sum(1)[:,None]);q=np.clip((a*a+D*D-b*b)/(2*a*D),-1,1);nk=h+x*(a*q)[:,None]+o*(a*np.sqrt(1-q*q))[:,None];nf=h+x*D[:,None]
        for bn,u,w in((U,k-h,nk-h),(L,f-k,nf-nk)):
            u,w=nz(u),nz(w);z=np.cross(u,w);sn=np.linalg.norm(z,axis=1);c.R[bn]=Ro.from_rotvec(z/np.maximum(sn,1e-9)[:,None]*np.arctan2(sn,(u*w).sum(1))[:,None])*c.R[bn]
    def __init__(c,clip,cycles=0,reverse=False,who='meshy'):
        """cycles=0: a one-off move with its own path over the ground; otherwise that many rounds of a looping gait"""
        J=np.load(HERE+who+'/'+clip+'.npz');N=list(J['names']);P=J['P'].astype(float);R=J['R'].astype(float);assert abs(float(J['fps'])-FPS)<.01
        n=len(P)-1;m=c.MAP;i=lambda b:N.index(m[b]);rp={b:J['rp'][i(b)].astype(float) for b in m};rr={b:J['rr'][i(b)].astype(float) for b in m}
        if cycles:
            P=P-np.outer(np.arange(n+1)/n,(P[-1]-P[0])[0]*[1,0,1])[:,None]
            if reverse: P=P[::-1];R=R[::-1]
        ix=np.r_[np.tile(np.arange(n),cycles),0] if cycles else np.arange(n+1)
        L=lambda q:np.linalg.norm(q['LeftUpperLeg']-q['LeftLowerLeg'])+np.linalg.norm(q['LeftLowerLeg']-q['LeftFoot']);k=L(PR)/L(rp);c.n=len(ix);c.R={}
        for b in MAIN:
            D=Ro.from_matrix(R[ix,i(b)]@rr[b].T);T=GR[b]
            if b in LIMB: T=mrot(GR[b].apply([0,1,0]),rp[LIMB[b]]-rp[b])*GR[b]
            elif b.endswith('Hand'): l=b[:-4]+'LowerArm';T=mrot(GR[l].apply([0,1,0]),rp[b]-rp[l])*GR[b]
            elif b[-4:] in('Foot','Toes'): s=b[:-4];d=rp[s+'Toes']-rp[s+'Foot'];T=Ro.from_rotvec([0,np.arctan2(d[0],d[2]),0])*GR[b]
            c.R[b]=D*T
        for s in('Left','Right'):       # stiff boots: the toes give a little, no more
            F,B=s+'Foot',s+'Toes';rest=GR[F].inv()*GR[B];c.R[B]=c.R[F]*rest*Ro.from_rotvec((rest.inv()*c.R[F].inv()*c.R[B]).as_rotvec()*.2)
        c.hip=P[ix,i('Hips')]*k
        if not cycles:
            c.hip[:,1]+=PR['LeftFoot'][1]-rp['LeftFoot'][1]*k
            # nothing goes through the floor: the lowest joint keeps its own thickness of flesh above it. Hands that carry
            # weight together with the feet are placed by bending the arms; in a handstand they lift the body instead
            if c.hip[:,1].min()<0:      # a stunt on the hands, saved with the floor in the wrong place: stand it on the lower hand
                Q=c.fk();c.hip[:,1]+=gaussian_filter1d(.05-np.minimum(Q['LeftHand'][:,1],Q['RightHand'][:,1]),4,mode='wrap')
            Q=c.fk();th={'Head':.13,'UpperChest':.18,'Hips':.165,'LeftLowerLeg':.06,'RightLowerLeg':.06};so=c.sole(Q)
            need=-np.min([Q[b][:,1]-t for b,t in th.items()]+[so],0);hand=(.05-np.minimum(Q['LeftHand'][:,1],Q['RightHand'][:,1]))*np.clip((so-.12)/.2,0,1)
            up=gaussian_filter1d(np.maximum(np.maximum(need,hand),0),4,mode='nearest');c.hip[:,1]+=up;Q=c.fk();mv=[]
            for s in('Left','Right'):
                h=Q[s+'Hand'].copy();h[:,1]=gaussian_filter1d(np.maximum(h[:,1],.05),1.5,mode='nearest');mv.append(np.abs(h-Q[s+'Hand']).max());c.reach(s,h)
            print('meshy',clip,'body lifted',round(float(up.max()),3),'hands moved',np.round(mv,3));return
        c.hip[:,1]-=np.percentile(c.sole(),6)
        # how fast the ground passes under whichever foot carries the weight
        so=c.sole(each=True);Q=c.fk();v=[]
        for s in('Left','Right'):
            o='Right' if s=='Left' else 'Left';w=(so[s]<so[o])&(so[s]<.02);z=np.gradient(Q[s+'Foot'][:,2])*FPS;v+=list(-z[w])
        go=abs(float((J['P'][-1]-J['P'][0])[0][2]))*k/(n/FPS)       # a clip that really travels says so itself
        c.speed=go if go>.3 else float(np.median(v));print('meshy',clip,'ground speed',round(c.speed,2),'spread',np.round(np.percentile(v,[10,90]),2));c.hip[:,2]+=c.speed*np.arange(c.n)/FPS
gait('Walk_F',Meshy('Walking_Woman',3),0,0,.9,1.0)
gait('Walk_Steady_F',Meshy('Walking',3),0,0,1.0,1.06)
gait('Walk_Back_F',Meshy('Walk_Backward',3,True),0,0,.84,.9)     # stored walking forward: played in reverse
gait('Jog_Fwd_F',Meshy('Running',4),0,0,.6,.66,1.15,.015,f=.6)
HIS=dict(who='meshy_m')
gait('Walk_M',Meshy('Walking',3,**HIS),0,0,1.0,1.06)
gait('Walk_Back_M',Meshy('Walk_Backward',3,True,**HIS),0,0,.84,.9)
gait('Jog_Fwd_M',Meshy('Running',4,**HIS),0,0,.6,.66,1.15,.015,f=.6)
gait('Sprint_F',Meshy('RunFast',5),0,0,.44,.49,1.0,.05,f=.7,plant=6)
gait('Sprint_M',Meshy('RunFast',5,**HIS),0,0,.44,.49,1.07,.05,f=.7,plant=6)
def carry(name,base,amt,reach,point):
    """the same gait with a drawn sword: the right arm swings less, held low behind the hip, blade trailing"""
    import copy
    c=copy.deepcopy(GAITS[base]);P=c.fk();n=c.n;up=(c.R['UpperChest']*GR['UpperChest'].inv())
    U,L,H='RightUpperArm','RightLowerArm','RightHand'
    du=up.apply(nz(np.array([-.34,-1,-reach])));dl=up.apply(nz(np.array([-.22,-1,-reach*.55])))
    cu=c.R[U].apply([0,1,0]);cl=c.R[L].apply([0,1,0]);tu=nz(cu*(1-amt)+du*amt);tl=nz(cl*(1-amt)*.8+dl*amt)
    yaw0=up*Ro.identity()
    for b,d in((U,tu),(L,tl)):
        o0=c.R[b].apply([0,1,0]);x=np.cross(o0,d);sn=np.linalg.norm(x,axis=1);c.R[b]=Ro.from_rotvec(x/np.maximum(sn,1e-9)[:,None]*np.arctan2(sn,(o0*d).sum(1))[:,None])*c.R[b]
    want=up.apply(nz(np.array(point,float)));co=(want*tl).sum(1);an=np.clip(np.arccos(np.clip(co,-1,1)),np.radians(30),np.radians(100));o=nz(want-tl*co[:,None]);grip(c,tl*np.cos(an)[:,None]+o*np.sin(an)[:,None],tl,.7)
    m=OUT[base];put(name,c,{**curl(.4),**{k:v for k,v in curl(1.0).items() if k.startswith('Right')}},True,speed=m['speed'],steps=m['steps']);OUT[name]['hip']=m['hip']
# ───────── standing
def still(name,src,a,b,pmin,pmax,f,face=True,sword=False,fl=None):
    c=Clip(src,a,b);c.yaw(-c.facing(c.n//2,'UpperChest' if sword else 'Hips'));lockfeet(c,.8);loop(c,pmin,pmax);hands(c,.6)
    blade(c,[(0,GUARD if sword else (-.1,-.62,.75))],roll=.65 if sword else .3)
    c.hip[:,[0,2]]-=c.hip[:,[0,2]].mean(0);off=c.hip[0]*[1,0,1];F=curl(f);
    if fl is not None: F.update({k:v for k,v in curl(fl).items() if k.startswith('Left')})
    put(name,c,F,True);OUT[name]['hip']=(np.round((np.array(OUT[name]['hip'])*MS+off)/MS,5)).tolist()
carry('Walk_Sword','Walk',.6,.05,(-.12,-.55,.8));carry('Walk_Sword_F','Walk_Steady_F',.6,.05,(-.5,-.55,.7));carry('Walk_Back_Sword_F','Walk_Back_F',.6,.05,(-.5,-.55,.7));carry('Jog_Sword_F','Jog_Fwd_F',.75,.75,(-.25,-.2,-.95));carry('Walk_Sword_M','Walk_M',.6,.05,(-.4,-.55,.75));carry('Walk_Back_Sword_M','Walk_Back_M',.6,.05,(-.4,-.55,.75));carry('Jog_Sword_M','Jog_Fwd_M',.75,.75,(-.25,-.2,-.95));carry('Jog_Sword','Jog_Fwd',.75,.75,(-.25,-.2,-.95));carry('Sprint_Sword','Sprint',.85,1.05,(-.2,-.1,-.97));carry('Sprint_Sword_F','Sprint_F',.85,1.05,(-.2,-.1,-.97));carry('Sprint_Sword_M','Sprint_M',.85,1.05,(-.2,-.1,-.97))
still('Idle','Male1_A1_Stand',5,900,2.5,6.0,.35)
still('Sword_Idle','Male2_E8_Bounce',5,200,1.4,2.6,1.0,sword=True,fl=.45)
# ───────── strikes: (source frame -> game time) keys keep the hit moments the combat code expects
def strike(name,src,keys,L,bl=None,f=1.0,fl=None,mirror=False,face='end',yaw=0.0,body=False,extract=True,lock=True,hold=None,aim=None,drop=0.0):
    fps=load(src).fps;a,b=keys[0][0],keys[-1][0];c=Clip(src,a,b,mirror)
    if lock: lockfeet(c)
    st=[(k[0]-max(a,0))/fps for k in keys];c.time(st,[k[1] for k in keys],int(round(L*FPS))+1)
    if aim:       # point the blow itself straight ahead
        P=c.fk();i=int(round(aim[1]*FPS));d=P[aim[0]][i]-(P['LeftUpperArm'][i]+P['RightUpperArm'][i])/2 if 'Hand' in aim[0] else P[aim[0]][i]-P['Hips'][i];c.yaw(-np.arctan2(d[0],d[2])+yaw)
    else:
        i=c.n-1 if face=='end' else 0 if face=='start' else int(round(face*FPS));c.yaw(-c.facing(i,'Hips')+yaw)
    hands(c,.6)
    if drop:      # a fist aims at the head, a sword at the body: carry the arm lower
        d=c.R['RightUpperArm'].apply([0,1,0]);ax=nz(np.cross(d,[0,-1.,0]));q=Ro.from_rotvec(ax*drop)
        for b in('RightUpperArm','RightLowerArm','RightHand'): c.R[b]=q*c.R[b]
    if bl: blade(c,bl,body)
    F=curl(f)
    if fl is not None: F.update({k:v for k,v in curl(fl).items() if k.startswith('Left')})
    P=c.fk();h=P[aim[0] if aim else 'RightHand'];s=np.linalg.norm(np.gradient(h,axis=0),axis=1)*FPS;put(name,c,F,False,extract,peak=float(s.max()),at=float(s.argmax()/FPS))
    CL[name]=c;return c
CL={}
def turn_to(name,prev,src,keys,L,bl,**k):
    """a recovery that starts exactly where the blow ended"""
    c=strike(name,src,keys,L,bl,face='start',yaw=CL[prev].facing(CL[prev].n-1,'Hips'),**k);return c
if __name__=='__main__':
    G=GUARD
    A1=(.85,-.35,-.1);strike('Sword_Regular_A','Male2_Extended_1',[(154,0),(159,.10),(162.5,.215),(166,.31),(171,.43)],.43,[(0,(-.55,.7,-.45)),(.13,(-.85,.45,-.3)),(.225,(-.35,.1,.93)),(.31,(.7,-.2,.68)),(.43,A1)],fl=.4,face=.23,yaw=.25,drop=.42)
    turn_to('Sword_Regular_A_Rec','Sword_Regular_A','Male2_Extended_1',[(171,0),(186,.97)],.97,[(0,A1),(.55,G),(.97,G)],fl=.4,drop=.42)
    B1=(-.85,.15,-.5);strike('Sword_Regular_B','Male2_Extended_3',[(1137,0),(1143,.16),(1146.7,.265),(1150,.36),(1153,.53)],.53,[(0,(.9,.05,.0)),(.17,(.85,.0,.5)),(.265,(.0,.05,1)),(.36,(-.85,.1,.5)),(.53,B1)],fl=.4,face=.27,yaw=-.2)
    turn_to('Sword_Regular_B_Rec','Sword_Regular_B','Male2_E12_BackfistRight',[(40,0),(62,1.03)],1.03,[(0,B1),(.5,G),(1.03,G)],fl=.4)
    strike('Sword_Regular_C','Male2_Extended_2',[(183,0),(191,.33),(196,.53),(199.5,.66),(204,.90),(214,1.45),(222,2.0)],2.0,[(0,(.3,.5,.8)),(.3,(.75,.0,.6)),(.53,(.6,-.1,.8)),(.66,(-.35,.05,.93)),(.85,(-.9,-.15,.3)),(1.2,(-.6,-.35,.6)),(1.7,G),(2.0,G)],body=True,fl=.4,face=.68)
    CH=(0,-.42,.9);strike('Sword_Attack','02_07',[(392,0),(421,.26),(446,.39),(466,.50),(478,.80),(505,1.53)],1.53,[(0,(-.05,.85,.4)),(.2,(0,.55,-.8)),(.31,(0,.95,-.25)),(.385,(0,.35,.93)),(.48,CH),(.9,CH),(1.4,G),(1.53,G)],fl=1.0,face=.3)
    strike('TreeChopping','02_07',[(414,0),(446,.16),(467,.30),(478,.55),(500,.97)],.97,[(0,(0,.5,-.85)),(.08,(0,.95,-.2)),(.16,(0,.4,.9)),(.27,CH),(.6,CH),(.97,G)],fl=1.0,face=.1)
    H1=(.9,-.05,-.1);strike('Melee_Hook','Male2_E6_HookRight',[(21,0),(27,.13),(31.5,.245),(35,.33),(40,.47)],.47,[(0,G),(.13,(-.9,.15,-.3)),(.24,(-.3,.05,.95)),(.33,(.75,0,.6)),(.47,H1)],fl=.9,face=.25,yaw=.2,drop=.3)
    turn_to('Melee_Hook_Rec','Melee_Hook','Male2_E6_HookRight',[(40,0),(58,.60)],.60,[(0,H1),(.4,G),(.6,G)],fl=.9,drop=.3)
    strike('Sword_Dash_RM','135_09',[(335,0),(358,.16),(375,.30),(400,.62),(440,1.57)],1.57,[(0,(-.1,.3,.95)),(.16,(0,.05,1)),(1.0,(0,.05,1)),(1.4,G),(1.57,G)],fl=.8,aim=('RightHand',.3))
    strike('Punch_Jab','Male2_Extended_1',[(313,0),(318,.11),(321.3,.20),(326,.33),(329,.5),(330,.87)],.87,aim=('LeftHand',.2))
    strike('Punch_Cross','Male2_E4_CrossRight',[(13,0),(20,.13),(26,.235),(31,.36),(50,1.0)],1.0,aim=('RightHand',.24))
    strike('Kick_Round','Male2_G9_RoundhouseRight',[(1,0),(9,.12),(15.5,.23),(24,.42),(48,.95)],.95,aim=('RightFoot',.23))
    strike('Sword_Block','Male2_E17_BlockMiddleHigh',[(9,0),(15,.09),(21,.17),(30,.60),(31,1.23)],1.23,[(0,G),(.16,(.72,.62,.3)),(1.23,(.72,.62,.3))],fl=.6,face='end',yaw=-.35)
    strike('Sword_Regular_Combo','Male2_Extended_2',[(125,0),(215,3.0)],3.0,[(0,G),(.4,(.6,.3,.7)),(.9,G),(1.3,(-.7,.3,.6)),(1.7,G),(2.1,(.75,0,.6)),(2.35,(.6,-.1,.8)),(2.5,(-.35,.05,.93)),(2.7,(-.9,-.15,.3)),(3.0,(-.6,-.35,.6))],body=True,fl=.4,face='start')
    gait('Guard_Walk','Male2_E3_Advance',20,170,.8,2.2,1.5,.01,1.6);c=GAITS['Guard_Walk'];blade(c,[(0,(.6,.68,.42))],body=True);h=OUT['Guard_Walk'];put('Guard_Walk',c,curl(1.0),True,speed=h['speed'],steps=h['steps']);OUT['Guard_Walk']['hip']=h['hip']
    # ── from Meshy: dodge, push-ups, emotes
    flat=curl(.12)
    def at(name,c,off):
        h=c.hip-c.hip[0]*[1,0,1]+off*[1,0,1];OUT[name]['hip']=np.round(h/MS,5).tolist()
    for who,x,y in(('meshy','_F',''),('meshy_m','_M','_M')):
        c=Meshy('Roll_Dodge_1',who=who);c.time([.10,.58,.78,1.07,1.2667],[0,.25,.45,.72,.95]);put('Roll'+x,c,curl(.5),False,True)
        a=Meshy('idle_to_push_up',who=who);down=a.hip[-1]-a.hip[0];b=Meshy('push_up',who=who);u=Meshy('push_up_to_idle',who=who)
        put('Pushup_In'+y,a,flat);loop(b,1.45,1.5,0);put('Pushup'+y,b,flat,True);at('Pushup'+y,b,down);put('Pushup_Out'+y,u,flat);at('Pushup_Out'+y,u,down);print('push-ups end',np.round((np.array(OUT['Pushup_Out'+y]['hip'])[-1]*MS),2))
    c=Meshy('Backflip_Sweep_Kick',who='meshy_m');put('Flip_M',c,curl(.3),False,True)
    c=Meshy('Breakdance_1990',who='meshy_m');loop(c,.49,.5,0);mid=c.hip.mean(0);put('Dance_M',c,curl(.1),True);at('Dance_M',c,c.hip[0]-mid)
    c=Meshy('Handstand_Flip');put('Flip_F',c,curl(.2),False,True)
    c=Meshy('All_Night_Dance');loop(c,8.1,8.17,0);mid=c.hip.mean(0);put('Dance_F',c,curl(.35),True);at('Dance_F',c,c.hip[0]-mid)
    # each path's own dance and flip (Rig.own looks for <move>_<path>_F/_M before the shared one)
    for name,clip,who in(('Flip_beast_F','Backflip_and_Rise','meshy'),('Flip_demonic_F','Backflip_Jump','meshy'),('Flip_righteous_M','Rising_Flying_Kick','meshy_m'),('Flip_beast_M','Sprint_Roll_and_Flip','meshy_m'),('Flip_demonic_M','Backflip_and_Hooks','meshy_m')):
        put(name,Meshy(clip,who=who),curl(.3),False,True)
    for name,clip,who in(('Dance_righteous_F','ymca_dance','meshy'),('Dance_beast_F','Bubble_Dance','meshy'),('Dance_righteous_M','Cardio_Dance','meshy_m'),('Dance_beast_M','Hip_Hop_Dance_3','meshy_m'),('Dance_demonic_M','Hip_Hop_Dance_2','meshy_m')):
        c=Meshy(clip,who=who);c.hip-=np.outer(np.arange(c.n)/(c.n-1),(c.hip[-1]-c.hip[0])*[1,0,1]);T=(c.n-1)/FPS;loop(c,T-.12,T-.02,0);mid=c.hip.mean(0);put(name,c,curl(.2),True);at(name,c,c.hip[0]-mid)
    c=Meshy('Roll_Dodge',who='meshy_m');c.time([.35,.97,1.2,1.62,1.8],[0,.25,.45,.72,.95]);put('Roll_demonic_M',c,curl(.5),False,True)
    del OUT['Walk_Steady_F']
    json.dump(OUT,open(HERE+'clips.json','w'));print(os.path.getsize(HERE+'clips.json')//1024,'KB')
