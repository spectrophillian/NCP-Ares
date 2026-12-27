# white.py ids... : how much of the paint below the chest is bare background white, and where
import sys;sys.path.insert(0,'scripts')
import numpy as np,cv2,patch as P
B=P.B
for i in sys.argv[1:]:
    V,N,U,F,im=P.load(i);T=len(im);tri,bar=B.raster(U,F,T);yy,xx=np.nonzero(tri>=0);p=(V[F[tri[yy,xx]]]*bar[yy,xx][...,None]).sum(1);H=np.ptp(V[:,1]);y=(p[:,1]-V[:,1].min())/H;x=(p[:,0]-(V[:,0].min()+V[:,0].max())/2)/H
    l=cv2.cvtColor(im.astype(np.float32)/255,cv2.COLOR_BGR2LAB)[yy,xx];w=(l[:,0]>84)&(np.hypot(l[:,1],l[:,2])<5);print(i,'white',int(w.sum()),'of',len(w),' by height (tenths):',np.histogram(y[w],np.linspace(0,1,11))[0].tolist())
