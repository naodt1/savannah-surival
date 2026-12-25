import sys
from PIL import Image
out,cols,w=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); ims=[Image.open(f).convert('RGB') for f in sys.argv[4:]]
ims=[i.resize((w,int(w*i.height/i.width))) for i in ims]; rows=[ims[k:k+cols] for k in range(0,len(ims),cols)]
W=Image.new('RGB',(w*cols,sum(max(i.height for i in r) for r in rows))); y=0
for r in rows:
    for j,i in enumerate(r): W.paste(i,(j*w,y))
    y+=max(i.height for i in r)
W.save(out)
