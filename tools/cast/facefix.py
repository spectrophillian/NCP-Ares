# facefix.py : the head gets its own eye. The drawing looks at the face level, the camera that fits the whole figure looks up at it, so eyes, nose and mouth missed the model's by up to a sixth of the face.
#   facefix.py fit ids ... : marks (read off shots/mk_<id>.png) -> the head's own camera, features moved to where the drawing has them -> m3/<id>_hi.glb (the first one stays in m3_before/) and faces/<id>.json
import sys,json,os,shutil;sys.path.insert(0,'scripts')
from geo import *
from scipy.optimize import least_squares
from scipy.spatial import cKDTree
W3=2576/3
# id: box, share of the feature shift the shape takes, [(x,y in the drawing's panel),(x,y in the model's panel)] as seen in the sheet of 2576 wide
M=dict(
 banditking=((371,119,523,266),.9,[((325,320),(1178,218)),((558,320),(1412,215)),((378,325),(1232,222)),((512,325),(1358,222)),((275,318),(1125,215)),((605,318),(1465,215)),((395,300),(1268,185)),((470,300),(1318,188)),((243,270),(1092,122)),((640,272),(1500,125)),
  ((437,455),(1300,312)),((367,462),(1238,322)),((515,462),(1366,322)),((437,487),(1300,348)),((435,560),(1298,442)),((435,598),(1298,520)),((262,575),(1085,428)),((617,575),(1510,430)),((318,612),(1220,480)),((555,612),(1375,480)),((130,312),(975,268)),((150,505),(988,430)),((740,312),(1610,262)),((735,500),(1595,430))]),
 beast_master=((373,143,522,287),.9,[((340,190),(1138,170)),((602,190),(1406,170)),((415,165),(1240,150)),((530,165),(1345,150)),((250,130),(1070,108)),((690,125),(1520,108)),((470,350),(1300,280)),((375,360),(1212,282)),((562,360),(1375,282)),((470,418),(1300,325)),
  ((470,515),(1300,535)),((325,560),(1165,590)),((615,560),(1440,590)),((262,478),(1138,475)),((680,470),(1450,470)),((172,250),(1010,240)),((205,380),(1105,372)),((735,250),(1572,240)),((700,400),(1478,370)),((85,70),(895,38)),((118,300),(945,310)),((808,72),(1690,38)),((800,260),(1640,290))]),
 beast_f=((373,120,524,267),.9,[((310,487),(1190,527)),((555,487),(1390,527)),((300,420),(1190,490)),((550,420),(1390,490)),((225,485),(1140,535)),((640,478),(1440,530)),((365,508),(1240,530)),((498,508),(1338,530)),((430,615),(1292,640)),((430,660),(1292,672)),((376,640),(1249,645)),((490,640),(1345,645)),
  ((437,728),(1295,752)),((345,725),(1200,748)),((525,722),(1385,742)),((437,768),(1295,790)),((437,230),(1290,318)),((213,400),(1165,455)),((630,400),(1425,440)),((190,560),(1135,570)),((663,560),(1445,570))]),
 farmer_f=((376,135,526,280),.9,[((305,230),(1152,180)),((573,225),(1410,180)),((215,240),(1092,192)),((650,235),(1478,190)),((365,248),(1210,190)),((498,245),(1338,190)),((290,140),(1135,65)),((590,140),(1420,60)),((370,165),(1228,92)),((492,165),(1335,92)),((445,375),(1281,285)),((440,420),(1281,320)),((355,385),(1217,300)),((520,380),(1350,300)),
  ((440,495),(1283,432)),((440,545),(1283,478)),((440,462),(1283,385)),((300,462),(1168,432)),((562,468),(1400,430)),((440,690),(1283,588)),((440,620),(1283,540)),((195,470),(1040,425)),((250,585),(1095,510)),((340,655),(1190,572)),((690,430),(1545,420)),((640,575),(1490,510)),((545,655),(1380,572)),((150,280),(1003,240)),((722,290),(1566,240))]),
 fangelder=((373,126,525,273),.9,[((340,312),(1168,322)),((582,308),(1425,318)),((398,322),(1212,325)),((500,320),(1378,322)),((415,290),(1238,285)),((492,290),(1345,290)),((255,240),(1062,205)),((648,230),(1520,190)),((330,262),(1140,245)),((575,258),(1435,235)),((460,460),(1298,445)),((385,452),(1235,445)),((537,452),(1370,445)),((460,505),(1298,490)),((460,513),(1298,502)),
  ((455,578),(1293,580)),((455,602),(1293,615)),((355,612),(1190,625)),((560,608),(1400,625)),((290,600),(1120,575)),((640,600),(1475,575)),((255,640),(1090,640)),((668,640),(1495,640)),((243,750),(1060,750)),((688,750),(1528,750)),((118,222),(960,250)),((190,470),(1018,530)),((738,215),(1620,245)),((695,450),(1560,530)),((458,92),(1293,95)),((205,330),(1030,330)),((697,330),(1560,330))]),
 merchant=((377,142,527,287),.9,[((297,225),(1155,297)),((562,222),(1413,295)),((228,240),(1113,297)),((630,232),(1465,292)),((360,235),(1200,300)),((497,238),(1355,300)),((305,130),(1150,160)),((568,125),(1418,155)),((207,175),(1070,205)),((652,170),(1503,195)),((382,140),(1252,205)),((483,138),(1315,205)),((433,350),(1283,420)),((352,370),(1198,425)),((520,368),(1365,425)),((433,405),(1283,468)),
  ((292,500),(1105,522)),((585,500),(1468,522)),((435,475),(1283,558)),((435,500),(1283,600)),((435,545),(1283,645)),((437,712),(1283,806)),((403,640),(1215,718)),((487,640),(1352,718)),((195,600),(1045,628)),((655,600),(1535,628)),((75,215),(935,185)),((130,462),(985,510)),((765,210),(1655,185)),((725,450),(1590,510))]),
 worker_m=((374,105,528,254),.9,[((313,440),(1168,348)),((548,435),(1405,345)),((250,445),(1105,350)),((612,440),(1468,345)),((368,455),(1230,352)),((488,452),(1340,352)),((255,355),(1120,278)),((600,350),(1450,278)),((395,398),(1255,310)),((470,398),(1320,310)),((428,565),(1295,470)),((428,625),(1295,525)),((363,595),(1220,495)),((498,590),(1370,495)),
  ((432,692),(1290,600)),((340,697),(1180,600)),((525,690),(1395,598)),((430,720),(1290,632)),((430,790),(1290,720)),((160,480),(1025,400)),((692,480),(1555,400)),((183,630),(1048,560)),((675,625),(1535,555)),((110,420),(958,330)),((160,632),(1030,552)),((735,408),(1620,330)),((690,620),(1550,550)),((430,200),(1290,163))]))
ss=lambda a,b,t:(lambda q:q*q*(3-2*q))(np.clip((t-a)/(b-a),0,1))
def px(i):
    b,g,l=M[i];z=W3/(b[2]-b[0]);a=np.array(l,float);d=a[:,0]/z+[b[0],b[1]];m=(a[:,1]-[W3,0])/z+[b[0],b[1]];return d,m,g
def rbf(at,val,rad,reg=.02):   # a smooth sheet through the marks that lies flat again a few finger-widths away
    ph=lambda r:np.clip(1-r/rad,0,1)**4*(4*r/rad+1);K=ph(np.linalg.norm(at[:,None]-at[None],axis=2));c=np.linalg.solve(K+reg*np.eye(len(at)),val)
    return lambda q:np.concatenate([ph(np.linalg.norm(q[e:e+20000,None]-at[None],axis=2))@c for e in range(0,len(q),20000)]) if len(q) else np.zeros((0,val.shape[1]))
def eye(i,v):   # the camera the marks were read through; found once and kept
    q=f'faces/{i}_cam.npy'
    if not os.path.exists(q):
        import marks
        im,m,*_=marks.head(i);os.makedirs('faces',exist_ok=True);np.save(q,fit_camera(v,m)[0])
    return np.load(q)
def raw(i): return f'm3_before/{i}_hi.glb' if os.path.exists(f'm3_before/{i}_hi.glb') else f'm3/{i}_hi.glb'
STRICT=('beast_master','farmer_f')   # these two had an eye mark on the back of the head; the other five are approved as they were fitted
def front(v,f,x,q):   # the point of the surface that the camera sees at q: the nearest triangle under it, never one behind
    u,z=project(v,x);a,b,c=u[f[:,0]],u[f[:,1]],u[f[:,2]];d=(b[:,0]-a[:,0])*(c[:,1]-a[:,1])-(c[:,0]-a[:,0])*(b[:,1]-a[:,1]);d=np.where(np.abs(d)<1e-12,np.nan,d);o=[]
    for p in q:
        s=((p[0]-a[:,0])*(c[:,1]-a[:,1])-(c[:,0]-a[:,0])*(p[1]-a[:,1]))/d;t=((b[:,0]-a[:,0])*(p[1]-a[:,1])-(p[0]-a[:,0])*(b[:,1]-a[:,1]))/d;k=np.nonzero((s>=0)&(t>=0)&(s+t<=1))[0]
        if not len(k): o.append(None);continue
        w=np.stack([1-s[k]-t[k],s[k],t[k]],1);n=(z[f[k]]*w).sum(1).argmax();o.append((v[f[k[n]]]*w[n][:,None]).sum(0))
    return o
LASH=dict(farmer_f=[(0,2),(1,3)],beast_master=[(0,2),(1,3)]);SOFT=dict(beast_master=(.021,.0115,25))   # eyelashes that were modelled as fins and stuck out as spikes: the eye becomes a smooth lid, the paint does the rest
def lashes(v,f,at,H,rx=.017,ry=.0075,n=60):
    from scipy.sparse import coo_matrix,diags
    u,inv=np.unique(np.round(v/H,6),axis=0,return_inverse=True);inv=inv.ravel();p=np.zeros((len(u),3));np.add.at(p,inv,v);p/=np.bincount(inv)[:,None];g=inv[f];e=np.concatenate([g[:,[0,1]],g[:,[1,2]],g[:,[2,0]]]);e=np.concatenate([e,e[:,::-1]]);w=np.zeros(len(p))
    for c in at: d=(p-c)/H;w=np.maximum(w,(1-ss(.65,1.,np.hypot(d[:,0]/rx,d[:,1]/ry)))*(np.abs(d[:,2])<.03))
    k=np.nonzero(w>0)[0];A=coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(len(p),)*2).tocsr();A.data[:]=1;A=A[k];deg=np.asarray(A.sum(1)).ravel();q=p.copy()
    for _ in range(n): q[k]+=.6*w[k,None]*(A@q/deg[:,None]-q[k])
    print('   lashes smoothed:',len(k),'corners, most',round(float(np.linalg.norm(q-p,axis=1).max()/H*100),2),'% of the height');return q[inv]
def fit(i,say=True):
    d,m,g=px(i);G=glb(raw(i));v=G['v'];x=eye(i,v);u,z=project(v,x);t=cKDTree(u);P=[]
    for q in m:
        for r in(1.2,2.5,5,9):
            j=t.query_ball_point(q,r)
            if len(j)>3: break
        j=np.array(j);j=j[z[j]>z[j].max()-.01];P.append(v[j].mean(0))
    if i in STRICT:
        fr=front(v,G['f'],x,m);P=[b if a is None else a for a,b in zip(fr,P)]
        if say: print(i,'marks moved to the front:',[(k,round(float(b[2]),3),round(float(a[2]),3)) for k,(a,b) in enumerate(zip(P,[q for q in [np.array(z) for z in json.load(open(f'faces_r3/{i}.json'))['pts']]])) if abs(a[2]-b[2])>.02],'off the shape:',[k for k,a in enumerate(fr) if a is None])
    P=np.array(P);sc=np.array([x[0]*.05,.1,5,5,.1,.03]);res=lambda a:np.concatenate([(project(P,x+a*sc)[0]-d).ravel(),a[[0,1,5]]*[7.,4.,3.]]);a=least_squares(res,np.zeros(6),loss='soft_l1',f_scale=3.).x;h=x+a*sc;e0=np.linalg.norm(project(P,x)[0]-d,axis=1);e=d-project(P,h)[0];n=np.linalg.norm(e,axis=1)
    if say: print(i,f'marks {len(d)}  off before {np.median(e0):.1f} px (most {e0.max():.1f})  with its own eye {np.median(n):.1f} (most {n.max():.1f})  pitch {x[4]:.3f} -> {h[4]:.3f}  scale {h[0]/x[0]:.3f}  k {h[1]:.2f}',flush=True)
    # the shape itself goes the rest of the way: features slide across the face, only on its front half
    f=rbf(project(P,h)[0],np.clip(e,-11,11)*g,40);hu,hz=project(v,h);H=np.ptp(v[:,1]);zf=np.percentile(project(P,h)[1],90);top=P[:,1].max()+.03*H;low=P[:,1].min()-.05*H;k=(v[:,1]>low)&(v[:,1]<top)&(hz>zf-.10*H);w=ss(zf-.10*H,zf-.045*H,hz[k])*ss(low,low+.03*H,v[k,1]);r=f(hu[k])*w[:,None]
    per=1/(1-h[1]*hz[k])*h[0];cp,sp,cy,sy=np.cos(h[4]),np.sin(h[4]),np.cos(h[5]),np.sin(h[5]);R=np.array([cy,0,sy]);U=np.array([sy*sp,cp,-cy*sp]);nv=v.copy();nv[k]+=(r[:,:1]/per[:,None])*R-(r[:,1:]/per[:,None])*U
    if i in LASH: nv=lashes(nv,G['f'],[(P[l]+P[m])/2 for l,m in LASH[i]],H,*SOFT.get(i,()))
    t2=cKDTree(v);jj=t2.query(P,k=12)[1];P2=nv[jj].mean(1)+(P-v[jj].mean(1));left=d-project(P2,h)[0];lo=min(P[:,1].min(),1e9)
    os.makedirs('faces',exist_ok=True);json.dump(dict(cam=h.tolist(),at=project(P2,h)[0].tolist(),off=left.tolist(),low=float(P2[:,1].min()),H=float(H),pts=P2.tolist(),d=d.tolist()),open(f'faces/{i}.json','w'))
    if say: print('   shape moved by up to',round(float(np.linalg.norm(nv-v,axis=1).max()/H*100),2),'% of the height; left over',round(float(np.linalg.norm(left,axis=1).max()),1),'px')
    return G,nv,h
def save(i,G,nv):   # same file, new corners
    os.makedirs('m3_before',exist_ok=True);src=raw(i)
    if src.startswith('m3/'): shutil.copy(src,f'm3_before/{i}_hi.glb')
    b=bytearray(open(f'm3_before/{i}_hi.glb','rb').read());n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);A=j['meshes'][0]['primitives'][0]['attributes']['POSITION'];a=j['accessors'][A];q=j['bufferViews'][a['bufferView']];assert (q.get('byteStride') or 12)==12;o=28+n+q.get('byteOffset',0)+a.get('byteOffset',0);w=nv.astype('<f4').tobytes();b[o:o+len(w)]=w;open(f'm3/{i}_hi.new','wb').write(b);os.replace(f'm3/{i}_hi.new',f'm3/{i}_hi.glb')
def load(i): return json.load(open(f'faces/{i}.json')) if os.path.exists(f'faces/{i}.json') else None
def zone(F,p): return ss(F['low']-.035*F['H'],F['low']-.004*F['H'],p[:,1])      # 1 on the head, 0 from the collar down
def where(F,p):   # the spot in the drawing that shows this spot of the head
    u,z=project(p,np.array(F['cam']));return u+rbf(np.array(F['at']),np.array(F['off']),40)(u),z,u
if __name__=='__main__':
    import marks,cv2
    for i in sys.argv[2:]:
        G,nv,h=fit(i);save(i,G,nv);im,m,t,H=marks.head(i);G['v']=nv;c=np.array(load(i)['d']).mean(0);w=.075*H;box=(int(c[0]-w),int(t-.01*H),int(c[0]+w),int(t+.19*H));Z=5;a=np.asarray(im.crop(box).resize(((box[2]-box[0])*Z,(box[3]-box[1])*Z),3)).copy();A,B=marks.view(G,h,box,Z);mix=(a*.5+A*.5).astype(np.uint8);Image.fromarray(np.concatenate([a,A,B,mix],1)).save(f'shots/ff_{i}.png')
