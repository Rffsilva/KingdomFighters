# One picture of two screenshots side by side, labelled "Old game" and "New client": python3 pair.py out.png old.png new.png
import sys
from PIL import Image, ImageDraw, ImageFont
out,a,b=sys.argv[1:4]
W=800
f=ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",22)
ims=[Image.open(x).convert("RGB") for x in (a,b)]
ims=[i.resize((W,int(i.height*W/i.width))) for i in ims]
H=max(i.height for i in ims)
s=Image.new("RGB",(W*2+12,H+40),(20,16,24)); d=ImageDraw.Draw(s)
for k,(im,l) in enumerate(zip(ims,("Old game","New client"))):
    s.paste(im,(k*(W+12),40)); d.text((k*(W+12)+8,8),l,font=f,fill=(232,184,74))
s.save(out)
