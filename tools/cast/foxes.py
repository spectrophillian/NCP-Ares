# foxes.py [seeds=1,2] : the three foxes, drawn from the game's own fox pose
import sys,os
A=sys.argv[1:];sys.argv=['draw.py','out=draw','seeds=','x'][:1]+['__none__']
src=open(os.path.expanduser('~/Projects/ncp-cast-work/scripts/draw.py')).read().replace("896,1344","1152,896").replace("'width':896,'height':1344","'width':1152,'height':896")
import cast
T=". Keep exactly the same side view, the same standing pose with four separate legs clearly visible, the same size and place in the picture, and the same plain pure white background. Realistic high-quality 3D game creature render with rich fur detail, natural fox anatomy, not a cartoon, soft even light. The whole animal including the tail is visible. No text, no ground shadow."
cast.HEAD="Turn this simple fox model into a finished creature for a serious dark wuxia game: ";cast.TAIL=T
cast.CAST={'fox':('fox',"a spirit fox: lean wild fox with thick silver-white fur, soft grey legs, black-tipped ears, sharp amber eyes, one big bushy tail with a faint pale blue glow at the tip, thin pale blue spirit markings on the forehead and shoulders"),
'frostfox':('fox',"a rime fox: larger, heavy-shouldered winter fox with long shaggy ice-white and pale blue fur, small icicles and frost crusted along the back, mane and legs, cold glowing blue eyes, one huge bushy tail that ends in ice crystals"),
'foxqueen':('fox',"the nine-tailed fox matriarch: a big majestic ancient fox with long cream-gold fur, russet legs and ears, a red flame mark on the forehead, wise golden eyes, a necklace of red cord and old bronze bells, and nine long bushy tails spread out behind it like a fan, each tipped with glowing orange foxfire")}
sys.argv=['draw.py','out=draw']+A
exec(compile(src,'draw.py','exec'))
