extends RefCounted

var plants = table("plants")
var items = table("items")
var weather = table("weather")
var pets = table("pets")
var mutations = table("mutations")
var achievements = table("achievements")
var lawn = table("lawn")
var cultivars=table("cultivars")
var rules = table("rules")
var s = {}
var rng = RandomNumberGenerator.new()


func table(id):
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+id+".json"))

func key(v):
	return "%d,%d"%[v.x,v.y]

func pos(k):
	var a = k.split(",")
	return Vector2i(int(a[0]),int(a[1]))

func center(i):
	return Vector2i(i%3-1,int(i/3)-1)*6

func block(v):
	if abs(v.x)>8 or abs(v.y)>8 or abs(v.x)==3 or abs(v.y)==3:return -1
	return int((v.x+9)/6)+3*int((v.y+9)/6)

func building(v):
	return block(v)<0 and abs(v.x)<=14 and abs(v.y)<=9 and abs(v.x)+abs(v.y)<=19

func opened(i):
	return i>=0 and (int(s.blocks)&(1<<i))!=0

func inside(v):
	return building(v) or opened(block(v))

func add_block(i):
	if i<0 or i>8 or opened(i):return
	s.blocks=int(s.blocks)|(1<<i)
	s.level+=1
	for y in range(-2,3):
		for x in range(-2,3):
			s.tiles[key(center(i)+Vector2i(x,y))]={"id":0,"r":0}

const MACHINE_OPTIONS={5:"irrigate",6:"harvest",7:"transport",8:"sell",11:"clear"}
const AUTO_KEYS=["irrigate","harvest","clear","auto","buy_seed","transport","sell"]

func restore(data):
	s=data
	# Older islands had only the replant flag. Preserve all existing choices.
	for option in AUTO_KEYS:
		if not s.has(option):s[option]=true
	if not s.has("forecast"):
		s.forecast=predict()
		rng.state=int(s.seed)
		for t in s.tiles.values():
			if t.has("crop") and (t.get("wilt",false) or t.growth>=1):roll_seed(t,int(t.get("rank",0)))
		s.seed=str(rng.state)
	while s.seeds.size()<plants.size():s.seeds.append(0)
	while s.genes.size()<plants.size():s.genes.append(0)
	if not s.has("serial"):
		s.serial=0
		if s.has('caps'):
			s.caps=[rules.slots[0]+maxi(0,s.caps[0]-6),rules.slots[1]+maxi(0,s.caps[1]-12)]
		s.rare={}
		var old_bag=s.bag
		s.bag={}
		for id in old_bag:
			for j in int(old_bag[id]):store_one(normalized(id))
		for t in s.tiles.values():
			if t.has("crop"):
				t.rank=0
				t.mass=standard(int(t.crop),int(t.mask))
	if not s.has("blocks"):restore_map()
	s.caps[1]=maxi(s.bag.size(),s.caps[1])
	for id in inventory(0):s.seen["seed"+id]=true

func restore_map():
	var old=s.tiles
	var fields=0
	for t in old.values():
		if t.id==0:fields+=1
	var count=maxi(1+int(s.level),ceili(fields/25.0))
	s.tiles={}
	s.level=-1
	s.blocks=0
	s.caps=rules.slots.duplicate()
	s.reserve={}
	for i in count:add_block([4,1,3,5,7,0,2,6,8][i])
	var free=[s.tiles.keys(),[]]
	for y in range(-9,10):
		for x in range(-14,15):
			var v=Vector2i(x,y)
			if building(v):free[1].append(key(v))
	for k in old:
		var t=old[k]
		var choices=free[int(t.id!=0)]
		var dest=choices[0]
		for p in choices:
			if pos(k).distance_squared_to(pos(p))<pos(k).distance_squared_to(pos(dest)):dest=p
		choices.erase(dest)
		s.tiles[dest]=t
	for i in 2:s.caps[i]=maxi(s.caps[i],used(i))

# Mass is stored in tenths of a jin. Freight groups equal attributes until claimed.
func standard(i,mask=0):
	return int(cultivars[i][3])*(3 if mask&1 else 1)

func normalized(id):
	var a=id.split(":")
	if a.size()>=4:return id
	return id+":%d:0"%standard(int(a[0]),int(a[1]))

func product(t):
	return "%d:%d:%d:%d"%[t.crop,t.mask,t.get("mass",standard(int(t.crop),int(t.mask))),t.get("rank",0)]

func store_one(id):
	s.serial+=1
	s.bag[id+":%d"%s.serial]=1

func seed_key(i,rank):
	return str(i) if rank==0 else "%d:%d"%[i,rank]

func grade(id):
	return int(id.get_slice(":",1)) if id.contains(":") else 0

func stock(id):
	return s.rare.get(id,0) if id.contains(":") else s.seeds[int(id)]

func seed_delta(id,n):
	if id.contains(":"):
		s.rare[id]=s.rare.get(id,0)+n
		if s.rare[id]<=0:s.rare.erase(id)
	else:s.seeds[int(id)]+=n
	if n>0:s.seen["seed"+id]=true

func deposit(id):
	s.seen["seed"+id]=true
	if room(0,id)>0:seed_delta(id,1)
	else:s.reserve[id]=s.reserve.get(id,0)+1

func inventory(i):
	if i==1:return s.bag
	var d=s.get("rare",{}).duplicate()
	for j in s.seeds.size():
		if s.seeds[j]>0:d[str(j)]=s.seeds[j]
	return d

func used(i):
	if i==1:return s.bag.size()
	var n=0
	for amount in inventory(i).values():n+=ceili(amount/rules.stack)
	return n

func room(i,id):
	if i==1:return s.caps[1]-s.bag.size()
	var left=int(inventory(i).get(id,0))%int(rules.stack)
	return (s.caps[i]-used(i))*rules.stack+(rules.stack-left if left else 0)

func capacity_price(i):
	return 90+int((s.caps[i]-rules.slots[i])/6)*80

func claim():
	for src in [s.crate,s.cargo]:
		for id in src.keys():
			var n=mini(src[id],room(1,id))
			if n<=0:continue
			for j in n:store_one(normalized(id))
			src[id]-=n
			if src[id]==0:src.erase(id)

func claim_seeds():
	for id in s.reserve.keys():
		var n=mini(s.reserve[id],room(0,id))
		seed_delta(id,n)
		s.reserve[id]-=n
		if s.reserve[id]==0:s.reserve.erase(id)

func stage(t):
	if t.get("wilt",false):return 4
	if t.growth>=1:return 3
	if t.growth>=0.5:return 2
	return 1 if t.growth>=0.2 else 0

func mutation_count(mask):
	return String.num_int64(int(mask),2).count("1")

func crop_grade(mask):
	var n=mutation_count(mask)
	return 3 if n>=5 else (2 if n==4 else (1 if n>=2 else 0))

func forecast_seconds():
	return int(rules.weather_seconds)-int(s.age)%int(rules.weather_seconds)

func predict():
	var future=(int(s.age)+forecast_seconds())%int(rules.day)
	var possible=range(8)
	if future>=rules.day*2/3.0:possible[6]=8
	possible.erase(int(s.weather))
	var weather_rng=RandomNumberGenerator.new()
	weather_rng.state=int(s.seed)
	return possible[weather_rng.randi_range(0,possible.size()-1)]

func shovel(k):
	if not s.tiles.get(k,{}).get("wilt",false):return false
	var t=s.tiles[k]
	if t.has("drop"):
		deposit(seed_key(int(t.crop),int(t.drop)))
	s.tiles[k]={"id":0,"r":0}
	return true

func fresh(legacy_fixture=false):
	rng.randomize()
	s = {"last":int(Time.get_unix_time_from_system()),"seed":str(rng.state),"coins":rules.coins,"age":0,"level":0,
		"tiles":{},"seeds":[10,5,1,0,0,0,0,0,0,0],"genes":[0,0,0,0,0,0,0,0,0,0],"bag":{},"crate":{},"cargo":{},
		"weather":0,"count":0,"earned":0,"order":0,"pets":[-1,-1,-1],"xp":[0,0,0],"seen":{"w0":true},"auto":true}
	if not legacy_fixture:
		s.level=-1
		s.blocks=0
		s.caps=rules.slots.duplicate()
		s.reserve={}
		s.serial=0
		s.rare={}
		add_block(4)
		restore(s)
		return
	for a in rules.objects:
		s.tiles[key(Vector2i(a[0],a[1]))] = {"id":a[2],"r":0}
	for a in rules.start:
		var k = key(Vector2i(a[0],a[1]))
		s.tiles[k] = {"id":0,"r":0}
		plant(k,int(a[2]),false)
		s.tiles[k].growth = [1.0,0.76,0.84,1.0,0.48,0.18][rules.start.find(a)]

	restore(s)

func unlock(i):
	return s.seen.has("c"+str(i)) or (s.count>=plants[i][7])

func plant(k,i,pay=true,rank=0):
	var id=seed_key(i,rank)
	var t = s.tiles.get(k,{})
	if t.is_empty() or i<0 or i>=plants.size() or t.id!=0 or t.has("crop") or (pay and stock(id)<=0): return false
	if pay:seed_delta(id,-1)
	var v=pos(k)
	var bonus=1.0
	if abs(v.x)>=8: bonus=1.6
	elif abs(v.y)>=5: bonus=1.4
	elif abs(v.x)>=7: bonus=1.2
	t.merge({"rank":rank,"mass":standard(i),"zone":bonus,"crop":i,"growth":0.0,"gene":int(s.genes[i]),"mask":0,"left":0,"wet":0},true)
	return true

func water(k):
	var t=s.tiles.get(k,{})
	if not t.has("crop") or stage(t)>=3 or t.wet>=120:return false
	t.wet=120
	return true

func sow_all():
	var ids=inventory(0).keys()
	ids.sort_custom(func(a,b):return grade(a)<grade(b))
	var total=0
	for k in s.tiles:
		if ids.is_empty():break
		var id=ids.back()
		if plant(k,int(id.get_slice(":",0)),true,grade(id)):
			total+=1
			if stock(id)==0:ids.pop_back()
	return total

func machines():
	var ids = {}
	for t in s.tiles.values(): ids[int(t.id)] = true
	return ids


func phase():
	var hour=fmod(s.age,rules.day)/rules.day
	return 0 if hour<0.166666 else (1 if hour<0.666666 else 2)

func chance(j):
	var p=rules.mutation_base[j]
	if s.weather==rules.mutation_weather[j]:p+=.032 if j<10 else .012
	if [9,5,8][phase()]==j:p+=.014
	if s.pets[0]==0:p+=.0009+.0003*s.xp[0]
	return p

func mature(t):
	var rank=int(t.rank)
	var hits=[]
	var rest=[]
	for j in mutations.size():
		if rng.randf()<minf(1,chance(j)*rules.boost[rank]):hits.append(j)
		else:rest.append(j)
	while hits.size()>rules.maximum[rank]:hits.remove_at(rng.randi_range(0,hits.size()-1))
	while hits.size()<rules.minimum[rank]:
		hits.append(rest.pop_at(rng.randi_range(0,rest.size()-1)))
	for j in hits:
		t.mask=int(t.mask)|(1<<j)
		s.seen["m"+str(j)]=true
		s.seen["trait%d_%d"%[t.crop,j]]=true
		s.seen.rare=true
	t.mass=maxi(1,roundi(standard(int(t.crop),int(t.mask))*rng.randf_range(.8,1.25)*(1.2 if int(t.gene)&4 else 1.0)))
	roll_seed(t,rank)

func roll_seed(t,rank):
	t.erase("drop")
	var roll=rng.randf()
	if roll<rules.return_seed[rank]:t.drop=rank
	elif rank<3 and roll<rules.return_seed[rank]+rules.upgrade_seed[rank]:t.drop=rank+1

func harvest(k,automatic=false):
	var t=s.tiles[k]
	if not t.has("crop") or stage(t)!=3:return false
	var i=int(t.crop)
	var id=product(t)
	if not automatic and room(1,id)<1:return false
	if automatic:s.crate[id]=s.crate.get(id,0)+1
	else:store_one(id)

	s.count+=1
	s.seen["c"+str(i)]=true
	t.merge({"growth":0,"wilt":true,"machine":automatic,"mask":0,"wet":0},true)
	return true

func till(k,i):
	shovel(k)
	if not s.auto:return
	if s.seeds[i]>0:plant(k,i)
	elif s.buy_seed and s.coins>=plants[i][3]:
		s.coins-=plants[i][3]
		plant(k,i,false)

func price(id):
	var a = id.split(":")
	var value = plants[int(a[0])][4]
	if a.size()>=4:value*=float(a[2])/standard(int(a[0]))
	var bonus=1.0
	for j in mutations.size():
		if int(a[1])&(1<<j):bonus+=mutations[j][3]-1
	value*=bonus
	return int(value*(1.1+0.02*s.xp[2] if s.pets[2]==0 else 1.0))

func earn(amount):
	s.coins+=amount
	s.earned+=amount

func sell(bag,id,amount=-1):
	var n=bag[id] if amount<0 else mini(amount,bag[id])
	earn(price(id)*n)
	bag[id]-=n
	if bag[id]==0:bag.erase(id)

func transfer(src,dst):
	for id in src: dst[id]=dst.get(id,0)+src[id]
	src.clear()

func order_crop():
	return int(s.order)%mini(6,2+int(s.count/20))

func trade():
	var chosen=[]
	for id in s.bag:
		if id.begins_with(str(order_crop())+":0:"):chosen.append(id)
		if chosen.size()==3:break
	if chosen.size()<3:return false
	for id in chosen:s.bag.erase(id)
	earn(price(str(order_crop())+":0")*5)
	s.order+=1
	return true

func growth_rate():
	var w=weather[int(s.weather)]
	var rate=0.5+w[4]*0.003+w[5]*0.004-abs(w[3]-22)*0.012
	if phase()==2:rate*=0.85
	if s.pets[0]==0:rate*=1.12+s.xp[0]*0.02
	return rate

func seconds_left(t):
	var water=1.3 if (s.irrigate and machines().has(5)) or t.wet>0 or int(s.weather) in [1,5] else 1.0
	var rate=growth_rate()*water*t.get("zone",1.0)*(1.2 if int(t.gene)&8 else 1.0)
	return ceili((1-t.growth)*plants[int(t.crop)][5]/rate)

func advance(seconds):
	rng.state=int(s.seed)
	var ids=machines()
	for machine in MACHINE_OPTIONS:
		if not s[MACHINE_OPTIONS[machine]]:ids.erase(machine)
	var active=[]
	for k in s.tiles:
		if s.tiles[k].has("crop"):active.append(k)
	while seconds>0:
		var step=mini(seconds,5-int(s.age)%5)
		seconds-=step
		s.age+=step
		if int(s.age)%5!=0: continue
		var dt=5
		var pulse=int(s.age)%10==0
		if pulse and int(s.age)%int(rules.weather_seconds)==0:
			s.weather=int(s.forecast)
			rng.randi()
			s.seed=str(rng.state)
			s.forecast=predict()
			s.seen["w"+str(s.weather)]=true
		var rate=growth_rate()
		for k in active:
			var t=s.tiles[k]
			if t.get("wilt",false):
				if pulse and ids.has(11) and t.machine:till(k,int(t.crop))
				continue
			if not t.has("crop"): continue
			if t.growth<1:
				var zone=t.get("zone",1.0)
				var water=1.3 if ids.has(5) or t.wet>0 or int(s.weather) in [1,5] else 1.0
				t.wet=max(0,t.wet-dt)
				t.growth=min(1.0,t.growth+dt*rate*water*zone*(1.2 if int(t.gene)&8 else 1.0)/plants[int(t.crop)][5])
				if t.growth>=1: mature(t)
			if t.growth>=1 and pulse and (ids.has(6) or (s.harvest and s.pets[1]==0 and int(s.age)%maxi(10,60-int(s.xp[1])*10)==0)):
				harvest(k,true)
		if pulse:
			for i in 3:
				if s.pets[i]>0: s.pets[i]=max(0,s.pets[i]-10)
			if s.pets[2]==0 and int(s.age)%60==0: earn(3+s.xp[2])
			if ids.has(8):
				for id in s.cargo.keys(): sell(s.cargo,id)
			if ids.has(7): transfer(s.crate,s.cargo)
	s.seed=str(rng.state)
	for i in 3:
		if s.pets[i]==0:s.seen["p"+str(i)]=true
	var checks=[s.count>0,s.pets[0]==0 or s.pets[1]==0 or s.pets[2]==0,s.seen.has("a2"),s.seen.has("rare"),s.count>=100,s.level>0,s.earned>=10000,true]
	for i in plants.size():
		if not s.seen.has("c"+str(i)): checks[7]=false
	for i in checks.size():
		if checks[i]: s.seen["a"+str(i)]=true

func tick(now):
	var elapsed=maxi(0,now-int(s.last))
	if elapsed>0:
		advance(mini(elapsed,int(rules.offline)))
		s.last=now
	return elapsed
