extends SceneTree
var g
var errors=0
func _initialize(): call_deferred("run")

func check(ok,msg):
	if not ok:
		errors+=1
		printerr("FAIL ",msg)
func click_at(p,pressed=true,button=MOUSE_BUTTON_LEFT):
	var e=InputEventMouseButton.new()
	e.button_index=button
	e.pressed=pressed
	e.position=p
	g._input(e)

func motion(p,delta):
	var e=InputEventMouseMotion.new()
	e.position=p
	e.relative=delta
	g._input(e)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.db.root="res://../.build/flow"+str(Time.get_ticks_usec())
	g.action("slots")
	g.action("open/1")
	check(g.f.s.tiles.size()==25,"central block")
	g.action("settings")
	g.action("settings_tab/1")
	await process_frame
	await process_frame
	check(g.ui.automation,"automation page")
	for option in g.f.AUTO_KEYS:g.action("automation/"+option)
	g.open_slot(1)
	for option in g.f.AUTO_KEYS:
		check(not g.f.s[option],"persist "+option)
		g.action("automation/"+option)
	g.action("auto")
	check(not g.f.s.auto,"replant shortcut sync")
	g.action("auto")
	g.map_click(Vector2i(6,6))
	check(g.panel=="unlock","confirm")
	g.action("expand")
	check(g.f.s.tiles.size()==50 and g.f.s.coins==72,"unlock")
	g.map_click(Vector2i(-6,6))
	g.action("expand")
	check(g.f.s.level==1 and g.f.s.coins==72,"insufficient")
	g.action("close")
	g.f.s.coins=500
	g.action("bag")
	g.action("capacity/0")
	g.action("capacity/1")
	g.open_slot(1)
	check(g.f.s.caps[0]==18 and g.f.s.caps[1]==36 and g.f.s.tiles.size()==50,"persist")
	g.action("place/1")
	g.map_click(Vector2i.ZERO)
	g.map_click(Vector2i(-6,-6))
	check(g.f.s.tiles.size()==50,"protected")
	g.action("tool/farm")
	g.f.fresh(true)
	var s=g.f.s
	s.coins=120
	check(g.slot==1,"slot")
	g.map_click(Vector2i(-2,-1))
	check(g.panel=="plant" and s.count==0,"inspect")
	g.action("care/pick")
	check(s.count==1 and not g.world.actions.is_empty(),"harvest animation")
	g.map_click(Vector2i(-2,-1))
	check(g.panel=="plant" and s.tiles["-2,-1"].wilt,"wilt blocks")
	g.world.actions.clear()
	g.action("care/clear")
	check(g.world.actions.is_empty(),"instant clear")
	var supply=s.seeds[0]
	g.action("tool/farm")
	g.map_click(Vector2i(-2,-1))
	check(s.seeds[0]==supply and g.panel=="","empty plot ignored")
	g.action("bag")
	g.action("use/4")
	check(g.panel=="bag" and g.mode=="farm","empty stock")
	g.action("use/0")
	check(g.mode=="sow" and s.seeds[0]==supply,"select from bag")
	g.map_click(Vector2i(-2,-1))
	check(s.seeds[0]==supply-1 and g.mode=="sow","keep seeds")
	g.map_click(Vector2i(2,1))
	check(s.seeds[0]==supply-2 and g.mode=="sow","repeat sow")
	var esc=InputEventKey.new()
	esc.pressed=true
	esc.keycode=KEY_ESCAPE
	g._input(esc)
	check(g.panel=="bag","esc to seeds")
	g.action("close")
	g.map_click(Vector2i(-2,-1))
	check(s.tiles["-2,-1"].wet==0,"no automatic water")
	g.action("care/water")
	check(s.tiles["-2,-1"].wet==120 and g.world.actions.is_empty(),"instant water")
	g.action("batch/water")
	check(g.world.actions.is_empty(),"instant batch water")
	check(s.tiles["-2,-1"].wet==120 and s.tiles["-1,0"].wet==120,"watering can")
	g.map_click(Vector2i(-2,0))
	check(s.count==1,"no harvest with can")
	g.action("close")
	g.action("produce")
	g.action("sell/"+s.bag.keys()[0])
	check(s.coins==132,"sell")
	g.action("shop")
	g.action("buy/1")
	check(g.panel=="quantity" and s.seeds[1]==5,"preview")
	g.action("confirm_buy")
	check(s.seeds[1]==6 and g.seed_id==-1 and g.mode=="farm","shop")
	g.action("place/1")
	g.map_click(Vector2i(9,1))
	g.action("tool/move")
	g.map_click(Vector2i(9,1))
	g.map_click(Vector2i(10,1))
	g.action("tool/rotate")
	g.map_click(Vector2i(10,1))
	check(s.tiles["10,1"].r==1,"move and rotate")
	g.action("tool/remove")
	g.map_click(Vector2i(10,1))
	check(not s.tiles.has("10,1"),"remove")
	g.action("pet/0")
	check(s.pets[0]==30,"hatch")
	s.last-=120
	g.save()
	g.open_slot(1)
	check(g.panel=="report" and g.f.s.pets[0]==0,"reload")
	for loc in 3:
		g.conf.lang=loc
		for panel in ["","pet","shop","produce","book","ach","build","settings","bag","pause","report","slots","title"]:
			g.panel="pets" if panel=="pet" else panel
			await process_frame
			await process_frame
	var before=g.f.s.count
	var ready_count=0
	for crop in g.f.s.tiles.values():
		if crop.get("growth",0)>=1:ready_count+=1
	g.action("gather")
	check(g.f.s.count==before+ready_count,"one click harvest")
	g.action("gather")
	check(g.f.s.count==before+ready_count,"no duplicate harvest")
	g.world.actions.clear()
	g.action("batch/clear")
	check(g.world.actions.is_empty(),"instant batch clear")
	for tile in g.f.s.tiles.values():check(not tile.get("wilt",false),"batch clear")
	g.f.fresh()
	g.f.seed_delta("1:3",2)
	g.save()
	g.open_slot(1)
	check(g.f.stock("1:3")==2,"red seeds persist")
	g.action("bag")
	g.action("use/1:3")
	g.map_click(Vector2i.ZERO)
	g._input(esc)
	g.action("close")
	g.map_click(Vector2i.ZERO)
	g.action("care/move")
	g.map_click(Vector2i(0,1))
	check(g.f.s.tiles["0,1"].rank==3 and not g.f.s.tiles["0,0"].has("crop"),"move red")
	g.action("batch/sow")
	check(g.f.stock("1:3")==0,"plant remaining rare")
	g.action("book")
	var seen_before=g.f.s.seen.duplicate(true)
	for bit in [1,2,4,8]:g.action("preview/"+str(bit))
	check(g.ui.preview==278 and g.f.s.seen==seen_before,"journal combination preview")
	g.action("preview/1")
	check(g.ui.preview==276,"remove gold")
	g.action("preview/-1")
	check(g.ui.preview==0,"reset preview")
	g.action("tab/4")
	await process_frame
	await process_frame
	g.action("next")
	await process_frame
	await process_frame
	for i in 10:
		for stage in 5:check(g.world.tex("c%d_%d"%[i,stage])!=null,"stage art")
	var world=g.world
	for y in range(-9,10):
		for x in range(-14,15):
			var v=Vector2i(x,y)
			check(world.unproject(world.project(v))==v,"isometric cell")
			check(world.unproject(world.project(v)+Vector2(8,6))==v,"inside diamond")
			for step in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
				var start=world.project(v)
				var end=world.project(v+step)
				check(world.target(start.lerp(end,0.49),"sow")==v,"near diamond edge")
				check(world.target(start.lerp(end,0.51),"build")==v+step,"across diamond edge")
			if g.f.block(v)>=0 or g.f.building(v):
				var p=world.project(v)
				check(p.y+world.HALF.y<620 and not world.BOAT.has_point(p),"clear of toolbar and boat")
	g.action("close")
	g.zoom=2
	g.pan=Vector2(-635,-409)
	g.reframe()
	await process_frame
	await process_frame
	click_at(Vector2(635,409))
	motion(Vector2(695,440),Vector2(60,31))
	click_at(Vector2(695,440),false)
	check(g.pan==Vector2(-575,-378) and g.panel=="","left drag suppresses tile")
	g.action("shop")
	g.action("buy/0")
	click_at(Vector2(433,358))
	motion(Vector2(847,358),Vector2(414,0))
	click_at(Vector2(847,358),false)
	check(g.quantity==g.limit() and not g.sliding,"purchase slider")
	g.f.s.caps[0]=60
	g.action("bag")
	await process_frame
	await process_frame
	click_at(Vector2(440,365),true,MOUSE_BUTTON_WHEEL_DOWN)
	check(g.ui.page==1 and g.zoom==2,"bag wheel")
	click_at(Vector2(440,365),true,MOUSE_BUTTON_WHEEL_UP)
	check(g.ui.page==0,"previous page")
	g.f.seed_delta("1:3",1)
	await process_frame
	await process_frame
	click_at(Vector2(246,238))
	click_at(Vector2(246,238),false)
	check(g.mode=="sow" and g.seed_rank==3,"seed click")
	g._input(esc)
	g.f.store_one("0:0:10:0")
	g.f.store_one("0:3:10:0")
	g.f.store_one("0:32774:10:0")
	g.action("produce")
	g.action("sort/1")
	g.action("filter/1")
	await process_frame
	await process_frame
	check(g.ui.selection.begins_with("0:32774:"),"three mutations before two in same grade")
	g.action("review")
	g.action("all")
	check(g.f.s.bag.size()==1 and g.f.s.bag.keys()[0].begins_with("0:0:"),"filtered sale")
	g.f.fresh()
	for i in range(6,10):
		g.f.s.coins=800
		g.action("shop")
		g.action("buy/"+str(i))
		check(g.panel=="quantity","direct seed purchase")
		g.action("confirm_buy")
		check(g.f.s.seeds[i]==1 and g.f.s.coins==800-g.f.plants[i][3] and g.f.s.seen.has("a2"),"seed receipt")
	var test_dir=ProjectSettings.globalize_path("res://").get_base_dir().path_join("../.build/override_test").simplify_path()
	DirAccess.make_dir_recursive_absolute(test_dir)
	g.f.fresh()
	world.art_dir=test_dir
	var paint=Image.create(720,520,false,Image.FORMAT_RGBA8)
	paint.fill(Color.MAGENTA)
	paint.save_png(test_dir+"/island0.png")
	world.atlas.erase("island0")
	world.rebuild()
	check(world.painted and not world.ground.visible,"island override")
	paint.resize(32,32)
	paint.save_png(test_dir+"/tile0_wet.png")
	world.atlas.erase("tile0_wet")
	check(world.tex("tile0_wet")!=null,"wet tile override")
	print("UI flow failures ",errors)
	await g.silence()
	quit(errors)
