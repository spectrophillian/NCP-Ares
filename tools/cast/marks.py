# marks.py ids ... : the face in the drawing and the same place on the dense model, 9 times enlarged, with a grid in drawing pixels -> shots/mk_<id>.png
import sys,json;sys.path.insert(0,'scripts')
from geo import *
import cv2
pick=json.load(open('pick.json'));Z=9
def head(i):
    im=Image.open(f'draw/{i}_{pick.get(i,1)}.png').convert('RGB');m=mask_of(im);ys=np.nonzero(m.sum(1)>3)[0];h=ys[-1]-ys[0];return im,m,ys[0],h
def view(g,x,box,Z=Z,lit=True):
    x0,y0,x1,y1=box;v,f=g['v'],g['f'];u,_=project(v,x);k=(u[:,0]>x0-8)&(u[:,0]<x1+8)&(u[:,1]>y0-8)&(u[:,1]<y1+8);n=normals(v,f);r=np.cumsum(k)-1;f=r[f[k[f].all(1)]];v,n,c=v[k],n[k],g['c'][k];z=x.copy();z[0]*=Z;z[2]=(x[2]-x0)*Z;z[3]=(x[3]-y0)*Z
    c=np.where(c<=.0031308,c*12.92,1.055*np.maximum(c,1e-6)**(1/2.4)-.055);sh=np.clip(n@np.array([-.45,.55,.7]),0,1);H,W=int((y1-y0)*Z),int((x1-x0)*Z);out=[]
    for a in((c*(.55+.55*sh[:,None])),np.repeat((.12+.85*sh)[:,None],3,1)):
        C,D,*_=splat(*filled(v,n,np.clip(a,0,1).astype(np.float32),f,z[0]),z,(H,W));out.append((np.where((D>-5)[...,None],C,.45)*255).astype(np.uint8))
    return out
def grid(a,box,Z=Z):
    a=a.copy();x0,y0,x1,y1=box
    for q in range(int(np.ceil(x0/10)*10),int(x1),10): p=int((q-x0)*Z);cv2.line(a,(p,0),(p,a.shape[0]),(0,255,255) if q%50==0 else (0,160,160),1);cv2.putText(a,str(q),(p+2,12),0,.42,(255,255,0),1,16)
    for q in range(int(np.ceil(y0/10)*10),int(y1),10): p=int((q-y0)*Z);cv2.line(a,(0,p),(a.shape[1],p),(0,255,255) if q%50==0 else (0,160,160),1);cv2.putText(a,str(q),(2,p-2),0,.42,(255,255,0),1,16)
    return a
if __name__=='__main__':
    import facefix as FF
    for i in sys.argv[1:]:
        im,m,t,h=head(i);g=glb(FF.raw(i));x=FF.eye(i,g['v']);c=np.nonzero(m[t:t+int(.11*h)].any(0))[0];cx=x[2];w=.062*h;box=(int(cx-w),int(t+.045*h),int(cx+w),int(t+.165*h));a=np.asarray(im.crop(box).resize(((box[2]-box[0])*Z,(box[3]-box[1])*Z),3));A,B=view(g,x,box);r=np.concatenate([grid(a,box),grid(A,box),grid(B,box)],1);Image.fromarray(r).save(f'shots/mk_{i}.png');print(i,box,r.shape)
