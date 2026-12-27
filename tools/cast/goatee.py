# goatee.py : Peddler Gao's goatee, a thick lump hanging under the chin, becomes a small pointed tuft that lies against it. First version stays in m3_before/merchant_first.glb
import sys,os,shutil;sys.path.insert(0,'scripts')
from geo import *
F='m3_before/merchant_first.glb'
if not os.path.exists(F): shutil.copy('m3/merchant_hi.glb',F)
g=glb(F);v=g['v'];H=np.ptp(v[:,1]);y0=v[:,1].min();c=np.median(v[v[:,1]>y0+.88*H],0);X=(v[:,0]-c[0])/H;Y=(v[:,1]-y0)/H;Z=(v[:,2]-c[2])/H
ss=lambda a,b,t:(lambda q:q*q*(3-2*q))(np.clip((t-a)/(b-a),0,1))
side=1-ss(.012,.021,np.abs(X));zone=(Y<.8625)&(Y>.822)&(Z>.030)&(np.abs(X)<.021)&~((Y<.8405)&(np.abs(X)>.0145))
x,y,z=X[zone],Y[zone],Z[zone];s=side[zone]
# the front of the chin without the lump
chin=np.interp(y,[.835,.843,.848,.853,.858,.8625],[.052,.055,.0585,.0600,.0592,.0580])-9.*x*x
hang=ss(.8465,.8385,y)          # 0 on the chin, 1 on what hangs free
z1=np.where(z>chin,chin+(z-chin)*.22,z);z1=z*(1-s)+z1*s
t=np.clip((.8455-y)/(.8455-.828),0,1);zc=.0565-.003*t;z2=zc+(z-.052)*.27*(1-.55*t);x2=x*(.62-.47*t**1.3);y2=.8455-(.8455-y)*.56
nx=x*(1-hang)+x2*hang;nz=z1*(1-hang)+z2*hang;ny=y*(1-hang)+y2*hang;nx=nx*(1-.0*s)
v[zone]=np.stack([nx*H+c[0],ny*H+y0,nz*H+c[2]],1)
# smooth what was reshaped, and only that
from scipy.sparse import coo_matrix,diags
f=g['f'];e=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]);e=np.concatenate([e,e[:,::-1]]);A=coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(len(v),)*2).tocsr();A.data[:]=1;M=diags(1/np.asarray(A.sum(1)).ravel())@A;w=np.zeros(len(v));w[zone]=1
for _ in range(3): w=np.minimum(M@w,1)
for _ in range(9): v=v+(M@v-v)*(.6*w)[:,None]
b=bytearray(open(F,'rb').read());n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);a=j['accessors'][j['meshes'][0]['primitives'][0]['attributes']['POSITION']];q=j['bufferViews'][a['bufferView']];o=28+n+q.get('byteOffset',0)+a.get('byteOffset',0);r=v.astype('<f4').tobytes();b[o:o+len(r)]=r;open('m3/merchant_hi.glb','wb').write(b);print('reshaped',int(zone.sum()),'points')
