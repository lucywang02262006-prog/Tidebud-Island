extends SceneTree
var checks=0
var failed=0
func verify(ok,msg):
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",msg)

func _initialize():
	var db=preload("src/storage.gd").new()
	db.root="res://../.build/test"+str(Time.get_ticks_usec())
	var f=preload("src/farm.gd").new()
	f.fresh(true)
	var s=f.s
	s.seed="70417"
	verify(f.harvest("-2,-1"),"ripe")
	verify(not f.harvest("-2,-1"),"no duplicate")
	verify(not f.plant("-2,-1",0) and f.shovel("-2,-1") and f.plant("-2,-1",0),"shovel then plant")
	verify(f.harvest("-2,0") and f.stage(s.tiles["-2,0"])==4,"wilt")
	verify(f.price("0:15")==132,"stacked traits")
	verify(db.write_slot(1,s),"first save")
	s.coins=750
	verify(db.write_slot(1,s),"second save")
	verify(db.write_slot(1,s),"third save")
	verify(db.read_slot(1).get("coins")==750,"load save")
	var file=FileAccess.open(db.path(1),FileAccess.WRITE)
	file.store_string("broken")
	file.close()
	verify(db.read_slot(1).get("coins")==750,"recover")
	verify(db.write_slot(1,s),"replace broken")
	verify(db.read_slot(1).seed==s.seed,"rng")
	for i in [5,6,7,8,11]: s.tiles[str(i)+",3"]={"id":i,"r":0}
	s.pets=[20,40,60]
	var copy=preload("src/farm.gd").new()
	copy.s=s.duplicate(true)
	var start=s.last
	f.tick(start+3600)
	for i in 3600:copy.tick(start+i+1)
	verify(s.coins==copy.s.coins and s.count==copy.s.count and s.seed==copy.s.seed,"offline parity")
	print("first hour ",s.earned," harvests ",s.count)
	verify(s.earned>500 and s.count>50,"production")
	verify(s.pets==[0,0,0],"pets")
	verify(f.tick(start)==0 and s.last==start+3600,"clock rollback")
	var begin=Time.get_ticks_msec()
	f.tick(start+999999)
	verify(s.age==90000,"cap")
	print("24h ms ",Time.get_ticks_msec()-begin," harvests ",s.count," earnings ",s.earned)
	var other=preload("src/farm.gd").new()
	other.fresh(true)
	other.rng.seed=42
	var k="-2,-1"
	var t=other.s.tiles[k]
	for i in range(6,10):verify(other.unlock(i),"special seeds available day one")
	other.advance(300)
	verify(other.s.seeds[6]==0 and other.s.genes[6]==0,"no adjacent seed production")
	for n in 3:other.store_one("0:0:10:0")
	verify(other.trade() and other.s.order==1,"order")
	verify(not other.trade(),"order inventory")
	file=FileAccess.open(db.path(2),FileAccess.WRITE)
	file.store_string(JSON.stringify({"version":999}))
	file.close()
	verify(db.read_slot(2).is_empty() and db.error=="future","future version")
	f.fresh()
	s=f.s
	verify(s.tiles.size()==25 and s.level==0,"first plot")
	for i in 9:f.add_block(i)
	verify(s.level==8 and s.tiles.size()==225,"nine blocks")
	for key in s.tiles:verify(f.opened(f.block(f.pos(key))) and not f.building(f.pos(key)),"reserved beds")
	s.weather=8
	verify(db.write_slot(3,s) and db.read_slot(3).blocks==511,"full map save")
	f.plant("0,0",0)
	t=s.tiles["0,0"]
	for i in 4:
		t.growth=[0,.25,.63,1][i]
		verify(f.stage(t)==i,"stages")
	for n in 30:f.store_one("0:0:10:0")
	verify(not f.harvest("0,0") and t.growth==1,"full no loss")
	s.crate={"0:0":22}
	s.caps[1]+=1
	f.claim()
	verify(s.crate["0:0"]==21 and f.used(1)==31,"partial transfer")
	var p=f.chance(7)
	s.weather=0
	verify(f.chance(7)<p,"moon bonus")
	s.pets[0]=0
	verify(f.chance(7)>f.rules.mutation_base[7],"pet buff")
	f.fresh()
	s=f.s
	s.seed="556677"
	s.weather=5
	f.plant("0,0",0)
	t=s.tiles["0,0"]
	t.growth=0.99
	f.advance(5)
	var roll=s.seed
	var mask=t.mask
	f.advance(60)
	verify(t.growth==1 and s.seed==roll and mask==t.mask,"exactly one mutation roll")
	s.tiles["3,0"]={"id":6,"r":0}
	s.tiles["3,1"]={"id":11,"r":0}
	f.advance(5)
	verify(t.wilt and not s.crate.is_empty(),"machine wilt")
	f.advance(10)
	verify(s.tiles["0,0"].growth==0 and not s.tiles["0,0"].has("wilt"),"replant after till")
	s.tiles["0,0"].growth=1
	f.harvest("0,0")
	f.advance(30)
	verify(s.tiles["0,0"].wilt,"manual still needs shovel")
	f.fresh()
	s=f.s
	s.seeds[0]=200
	verify(f.room(0,"0")==0 and f.room(0,"1")==15,"full with partial stack")
	s.reserve={"6":33}
	f.claim_seeds()
	verify(s.reserve["6"]==33 and s.seeds[6]==0,"reserve held")
	s.caps[0]+=6
	f.claim_seeds()
	verify(s.reserve.is_empty() and s.seeds[6]==33,"reserve claim")
	f.fresh()
	s=f.s
	s.erase("serial")
	s.erase("rare")
	s.bag={"0:0":26,"1:1":6}
	s.caps=[6,12]
	f.restore(s)
	verify(f.used(1)==32 and s.caps[1]==32,"migrate stacks")
	verify(f.price("0:1:30:0")>f.price("0:0:10:0"),"giant sale")
	for r in range(1,4):f.seed_delta(f.seed_key(0,r),1)
	verify(f.sow_all()==19,"batch plant")
	for i in 4:verify(s.tiles.values()[i].rank==3-i,"priority")
	f.advance(1200)
	for tile in s.tiles.values():
		if tile.has("crop"):
			var traits=String.num_int64(int(tile.mask),2).count("1")
			verify(traits>=f.rules.minimum[tile.rank] and traits<=f.rules.maximum[tile.rank],"quality limits")
	verify(db.write_slot(3,s) and db.read_slot(3).bag.size()==32,"instance save")
	f.fresh()
	s=f.s
	s.seed="19971012"
	for period in 12:
		var expected=s.forecast
		f.advance(299)
		verify(f.forecast_seconds()==1 and expected==s.forecast,"forecast stable")
		f.advance(1)
		verify(s.weather==expected,"forecast realized")
	for r in 4:
		var seedling={}
		for n in 250:
			f.roll_seed(seedling,r)
			if seedling.has("drop"):verify(seedling.drop==r or (r<3 and seedling.drop==r+1),"allowed return grade")
	for j in 8:
		verify(f.crop_grade((1<<j)-1)==[0,0,1,1,2,3,3,3][j],"crop grade")
	f.plant("0,0",0)
	t=s.tiles["0,0"]
	t.growth=1
	t.drop=1
	f.harvest("0,0")
	verify(f.stock("0:1")==0,"no seed before clearing")
	f.shovel("0,0")
	verify(f.stock("0:1")==1 and not f.shovel("0,0"),"seed only once")
	f.fresh()
	f.rng.seed=78018
	for r in 4:
		var mutated=0
		var returned=0
		var raised=0
		var total=0
		for n in 10000:
			f.s.age=(n*17)%1800
			f.s.weather=n%9
			var sample={"crop":0,"rank":r,"mask":0,"gene":0}
			f.mature(sample)
			if sample.mask:mutated+=1
			if sample.get("drop",-1)==r:returned+=1
			if sample.get("drop",-1)==r+1:raised+=1
			total+=f.price(f.product(sample))
		print("rank ",r," mutated / same / higher per 10000 ",mutated," ",returned," ",raised," avg price ",total/10000.)
		verify(absf(returned/10000.-f.rules.return_seed[r])<.02,"return rate")
		verify(absf(raised/10000.-f.rules.upgrade_seed[r])<.006,"upgrade rate")
		if r==0:verify(mutated>900 and mutated<1600,"base mutation range")
	f.store_one("0:32768:10:0")
	verify(db.write_slot(3,f.s) and db.read_slot(3).bag.keys()[0].contains(":32768:"),"jade save")
	f.fresh()
	s=f.s
	s.auto=false
	for key in f.AUTO_KEYS:
		if key!="auto":s.erase(key)
	f.restore(s)
	verify(not s.auto and s.harvest and s.buy_seed,"legacy settings")
	for machine in f.MACHINE_OPTIONS:s.tiles[str(machine)+",3"]={"id":machine,"r":0}
	s.pets[1]=0
	f.plant("0,0",0)
	t=s.tiles["0,0"]
	s.irrigate=false
	var dry=f.seconds_left(t)
	s.irrigate=true
	verify(f.seconds_left(t)<dry,"irrigation forecast")
	s.irrigate=false
	t.growth=1
	s.harvest=false
	s.clear=false
	s.transport=false
	s.sell=false
	t.mask=32775
	var ripe=f.product(t)
	f.advance(86400)
	verify(f.stage(t)==3 and f.product(t)==ripe and not f.shovel("0,0"),"ripe through weather and no watering")
	f.tick(int(s.last)+86400)
	verify(f.stage(t)==3 and f.product(t)==ripe and s.crate.is_empty(),"offline harvester and cat off")
	s.harvest=true
	f.advance(30)
	verify(t.wilt and not s.crate.is_empty() and s.cargo.is_empty(),"clear and transport off")
	s.transport=true
	s.clear=true
	f.advance(30)
	verify(not s.tiles["0,0"].has("crop") and not s.cargo.is_empty(),"sale and replant off")
	s.sell=true
	f.advance(10)
	verify(s.cargo.is_empty() and s.earned>0,"sale resumed")
	s.sell=false
	s.auto=true
	s.buy_seed=false
	s.seeds[0]=0
	var balance=s.coins
	f.plant("0,0",0,false)
	s.tiles["0,0"].growth=1
	f.advance(20)
	verify(s.coins==balance and not s.tiles["0,0"].has("crop"),"no seed spending")
	s.buy_seed=true
	f.plant("0,0",0,false)
	s.tiles["0,0"].growth=1
	f.advance(20)
	verify(s.tiles["0,0"].has("crop") and s.coins==balance-f.plants[0][3],"seed purchase resumed")
	print(checks," checks, ",failed," failed")
	quit(failed)
