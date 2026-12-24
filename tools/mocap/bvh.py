import numpy as np
def ax(a,d):
    c,s=np.cos(d),np.sin(d);R=np.zeros(d.shape+(3,3));i={'X':0,'Y':1,'Z':2}[a];j,k=(i+1)%3,(i+2)%3
    R[...,i,i]=1;R[...,j,j]=c;R[...,k,k]=c;R[...,j,k]=-s;R[...,k,j]=s;return R
class Bvh:
    def __init__(s,path,fps=60):
        T=open(path).read().split('MOTION');s.names=[];s.par=[];s.off=[];s.ch=[];st=[];end=False;s.ends={}
        for l in T[0].splitlines():
            w=l.split()
            if not w: continue
            if w[0] in('ROOT','JOINT'): s.names.append(w[1]);s.par.append(st[-1] if st else -1);st.append(len(s.names)-1);s.off.append(None);s.ch.append([]);end=False
            elif w[0]=='End': end=True;st.append(st[-1])
            elif w[0]=='OFFSET':
                v=[float(x) for x in w[1:4]]
                if end: s.ends[st[-1]]=np.array(v)
                else: s.off[st[-1]]=v
            elif w[0]=='CHANNELS': s.ch[st[-1]]=w[2:]
            elif w[0]=='}': st.pop();end=False
        L=T[1].strip().splitlines();n=int(L[0].split()[-1]);dt=float(L[1].split()[-1]);D=np.array([[float(x) for x in l.split()] for l in L[2:2+n] if l.strip()])
        s.srcfps=1/dt;k=max(1,int(round(1/dt/fps)));D=D[::k];s.fps=1/dt/k;s.off=np.array(s.off);F=len(D);s.n=F
        s.R=np.zeros((F,len(s.names),3,3));s.P=np.zeros((F,len(s.names),3));c=0
        for i,ch in enumerate(s.ch):
            R=np.broadcast_to(np.eye(3),(F,3,3));p=np.broadcast_to(s.off[i],(F,3)).copy()
            for q in ch:
                if 'pos' in q: 
                    if s.par[i]<0: p[:,'XYZ'.index(q[0])]=D[:,c]
                    else: p[:,'XYZ'.index(q[0])]=D[:,c]
                else: R=R@ax(q[0],np.radians(D[:,c]))
                c+=1
            if s.par[i]<0: s.R[:,i]=R;s.P[:,i]=p
            else: j=s.par[i];s.R[:,i]=s.R[:,j]@R;s.P[:,i]=s.P[:,j]+np.einsum('fij,fj->fi',s.R[:,j],p)
    def i(s,n): return s.names.index(n)
