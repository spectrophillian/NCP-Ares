# solo.py id[:view] ... : views painted without the front drawing beside them, so that knots, buckles and faces are not copied to where they do not belong
#   -> views_solo/<id>_<view>.png, brought to the colours of the plain model and put in views/ (what was there goes to views_ref/)
import sys,shutil,uuid,os,json,urllib.request,time;sys.path.insert(0,'scripts')
import views as V,cast,cv2,numpy as np
from PIL import Image
from geo import mask_of
PLAIN={'captain':"an old army captain in a long plain dark red wool cloak. The cloak covers the whole back from the shoulders to the shins in long folds, there is no belt, no mirror and no armour on the cloak; bronze shoulder guards, bronze arm guards, an iron helmet with a neck guard and a red plume, brown leather boots",
 'veiled':"a man in a wide dark conical hat with a black veil, wrapped in a long plain black cloak that covers the whole back in long folds, black gloves and boots"}
CAP="an old army officer with a grey beard. His chest, shoulders and long skirt are covered in bronze lamellar armour: rows of small overlapping metal plates, everywhere the picture shows the brown-grey pattern of scales. Deep red sleeves and sash, bronze arm guards, an iron helmet with a neck guard and a short red tassel, a dark red cape only behind his back, red trousers, brown leather boots"
PLAIN.update({('captain','left'):CAP,('captain','right'):CAP,('bandit2','right'):"a stocky bearded mountain bandit in a sleeveless padded grey-brown coat. The shoulder and the whole arm nearest to us are bare skin: no armour, no metal plate, no sleeve on them. A dirty grey head wrap, thick rope and leather belts, baggy patched trousers, straw-wrapped boots"})
CLEAN=('banditking','fangelder','beast_master','beast_f','merchant','farmer_f','worker_m')      # the painter liked to add scars, stubble and sweat
def text(i,k):
    if i in V.FOX: return f"This is a rough unfinished 3D model of an animal {dict(right='seen exactly from the front, the head towards us, both eyes looking at us',left='seen exactly from behind, the tail towards us, no face to be seen',back='seen from its right side, facing right')[k]}. Repaint it into a finished, realistic, detailed game creature in the same pose on a white ground, evenly lit: {V.FOX[i]}. Keep every shape and outline exactly where it is in the picture. {'Both halves of the face are alike, with two alike open eyes, the same markings left and right. ' if k=='right' else ''}Add strands of fur and clean colours. Nothing new."
    who=PLAIN.get((i,k),PLAIN.get(i,cast.CAST[i][1]));who=who.replace(' and a scar over one eye','').replace('a scarred nose','a straight nose').replace(' and a scar','') if i in CLEAN else who;return f"This is a rough unfinished 3D model of a character {V.SAY[k]}. Repaint it into a finished, realistic, detailed game character {V.SAY[k]}, on a white ground, evenly lit. For the materials: {who}. Keep every shape, outline, colour and part exactly where it is in the picture. Add only what is missing: weave and folds of the cloth, seams, strands of hair, grain of leather and metal. The clothes are as clean as in the picture. {'The skin of face, neck and arms is smooth, clean, dry and even, exactly as in the picture: no scars, no wounds, no blood, no dirt, no sweat, no stubble where the picture shows bare skin. ' if i in CLEAN else ''}{'We see the back only: the belt or sash runs plainly round the waist, with no knot, no buckle and no hanging ends, and there is no collar opening, no face and nothing new. Things from the list that are worn in front cannot be seen from here: leave them out.' if k=='back' else 'Nothing new.'}"
ICY=('frost','icewraith')      # pale all over: here the light and dark come from the model as well
def match(i,k):   # soft colours from the plain model, detail from the painter
    a=np.asarray(Image.open(f'views_solo/{i}_{k}.png').convert('RGB'));r=np.asarray(Image.open(f'views/{i}_{k}_raw.png').convert('RGB'));m=mask_of(Image.fromarray(a))&(r.min(2)<250);L=lambda q:cv2.cvtColor(q.astype(np.float32)/255,cv2.COLOR_RGB2LAB);A,R=L(a),L(r);w=cv2.erode(m.astype(np.uint8),np.ones((5,5))).astype(np.float32);b=lambda q,s:cv2.GaussianBlur(q*w[...,None],(0,0),s)/np.maximum(cv2.GaussianBlur(w,(0,0),s),.02)[...,None]
    d=b(R,14)-b(A,14);o=A.copy();o[...,1:]+=.85*d[...,1:];o[...,0]+=.85*d[...,0] if i in ICY else .5*(np.median(R[...,0][m])-np.median(A[...,0][m]));o=np.where(m[...,None],cv2.cvtColor(o,cv2.COLOR_LAB2RGB)*255,a);o=np.where((~m[...,None])&(a.min(2)[...,None]>235),255,o)
    if os.path.exists(f'views/{i}_{k}.png') and not os.path.exists(f'views_ref/{i}_{k}.png'): shutil.copy(f'views/{i}_{k}.png',f'views_ref/{i}_{k}.png')
    Image.fromarray(np.clip(o,0,255).astype(np.uint8)).save(f'views/{i}_{k}.png')
def graph(i,k):
    g=V.graph(f'raw_{i}_{k}.png','',text(i,k),1,f'solo_{i}_{k}',(896,1152) if i in V.FOX else (1344,896))
    for n in('4b','5b','8b','9b'): g.pop(n)
    g['10']['inputs'].update(positive=['8',0],negative=['9',0]);return g
def go(ids):
    J=[];os.makedirs('views_solo',exist_ok=True)
    for q in ids:
        i,k=(q.split(':')+['back'])[:2];shutil.copy(f'views/{i}_{k}_raw.png',f'ComfyUI/input/raw_{i}_{k}.png');J.append((i,k,V.post('/prompt',{'prompt':graph(i,k),'client_id':uuid.uuid4().hex,'front':True})['prompt_id']))
    for i,k,p in J:
        while True:
            h=json.load(urllib.request.urlopen(f'{V.API}/history/{p}'))
            if p in h: break
            time.sleep(.5)
        h=h[p]
        if h['status']['status_str']!='success': print('FAILED',i,str(h['status'])[:300]);continue
        im=[q for o in h['outputs'].values() for q in o.get('images',[])][0];shutil.move(f"ComfyUI/output/{im['subfolder']}/{im['filename']}",f'views_solo/{i}_{k}.png');match(i,k);print(i,k,flush=True)
if __name__=='__main__':
    if sys.argv[1]=='match': [match(*(q.split(':')+['back'])[:2]) for q in sys.argv[2:]]
    else: go(sys.argv[1:])
