# warp.py : a smooth sheet of rubber between the model's picture and its drawing (outline, colours and features pull; bending costs)
import numpy as np,torch,torch.nn.functional as F,cv2
torch.set_num_threads(4)
def blur(t,s):
    if s<=0: return t
    r=int(3*s+.5);k=torch.exp(-torch.arange(-r,r+1.)**2/(2*s*s));k/=k.sum();c=t.shape[1];t=F.conv2d(F.pad(t,(r,r,0,0),mode='replicate'),k.view(1,1,1,-1).repeat(c,1,1,1),groups=c);return F.conv2d(F.pad(t,(0,0,r,r),mode='replicate'),k.view(1,1,-1,1).repeat(c,1,1,1),groups=c)
def lab(a): return cv2.cvtColor(np.clip(a,0,1).astype(np.float32),cv2.COLOR_RGB2LAB)
def fit(draw,m,C,R,face=None,stiff=1.0,near=0,most=0):
    """draw, m: the drawing and its mask; C, R: the model's picture and its mask. Gives for each pixel of the model's picture the shift into the drawing."""
    h,w=m.shape;A=lab(draw)*m[...,None];B=lab(C)*R[...,None]
    t=lambda a:torch.from_numpy(np.ascontiguousarray(a).astype(np.float32))
    # the model's paint is washed out: bring it to the drawing's scale before comparing
    for k in(1,2): B[...,k]*=np.std(A[...,k][m])/max(np.std(B[...,k][R]),1e-3)
    A=torch.cat([t(m)[None],t(A).permute(2,0,1)/[1,100][1]])[None];B=torch.cat([t(R)[None],t(B).permute(2,0,1)/100])[None]
    gy,gx=torch.meshgrid(torch.arange(h)+.5,torch.arange(w)+.5,indexing='ij');G=None;fw=torch.ones(1,1,h,w)
    if face is not None: x0,y0,x1,y1=face;fw[...,y0:y1,x0:x1]=4.
    if near: fw=fw*torch.from_numpy(cv2.dilate(R.astype(np.uint8),np.ones((2*near+1,2*near+1))).astype(np.float32))[None,None]   # what the painter invented far from the figure does not pull
    for q,cell,it,lim in((8,160,150,.12),(4,96,150,.1),(2,56,120,.05)):
        a=F.avg_pool2d(A,q);b=F.avg_pool2d(B,q);W=F.avg_pool2d(fw,q);H,Wd=a.shape[2:];gh,gw=h//cell+3,w//cell+3
        G=torch.zeros(1,2,gh,gw) if G is None else F.interpolate(G,(gh,gw),mode='bicubic',align_corners=True);G=G.detach().requires_grad_(True);op=torch.optim.Adam([G],lr=1.2)
        def nrm(z,k): s=48/q;d=blur(k,s)+.02;mu=blur(z*k,s)/d;return (z-mu)/torch.sqrt(blur((z-mu)**2*k,s)/d+.0008)*k
        bn=nrm(blur(b[:,1:2],.6),b[:,:1]);gyq,gxq=torch.meshgrid(torch.arange(H)+.5,torch.arange(Wd)+.5,indexing='ij')
        ab=blur(a,.6);an=nrm(ab[:,1:2],a[:,:1])
        for i in range(it):
            d=F.interpolate(G,(H,Wd),mode='bicubic',align_corners=True);u=torch.stack([(gxq+d[0,0]/q)/Wd*2-1,(gyq+d[0,1]/q)/H*2-1],-1)[None];S=F.grid_sample(torch.cat([ab,an],1),u,align_corners=False,padding_mode='border')
            k=(S[:,:1]*b[:,:1]).detach();L=((S[:,:1]-b[:,:1])**2*W).mean()*30+((S[:,2:4]-b[:,2:4])**2*k*W).mean()*60+((S[:,4:5]-bn)**2*k*W).clamp(max=6).mean()*1.2
            dx=G[...,1:]-G[...,:-1];dy=G[...,1:,:]-G[...,:-1,:];ddx=dx[...,1:]-dx[...,:-1];ddy=dy[...,1:,:]-dy[...,:-1,:];c=cell/96
            L=L+stiff*((ddx**2).mean()+(ddy**2).mean()+((dx[...,1:,:]-dx[...,:-1,:])**2).mean())*.0016/c**2+stiff*((dx**2).mean()+(dy**2).mean())*.0002
            op.zero_grad();L.backward();op.step()
            if most:
                with torch.no_grad(): G.clamp_(-most,most)      # a painted side view keeps its outline: nothing in it has to travel far
    d=F.interpolate(G.detach(),(h,w),mode='bicubic',align_corners=True)[0].numpy();return np.stack([d[0],d[1]],2)
