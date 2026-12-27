# model.py [seed=N] [out=m3] [res=1536] ids ... : drawing -> 3D model with TRELLIS.2, on this computer
#   out/<id>_hi.glb   dense, coloured per vertex; paint.py and fit.py turn it into the game's model
import sys,json,time,urllib.request,uuid,os,shutil,glob
W=os.path.expanduser('~/Projects/ncp-cast-work');API='http://127.0.0.1:8199'
o=dict(seed='1',faces='12000',tex='2048',out='m3',res='1536');ids=[]
for a in sys.argv[1:]:
    if '=' in a: k,v=a.split('=');o[k]=v
    else: ids.append(a)
pick=json.load(open(f'{W}/pick.json'));os.makedirs(f"{W}/{o['out']}",exist_ok=True)
def post(p,d): return json.load(urllib.request.urlopen(urllib.request.Request(API+p,json.dumps(d).encode(),{'Content-Type':'application/json'})))
def graph(i,s):
    g={};n=lambda k,t,**q:(g.__setitem__(k,{'class_type':t,'inputs':q}),k)[1]
    n('img','LoadImage',image=f'cast_{i}.png');n('bgm','LoadBackgroundRemovalModel',bg_removal_name='birefnet.safetensors')
    n('mask','RemoveBackground',bg_removal_model=['bgm',0],image=['img',0]);n('crop','ImageCropToMask',images=['img',0],masks=['mask',0],width=1024,height=1024,pad_factor=1.1,grow_mask=0,background='#000000')
    n('clip','CLIPVisionLoader',clip_name='dino_v3_vit_l.safetensors');n('c','Trellis2Conditioning',clip_vision_model=['clip',0],image=['crop',0])
    n('unet','UNETLoader',unet_name='trellis_2_bf16.safetensors',weight_dtype='default');n('sv','VAELoader',vae_name='trellis_2_shape_vae_bf16.safetensors');n('tv','VAELoader',vae_name='trellis_2_texture_vae_bf16.safetensors')
    # guidance windows as in the makers' own pipeline
    n('m1a','CFGOverride',model=['unet',0],cfg=1.0,start_percent=0.667,end_percent=1.0);n('m1b','RescaleCFG',model=['m1a',0],multiplier=0.7);n('m1','ModelSamplingSD3',model=['m1b',0],shift=5.0)
    n('m2a','CFGOverride',model=['unet',0],cfg=1.0,start_percent=0.769,end_percent=1.0);n('m2','RescaleCFG',model=['m2a',0],multiplier=0.5)
    ks=lambda k,m,c,l,st,cfg,sch:n(k,'KSampler',model=[m,0],positive=[c,0],negative=[c,1],latent_image=l,seed=s,steps=st,cfg=cfg,sampler_name='euler',scheduler=sch,denoise=1.0)
    n('e','EmptyTrellis2LatentStructure',batch_size=1);ks('k1','m1','c',['e',0],12,7.5,'normal');n('vox','VaeDecodeStructureTrellis2',samples=['k1',0],vae=['sv',0],resolution='32')
    n('s1','Trellis2ShapeStage',positive=['c',0],negative=['c',1],voxel=['vox',0]);ks('k2','m2','s1',['s1',2],20,7.5,'normal')
    n('s2','Trellis2UpsampleStage',positive=['s1',0],negative=['s1',1],shape_latent=['k2',0],vae=['sv',0],target_resolution=int(o['res']));ks('k3','m2','s2',['s2',2],12,7.5,'simple')
    n('t','Trellis2TextureStage',positive=['s2',0],negative=['s2',1],shape_latent=['k3',0]);ks('k4','unet','t',['t',2],12,1.0,'normal')
    n('mesh','VaeDecodeShapeTrellis',samples=['k3',0],vae=['sv',0]);n('col','VaeDecodeTextureTrellis',samples=['k4',0],vae=['tv',0],shape_subdivides=['mesh',1])
    n('rm','RemeshMesh',**{'mesh':['mesh',0],'resolution':768,'sign_mode':'solid','sign_mode.fill':20.0,'sign_mode.qef':False,'band':1.0,'project_back':0.0,'fix_poles':False,'smooth_iters':2,'drop_small_components':0.01,'precluster_max_verts':20000000})
    n('dh','DecimateMesh',mesh=['rm',0],target_face_count=800000,placement_mode='midpoint');n('nh','MeshSmoothNormals',mesh=['dh',0],crease_angle=180.0);n('ph','PaintMesh',mesh=['nh',0],voxel_colors=['col',0]);n('sh','SaveGLB',mesh=['ph',0],filename_prefix=f'cast3d/{i}_{s}_hi')
    return g
s=int(o['seed']);jobs=[]
for i in ids:
    shutil.copy(f'{W}/draw/{i}_{pick.get(i,1)}.png',f'{W}/ComfyUI/input/cast_{i}.png')
    for f in glob.glob(f'{W}/ComfyUI/output/cast3d/{i}_{s}_*.glb'): os.remove(f)
    jobs.append((i,post('/prompt',{'prompt':graph(i,s),'client_id':uuid.uuid4().hex})['prompt_id']))
t0=time.time()
for i,p in jobs:
    while True:
        h=json.load(urllib.request.urlopen(f'{API}/history/{p}'))
        if p in h: break
        time.sleep(.5)
    h=h[p]
    if h['status']['status_str']!='success': print('FAILED',i,json.dumps([m for m in h['status']['messages'] if m[0]=='execution_error'])[:900],flush=True);continue
    for k in('hi',):
        f=sorted(glob.glob(f'{W}/ComfyUI/output/cast3d/{i}_{s}_{k}*.glb'))[-1];shutil.move(f,f"{W}/{o['out']}/{i}{'_hi' if k=='hi' else ''}.glb")
    print(i,s,round(time.time()-t0,1),flush=True)
