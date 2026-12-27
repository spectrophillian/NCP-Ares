# views.py ids ... : back and side views of a model, painted by the drawing model after the approved front -> views/<id>_{back,left,right}.png + the plain renders beside them
import sys,json,time,urllib.request,uuid,shutil;sys.path.insert(0,'scripts')
from geo import *
import cv2,build as B
API='http://127.0.0.1:8199';YAW={'back':np.pi,'left':-np.pi/2,'right':np.pi/2}
def post(p,d): return json.load(urllib.request.urlopen(urllib.request.Request(API+p,json.dumps(d).encode(),{'Content-Type':'application/json'})))
def camera(x,v,name,shape=(1344,896)):   # the drawing's eye walked round the figure, standing level
    c=x.copy();c[5]=YAW[name];c[4]=0.;c[1]=min(max(x[1],.2),.35);a,_=project(v,c);c[2]+=shape[1]/2-(a[:,0].min()+a[:,0].max())/2;c[3]+=shape[0]/2-(a[:,1].min()+a[:,1].max())/2;return c
def render(v,n,c,x,shape=(1344,896)):
    C,D,*_=splat(v,n,c,x,shape);R=cv2.morphologyEx((D>-5).astype(np.uint8),cv2.MORPH_CLOSE,np.ones((5,5)))>0;C=np.where((D>-5)[...,None],C,cv2.medianBlur(C.astype(np.float32),5));return C,D,R
def graph(a,b,text,seed,name,shape=(1344,896)):
    g={'1':('UNETLoader',dict(unet_name='flux-2-klein-4b.safetensors',weight_dtype='default')),'2':('CLIPLoader',dict(clip_name='qwen_3_4b.safetensors',type='flux2',device='default')),'3':('VAELoader',dict(vae_name='flux2-vae.safetensors')),
    '4':('LoadImage',dict(image=a)),'5':('VAEEncode',dict(pixels=['4',0],vae=['3',0])),'4b':('LoadImage',dict(image=b)),'5b':('VAEEncode',dict(pixels=['4b',0],vae=['3',0])),'6':('CLIPTextEncode',dict(clip=['2',0],text=text)),'7':('ConditioningZeroOut',dict(conditioning=['6',0])),
    '8':('ReferenceLatent',dict(conditioning=['6',0],latent=['5',0])),'8b':('ReferenceLatent',dict(conditioning=['8',0],latent=['5b',0])),'9':('ReferenceLatent',dict(conditioning=['7',0],latent=['5',0])),'9b':('ReferenceLatent',dict(conditioning=['9',0],latent=['5b',0])),
    '10':('CFGGuider',dict(model=['1',0],positive=['8b',0],negative=['9b',0],cfg=1.0)),'11':('Flux2Scheduler',dict(steps=6,width=shape[1],height=shape[0])),'12':('KSamplerSelect',dict(sampler_name='euler')),'13':('RandomNoise',dict(noise_seed=seed)),'14':('EmptyFlux2LatentImage',dict(width=shape[1],height=shape[0],batch_size=1)),
    '15':('SamplerCustomAdvanced',dict(noise=['13',0],guider=['10',0],sampler=['12',0],sigmas=['11',0],latent_image=['14',0])),'16':('VAEDecode',dict(samples=['15',0],vae=['3',0])),'17':('SaveImage',dict(images=['16',0],filename_prefix=name))}
    return {k:{'class_type':t,'inputs':q} for k,(t,q) in g.items()}
SAY={'back':'seen exactly from behind','left':'seen exactly from its left side','right':'seen exactly from its right side'}
WHO='';EXTRA={**{('demon',k):'His head is bare: black hair, a small cloth-tied topknot. No helmet, no horns, no crown, no metal on the head. The skin of his face is clean, plain, evenly pale and gaunt, without any paint, blood, marks or mask. ' for k in('back','left','right')},('veiled','back'):"From behind only his long plain black cape is seen: it hangs from the shoulders to below the knees in long straight folds and covers the whole back, the belt and the sash. No collar, no lapels, no sash, no opening can be seen, and black cloth covers the back of his neck. "}
def text(n,who): return f"Image 1 is a rough unfinished 3D model of a character {SAY[n]}. Image 2 is the finished front view of the same character: {who} {EXTRA.get((WHO,n),'')}Repaint image 1 into the finished view {SAY[n]}: the same clothes, hair, colours, materials, borders, embroidery and fine cloth detail as image 2, with natural folds and soft even light. Keep exactly the outline, pose, size and position of everything in image 1, hands and shoes too. "+("This is the back of the clothes: closed high at the nape, no V-neck, no lapels, no buckle and no knot of the sash. The back of the head shows only hair or headgear, no face. " if n=='back' else "")+"Plain pure white background, realistic high-quality 3D game character render, no text, no shadow on the ground."
FOX={'fox':"a spirit fox: lean wild fox with thick silver-white fur, soft grey legs, black-tipped ears, amber eyes, one big bushy tail with a pale blue tip, thin pale blue spirit markings",'frostfox':"a rime fox: heavy-shouldered winter fox with long shaggy ice-white and pale blue fur, small icicles in the mane, cold blue eyes, one huge bushy frosted tail",'foxqueen':"the nine-tailed fox matriarch: big old fox with long cream-gold fur, russet legs and ears, a red flame mark on the forehead, a red cord with a bronze bell, and nine bushy tails fanned out behind it, each tipped with orange foxfire"}
def foxtext(n,who): return f"Image 1 is a rough unfinished 3D model of an animal {dict(back='seen exactly from its other side, facing right',right='seen exactly from the front, head towards us',left='seen exactly from behind, tail towards us')[n]}. Image 2 is the finished side view of the same animal: {who}. Repaint image 1 into the finished view: the same fur, colours, markings and light, natural fox anatomy, realistic fur detail. Keep exactly the outline, pose, size and place of image 1. Plain pure white background, no shadow, no text."
def paint(i,names=('back',),seed=1,front=True,colour=None):
    global WHO;WHO=i
    import cast
    v,n,c,x,f=colour if colour else plain(i);full=filled(v,n,c,f,x[0]);os.makedirs('views',exist_ok=True);jobs=[];shutil.copy(f'draw/{i}_{B.pick.get(i,1)}.png',f'ComfyUI/input/front_{i}.png')
    for k in names:
        H=(896,1152) if i in FOX else (1344,896);q=camera(x,v,k,H);C,D,R=render(*full,q,H);S=R[...,None];Image.fromarray((np.clip(C*S+(1-S),0,1)*255).astype(np.uint8)).save(f'views/{i}_{k}_raw.png');shutil.copy(f'views/{i}_{k}_raw.png',f'ComfyUI/input/raw_{i}_{k}.png')
        d={'prompt':graph(f'raw_{i}_{k}.png',f'front_{i}.png',foxtext(k,FOX[i]) if i in FOX else text(k,cast.CAST[i][1]+'.'),seed,f'view_{i}_{k}',H),'client_id':uuid.uuid4().hex}
        if True:      # these without the front drawing beside them, or the painter copies belt knots and faces onto the back
            import solo;d['prompt']=solo.graph(i,k)
        if front: d['front']=True
        jobs.append((i,k,d))
    return jobs
def wait(jobs):
    for i,k,p in jobs:
        while True:
            h=json.load(urllib.request.urlopen(f'{API}/history/{p}'))
            if p in h: break
            time.sleep(.5)
        h=h[p]
        if h['status']['status_str']!='success': print('FAILED',i,k,str(h['status'])[:500]);continue
        im=[q for o in h['outputs'].values() for q in o.get('images',[])][0];alone=True;os.makedirs('views_solo',exist_ok=True);shutil.move(f"ComfyUI/output/{im['subfolder']}/{im['filename']}",('views_solo' if alone else 'views')+f'/{i}_{k}.png')
        if alone: import solo;solo.match(i,k)
        print(i,k,flush=True)
def plain(i):   # dense model with its colours brought to the drawing's palette
    g=dense(i);v,f=g['v'],g['f'];n=normals(v,f);c=B.srgb(g['c']).astype(np.float32);M=B.adjacency(f,len(v));c=M@(M@c);im=Image.open(f'draw/{i}_{B.pick.get(i,1)}.png').convert('RGB');m=mask_of(im);A=np.asarray(im).astype(np.float32)/255
    x,iou,_=fit_camera(v,m);C,D,R=render(*filled(v,n,c,f,x[0]),x,m.shape);FL=B.warp.fit(A,m,C,R).astype(np.float32);m=B.holes(i,A,m);u,z=project(v,x);cp,sp=np.cos(x[4]),np.sin(x[4]);cy,sy=np.cos(x[5]),np.sin(x[5]);face=n[:,1]*sp+(-n[:,0]*sy+n[:,2]*cy)*cp
    mp=lambda a,q:np.concatenate([cv2.remap(a.astype(np.float32),q[e:e+30000,0].astype(np.float32).reshape(-1,1),q[e:e+30000,1].astype(np.float32).reshape(-1,1),1,borderMode=cv2.BORDER_REPLICATE).reshape(len(q[e:e+30000]),-1) for e in range(0,len(q),30000)])
    near=mp(cv2.dilate(np.where(D>-5,D,-9),np.ones((3,3))),u)[:,0];qu=u+mp(FL,u);wd=(z>near-.014)*B.ss(.2,.5,face)*mp(cv2.GaussianBlur(cv2.erode(m.astype(np.uint8),np.ones((5,5))).astype(np.float32),(0,0),1.2),qu)[:,0];dr=B.lab(mp(A,qu));wd,dr=B.facing(i,filled(v,n,c,f,x[0]),A,m,v,n,wd,dr,lambda a,q,it=1:mp(a,q),m.shape);vox=B.lab(c);q=v.copy()
    cav=[]
    for it in(6,34):
        for _ in range(it): q=M@q
        cav.append(((q-v)*n).sum(1))
    cav=np.stack(cav,1);cav=np.clip(cav/(cav.std(0)+1e-9),-3,3);side,_=B.tint(vox,dr,wd,v,np.concatenate([cav,n[:,1:2]],1),v);return v,n,np.clip(B.unlab(dr*wd[:,None]+side*(1-wd[:,None])),0,1).astype(np.float32),x,f
def send(jobs): return [(i,k,post('/prompt',d)['prompt_id']) for i,k,d in reversed(jobs)] if jobs and jobs[0][2].get('front') else [(i,k,post('/prompt',d)['prompt_id']) for i,k,d in jobs]
def prep(i):
    try: return paint(i,('back','left','right'))
    except Exception as e: print('PREPFAIL',i,repr(e),flush=True);return []
if __name__=='__main__':      # prepared side by side, then painted in one go so that the drawing model is loaded once
    from multiprocessing import get_context
    import fcntl;L=open('heavy.lock','a');fcntl.flock(L,fcntl.LOCK_EX)      # one heavy job at a time on this machine
    with get_context('spawn').Pool(min(3,len(sys.argv)-1)) as P: J=sum(P.map(prep,sys.argv[1:],chunksize=1),[])
    fcntl.flock(L,fcntl.LOCK_UN);wait(send(J))
