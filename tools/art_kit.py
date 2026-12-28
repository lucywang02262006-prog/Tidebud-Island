"""Build a drawing kit from the actual sprite dimensions. No changes to game art."""
import json, shutil, zipfile
from pathlib import Path
from PIL import Image, ImageDraw

root=Path('drawing-kit')
def table(n):
    return json.loads(Path('game/data',n+'.json').read_text(encoding='utf8'))
def group(n):
    path=root/n
    path.mkdir(parents=True,exist_ok=True)
    return path
blank,ref,guide=map(group,['blank','reference','guides'])
names={'home':'农舍','icon':'应用图标（需替换工程原图后重新导出）','boat':'帆船','dock':'码头','bag':'背包','can':'水壶，壶嘴朝左','coin':'金币','meadow':'野花草甸','flowers':'花簇','rock':'礁石','tile0_wet':'湿润农田（选画，默认用干田着色）'}
for i,n in enumerate(['果树','开花树','秋树']):names['tree%d'%i]=n
for i,n in enumerate(['普通草地']*5+['芦苇滩','露草地','琥珀岸']):names['grass%d'%i]=n
for kind,prefix in [('items','tile'),('pets','pet')]:
    for i,row in enumerate(table(kind)):names[prefix+str(i)]=row[0]
plants=table('plants')
for i,row in enumerate(plants):
    for j,stage in enumerate(['种子','发芽','生长','开花','成熟']):names['c%d_%d'%(i,j)]=row[0]+' · '+stage
sizes={}
for f in Path('game/art').glob('*.png'):
    with Image.open(f) as im:sizes[f.stem]=im.size
    shutil.copyfile(f,ref/f.name)
sizes['tile0_wet']=(32,32)
rules=table('rules')
trees={(-4,-2),(4,-1),(5,2),(-5,1),(3,-3)}
start={(x,y) for x,y,i in rules['start']}
items={(x,y) for x,y,i in rules['objects']}
for level,(a,b) in enumerate(rules['bounds']):
    n='island%d'%level
    names[n]='第 %d 阶段整岛底图（选画） · %d×%d 格'%(level,2*a+1,2*b+1)
    ox,oy=max(360,a*32+64),max(260,b*32+72)
    sizes[n]=(2*ox,2*oy)
    im=Image.new('RGBA',sizes[n])
    d=ImageDraw.Draw(im)
    for y in range(-b,b+1):
        for x in range(-a,a+1):
            if abs(x)+abs(y)>a+b-2 or (abs(x)<=1 and y<-4):continue
            px,py=ox+x*32,oy+y*32
            c='#ace087' if (x+y)%2 else '#a0d579'
            if abs(x)<=1 and y<=-2:c='#efbb72'
            if (x,y) in trees:c='#44866b'
            if (x,y) in start:c='#bb774f'
            if (x,y) in items:c='#93cfe3'
            d.rectangle((px-16,py-16,px+15,py+15),c,'#315544')
    d.rectangle((ox-56,oy-146,ox+55,oy-47),outline='#a13921',width=2)
    d.line((ox-5,oy,ox+5,oy),'white',1)
    d.line((ox,oy-5,ox,oy+5),'white',1)
    im.save(guide/(n+'_grid.png'))
assert sizes.keys()==names.keys(),sizes.keys()^names.keys()
lines=['# 全部贴图对照表','','| PNG 文件 | 原始尺寸 px | 用途 |','|---|---|---|']
for n,label in names.items():
    w,h=sizes[n]
    lines.append('| '+n+'.png | %d × %d | '%(w,h)+label+' |')
    target=blank/(n+'.png')
    if not target.exists():Image.new('RGBA',(w,h)).save(target)
(root/'贴图清单.md').write_text('\n'.join(lines),encoding='utf8')
Path('dist/art-kits').mkdir(parents=True,exist_ok=True)
with zipfile.ZipFile('dist/art-kits/Tidebud-Drawing-Kit.zip','w',zipfile.ZIP_DEFLATED) as z:
    for f in root.rglob('*'):
        if f.is_file():z.write(f,f.relative_to(root))
print(len(names),'templates')


