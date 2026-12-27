# phase.py prep id ... : the plain views and the painter's orders, one character at a time, no server needed -> jobs/<id>.json
# phase.py paint id ... : hands all orders to the running server and waits for the pictures
import sys,os,json;sys.path.insert(0,'scripts')
import views as V
os.makedirs('jobs',exist_ok=True)
if sys.argv[1]=='prep':
    for i in sys.argv[2:]: J=V.paint(i,tuple(os.environ.get('VIEWS','back,left,right').split(',')),front=False);json.dump(J,open(f'jobs/{i}.json','w'));print('prepared',i,len(J),flush=True)
else:
    J=[]
    for i in sys.argv[2:]: J+=[tuple(q) for q in json.load(open(f'jobs/{i}.json'))]
    V.wait(V.send(J))
