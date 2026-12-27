# eyepair.py : Old Hu's drawing has one grey-green and one amber eye with a slanted glint; the amber one becomes the mirror of the good one (first drawing: draw_first/beast_master.png)
import numpy as np,cv2
from PIL import Image
a=np.asarray(Image.open('draw_first/beast_master.png').convert('RGB')).astype(np.float32);H,W=a.shape[:2]
g=(431.9,176.4);b=(478.5,176.6)                       # middle of the good iris, of the other
yy,xx=np.mgrid[0:H,0:W].astype(np.float32);s=cv2.remap(a,g[0]-(xx-b[0]),g[1]+(yy-b[1]),cv2.INTER_CUBIC)
r=np.hypot((xx-b[0]+.3)/8.0,(yy-b[1])/4.2);w=np.clip((1.05-r)/.4,0,1);w=(w*w*(3-2*w))[...,None]
o=a*(1-w)+np.clip(s*.93,0,255)*w;Image.fromarray(np.clip(o+.5,0,255).astype(np.uint8)).save('draw/beast_master_2.png')
box=(415,155,497,198);z=12;q=[Image.fromarray(np.clip(k,0,255).astype(np.uint8)).crop(box).resize(((box[2]-box[0])*z,(box[3]-box[1])*z),3) for k in(a,o)];p=Image.new('RGB',(q[0].width*2,q[0].height));p.paste(q[0],(0,0));p.paste(q[1],(q[0].width,0));p.save('shots/eyepair.png')
