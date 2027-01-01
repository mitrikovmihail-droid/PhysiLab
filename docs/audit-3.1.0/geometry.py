from pathlib import Path
from PIL import Image
root=Path(__file__).parent
with (root/'MOTION.tsv').open('w') as fp:
 print('t','център_px','еталон_px','отклонение_px',sep='\t',file=fp)
 for t in (0.,.5,1.,1.5,2.):
  im=Image.open(root/f'frames/motion{t}.png')
  xs=[x for y in range(165,190) for x in range(400) if im.getpixel((x,y))[3]>100]
  x=(min(xs)+max(xs)+1)/2
  expected=60+30*t*(2-t)
  print(t,x,expected,x-expected,sep='\t',file=fp)
  assert abs(x-expected)<=.5
