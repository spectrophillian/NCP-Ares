# draw.py [seeds=1,2] [out=draw] [ids ...]   draws the cast through the local ComfyUI server
import sys,json,time,urllib.request,uuid,os,shutil
from PIL import Image
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import cast
W=os.path.expanduser('~/Projects/ncp-cast-work');API='http://127.0.0.1:8199'
seeds=[1];out='draw';ids=[]
for a in sys.argv[1:]:
    if a.startswith('seeds='): seeds=[int(s) for s in a[6:].split(',')]
    elif a.startswith('out='): out=a[4:]
    else: ids.append(a)
ids=ids or list(cast.CAST);os.makedirs(f'{W}/{out}',exist_ok=True)
def post(p,d): return json.load(urllib.request.urlopen(urllib.request.Request(API+p,json.dumps(d).encode(),{'Content-Type':'application/json'})))
def ref(r):   # the hero on white, square enough for the model
    n=f'ref_{r}.png';im=Image.open(f'{W}/refs/{r}_f.png').convert('RGBA');b=Image.new('RGBA',im.size,'white');b.alpha_composite(im);b.convert('RGB').resize((896,1344),Image.LANCZOS).save(f'{W}/ComfyUI/input/{n}');return n
def graph(img,text,seed,name):
    return {'1':{'class_type':'UNETLoader','inputs':{'unet_name':'flux-2-klein-4b.safetensors','weight_dtype':'default'}},
    '2':{'class_type':'CLIPLoader','inputs':{'clip_name':'qwen_3_4b.safetensors','type':'flux2','device':'default'}},
    '3':{'class_type':'VAELoader','inputs':{'vae_name':'flux2-vae.safetensors'}},
    '4':{'class_type':'LoadImage','inputs':{'image':img}},
    '5':{'class_type':'VAEEncode','inputs':{'pixels':['4',0],'vae':['3',0]}},
    '6':{'class_type':'CLIPTextEncode','inputs':{'clip':['2',0],'text':text}},
    '7':{'class_type':'ConditioningZeroOut','inputs':{'conditioning':['6',0]}},
    '8':{'class_type':'ReferenceLatent','inputs':{'conditioning':['6',0],'latent':['5',0]}},
    '9':{'class_type':'ReferenceLatent','inputs':{'conditioning':['7',0],'latent':['5',0]}},
    '10':{'class_type':'CFGGuider','inputs':{'model':['1',0],'positive':['8',0],'negative':['9',0],'cfg':1.0}},
    '11':{'class_type':'Flux2Scheduler','inputs':{'steps':6,'width':896,'height':1344}},
    '12':{'class_type':'KSamplerSelect','inputs':{'sampler_name':'euler'}},
    '13':{'class_type':'RandomNoise','inputs':{'noise_seed':seed}},
    '14':{'class_type':'EmptyFlux2LatentImage','inputs':{'width':896,'height':1344,'batch_size':1}},
    '15':{'class_type':'SamplerCustomAdvanced','inputs':{'noise':['13',0],'guider':['10',0],'sampler':['12',0],'sigmas':['11',0],'latent_image':['14',0]}},
    '16':{'class_type':'VAEDecode','inputs':{'samples':['15',0],'vae':['3',0]}},
    '17':{'class_type':'SaveImage','inputs':{'images':['16',0],'filename_prefix':name}}}
jobs=[]
for i in ids:
    r,who=cast.CAST[i];pic=ref(r)   # written once: the server may be reading it already
    for s in seeds: jobs.append((i,s,post('/prompt',{'prompt':graph(pic,cast.HEAD+who+cast.TAIL,s,f'cast_{i}'),'client_id':uuid.uuid4().hex})['prompt_id']))
t0=time.time()
for i,s,p in jobs:
    while True:
        h=json.load(urllib.request.urlopen(f'{API}/history/{p}'))
        if p in h: break
        time.sleep(.5)
    h=h[p]
    if h['status']['status_str']!='success': print('FAILED',i,json.dumps(h['status'])[:600]);continue
    im=[q for o in h['outputs'].values() for q in o.get('images',[])][0];shutil.move(f"{W}/ComfyUI/output/{im['subfolder']}/{im['filename']}",f'{W}/{out}/{i}_{s}.png')
    print(i,s,round(time.time()-t0,1),flush=True)
