from PIL import Image,ImageDraw
import random,math
random.seed(73)
r=random.randint
ink='503f42'; brown='935437'; tan='db9155'; cream='fff2c9'; dark='286059'; green='519949'; lime='aeda54'
def start(w=32,h=32):
 global im,d
 im=Image.new('RGBA',(w,h));d=ImageDraw.Draw(im)
def save(n): im.save('game/art/'+str(n)+'.png')
def b(x,y,w,h,c):d.rectangle((x,y,x+w-1,y+h-1),'#'+c)
def o(x,y,w,h,c,t=None):d.ellipse((x-w,y-h,x+w,y+h),'#'+c,'#'+t if t else None)
def l(points,c,w=1):d.line(points,'#'+c,w)
def p(points,c):d.polygon(points,'#'+c)
def wood(x,y,w,h):
 b(x,y,w,h,ink);b(x+1,y+1,w-2,h-2,brown);b(x+1,y+1,w-3,h-4,tan);b(x+1,y+1,w-2,2,'ffd891')
def leaf(x,y,s,c=lime):
 p([(x,y),(x+s*6,y-1),(x+s*9,y-6),(x+s*3,y-6),(x,y-3)],dark)
 l([(x+s,y-2),(x+4*s,y-4),(x+7*s,y-5)],c,2)
def bloom(x,y,c):
 for i,j in [(0,2),(0,-2),(2,0),(-2,0)]:o(x+i,y+j,1,1,c)
 o(x,y,1,1,'ffac39')
for i in range(5):
 start();b(0,0,32,32,['96cc65','9bcf65','92c764','98cb60','95ca69'][i])
 for j in range(18):
  x,y=r(0,31),r(0,31);c=random.choice(['b4da71','89bf5c','81b95b']);b(x,y,r(1,4),1,c)
  if j<3:b(x+1,y-1,1,1,c)
 save('grass'+str(i))
start();o(16,17,15,14,'af602c',ink);o(16,15,14,13,'ffb73b');o(16,15,10,10,'e3862a');o(17,16,9,9,'ffcd47');p([(16,7),(19,13),(24,15),(19,18),(16,24),(13,18),(8,15),(13,13)],cream);save('coin')
start();o(16,27,14,4,'28563f55');leaf(15,29,-1);leaf(16,27,1);bloom(10,18,cream);bloom(22,22,'ff9490');save('flowers')
start();o(15,25,14,5,'34644766');o(14,20,11,8,'797983',ink);o(13,18,9,6,'abb1ac');b(9,14,7,2,'eee1bb');o(24,24,6,4,'8e8991',ink);save('rock')
for a in range(3):
 start(64,80);o(33,70,26,6,'21554455');wood(26,36,12,37);l([(18,50),(30,65),(44,46)],brown,5)
 cs=[['215755','347c51','5ca445','8dc842','c9df56'],['285755','32845f','47a965','73c964','b4e673'],['703f3d','b75136','df7236','ffa53e','ffdb61']][a]
 for x,y,w in [(32,39,27),(14,40,13),(49,40,13),(33,22,20),(21,28,15),(43,27,14),(32,15,14)]:
  for k in range(4):o(x,y-k*2,w-k,w-3-k,cs[k])
  for _ in range(20):
   X,Y=r(-w,w),r(-w,w)
   if X*X+Y*Y<(w-3)**2:o(x+X,y+Y-6,3,2,cs[4 if Y<0 else 2])
 for x,y in [(9,38),(23,27),(38,39),(49,32),(33,15),(18,46)]:
  if a==0:o(x,y,3,4,'f46741',brown);b(x-1,y-2,2,2,cream)
  if a==1:bloom(x,y,cream)
 save('tree'+str(a))
start(112,100);o(56,89,54,10,'34544166');wood(12,43,88,48);b(15,48,82,38,'ffe1a4')
for y in range(54,86,6):b(15,y,81,1,'efbf84')
for x in [15,40,70,94]:wood(x,48,5,42)
wood(77,8,12,26);wood(75,6,16,6)
for i in range(8):
 y=12+i*5;x=20-i*2
 b(x-2,y-2,116-2*x,10,ink);b(x,y,112-2*x,7,'a03832')
 for j in range(x,108-x,9):
  b(j,y,8,5,random.choice(['dc5033','ed6539','cf4734']));b(j,y,7,1,'ff9b56')
for x in [23,76]:
 wood(x,58,16,19);b(x+2,60,12,14,'585365');b(x+3,61,10,11,'ffbe49');b(x+3,61,10,5,'fff297');b(x+7,60,2,14,brown);b(x+2,66,12,2,brown);wood(x-2,76,20,5)
 for j in range(4):bloom(x+j*4,74,'ff8190')
wood(45,57,22,34);b(48,60,16,29,'387975');o(56,67,5,5,cream,ink);b(60,78,3,3,'ffc042')
for h,c in [(0,ink),(3,tan),(6,cream)]:
 p([(28+h,56),(56,23+h),(84-h,56)],c)
l([(27,55),(56,22),(85,55)],ink,7);l([(27,54),(56,21),(85,54)],'ed6736',4)
o(56,43,8,8,brown,ink);o(56,43,6,6,'ffc55c');b(55,36,2,15,brown);b(49,42,15,2,brown)
wood(41,89,30,5);wood(38,94,36,5);save('home')
for i in range(11):
 start()
 if i==0:
  b(0,1,32,31,'894f36');b(1,1,30,28,'be7445')
  for y in [4,12,20]:
   b(3,y,26,5,'985234');b(4,y,24,2,'df985c')
   for _ in range(6):b(r(3,26),y+r(0,4),2,1,'763e35')
 if i==1:
  for x,y in [(1,1),(16,2),(3,17),(18,18)]:
   d.rounded_rectangle((x,y,x+13,y+12),3,'#efc484','#bc8155');b(x+3,y+1,7,1,cream)
 if i==2:
  for y in (14,22):wood(0,y,32,6)
  for x in (3,23):wood(x,8,6,23)
 if i==3:o(15,16,15,14,'49c5c0',tan);o(15,14,13,11,'3597ac');b(7,12,7,2,cream);o(21,20,5,3,green);bloom(21,18,'ff98ba')
 if i==4:leaf(14,29,1);leaf(14,26,-1);bloom(16,17,cream)
 if i>=5:
  wood(3,12,26,18);wood(1,10,30,6)
  if i==5:o(16,8,7,7,'65cae0',ink);b(13,4,4,3,cream)
  if i==6:
   for x,y in [(7,5),(24,5),(7,20),(24,20)]:wood(x-4,y-4,9,9)
   o(16,13,5,5,'ffd368',ink)
  if i==7:
   for x in [7,25]:o(x,26,5,5,brown,ink);o(x,26,2,2,cream)
   for x in [9,16,23]:o(x,9,4,4,'f76639',ink)
  if i==8:
   for x in range(1,31,5):b(x,4,5,9,cream if x%2 else 'e95842')
   o(16,22,5,5,'ffd24f',ink)
  if i==9: o(16,9,8,9,'ffe885',brown);b(7,0,19,4,brown)
  if i==10: o(16,10,9,10,cream,ink);o(18,8,3,3,'87c9a8')
 save('tile'+str(i))
for i,c in enumerate(['ff7537','ff5064','ffca37','9365da','ef779d','6cccf0','fc9952','cb85f7','79f4c0','ffe987']):
 for k in range(5):
  start();o(16,28,11,3,'48293955')
  if k==0:o(16,25,4,3,tan,ink);b(14,24,3,1,cream)
  else:
   b(15,26-4*k,3,k*4,dark)
   for j in range(k):leaf(16,27-j*4,1 if j%2 else -1,lime if j%2 else '80c44d')
   if k==3:bloom(16,12,c);bloom(22,17,cream)
   if k==4:
    if i%3==0:
     p([(7,12),(24,12),(22,21),(15,30),(9,23)],ink);p([(8,12),(23,12),(21,21),(15,28),(10,22)],c);b(10,17,5,2,cream);leaf(16,12,1);leaf(16,12,-1)
    elif i%3==1:
     for x,y in [(11,13),(21,11),(18,20)]:
      o(x,y,6,6,c,ink);b(x-3,y-3,3,2,cream);b(x-2,y-6,5,2,green)
    else:
     for j in range(8):o(round(16+7*math.sin(j*.785)),round(12+7*math.cos(j*.785)),4,4,c,brown)
     o(16,12,5,5,brown,ink);b(14,10,3,2,cream)
  save('c%d_%d'%(i,k))
for i,c in enumerate([cream,'ffb15e','9de5cc']):
 start();o(16,28,14,3,'30554255')
 for x in [9,23]:
  o(x,10,4,9 if i==0 else 5,c,ink);o(x,10,2,6 if i==0 else 3,'ff9185');o(x,26,4,3,c,ink)
 o(16,18,13,10,c,ink);o(16,22,8,5,cream)
 for x in (11,21):b(x,16,2,4,ink);b(x-2,21,4,2,'ff9081')
 b(15,20,3,2,ink);leaf(15,10,1);save('pet'+str(i))
start(64,64);o(31,31,31,31,'296158');im.alpha_composite(Image.open('game/art/pet0.png').resize((60,60),0),(2,2));save('icon')

start(64,48)
o(32,41,30,4,'23537777')
p([(3,28),(60,28),(51,42),(13,42)],ink)
p([(6,30),(57,30),(50,40),(14,40)],brown)
b(7,30,50,3,tan);b(13,36,39,2,'f4ad52')
wood(29,1,4,31)
p([(27,2),(27,26),(5,26)],cream)
p([(34,6),(34,25),(52,25)],'ffdb8c')
b(18,15,10,3,'f86d47');b(34,15,9,3,'f86d47')
p([(32,0),(48,3),(32,6)],'f4513c');save('boat')
start(64,40)
for j in range(8):wood(j*8,3,9,33)
for x in [4,52]:
 for y in [2,31]:
  b(x,y,8,8,brown);o(x+4,y+2,4,3,tan,ink);b(x+2,y+1,4,2,cream)
save('dock')
start()
for x,y in [(15,23),(7,26),(24,27),(14,28)]:
 o(x,y,7,4,'659f40')
 for i in range(5):
  X=x+r(-6,6);Y=y+r(-7,0);b(X,Y,2,4,random.choice([green,'79b443',lime]))
 bloom(x,y-6,random.choice([cream,'ffe067','ff877a']))
save('meadow')


for i,base in enumerate(['d3d579','9bd9a6','dbb37a']):
 start()
 b(0,0,32,32,base)
 for j in range(27):
  x,y=r(0,31),r(0,31)
  b(x,y,r(1,3),1,random.choice(['ffffff33','004a3322']))
 if i==1:bloom(8,8,cream)
 if i==2:
  for j in range(3):b(r(0,28),r(1,30),3,2,'f9da85')
 save('grass'+str(5+i))
im=Image.open('game/art/icon.png')
im.save('.build/icon.ico',sizes=[(16,16),(32,32),(48,48),(64,64)])
