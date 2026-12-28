extends Node2D

var f=preload("farm.gd").new()
var db=preload("storage.gd").new()
var platform=preload("platform.gd").new()
var world=preload("world.gd").new()
var ui=preload("ui.gd").new()
var panel="title"
var slot=0
var slots=[]
var seed_id=-1
var seed_rank=0
var focus_tile=""
var mode="farm"
var build_id=0
var moving=""
var toast=""
var ttl=0.0
var report=[]
var conf={"lang":0,"music":35,"sea":45,"fx":60,"pin":false,"mute":false}
var sounds={}
var small=false
var old_rect=Rect2i()
var old_mode=Window.MODE_WINDOWED
var timer=0.0
var auto_save=0.0
var zoom=1.0
var pan=Vector2.ZERO
var dragging=false
var pointer_down=false
var press_at=Vector2.ZERO
var sliding=false
var purchase=-1
var quantity=1

func limit():
	return mini(f.room(0,str(purchase)),int(f.s.coins/f.plants[purchase][3]))

func slide(x):
	quantity=1+roundi(clampf((x-433.0)/414.0,0,1)*maxi(0,limit()-1))
var shots=0
var pending=-1

var cfg=ConfigFile.new()

func now(): return int(Time.get_unix_time_from_system())
func tr3(a,b,c): return [a,b,c][int(conf.lang)]

func _ready():
	get_tree().auto_accept_quit=false
	get_window().min_size=Vector2i(400,225)
	Engine.max_fps=40
	cfg.load("user://options.cfg")
	for k in conf: conf[k]=cfg.get_value("game",k,conf[k])
	f.fresh()
	f.s.pets[0]=0
	add_child(world)
	world.setup(f)
	world.coast.show_behind_parent=true
	world.ground.show_behind_parent=true
	add_child(ui)
	ui.init(self)
	platform.start()
	for n in ["music","sea","rain","pick","coin","plant","step"]:
		var player=AudioStreamPlayer.new()
		add_child(player)
		sounds[n]=player
		player.stream=load("res://audio/"+n+".wav")
		if n in ["music","sea","rain"]:
			player.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
			player.stream.loop_end=player.stream.get_length()*player.stream.mix_rate
			player.play()
	audio_levels()
	reframe()

func audio_levels():
	for n in sounds:
		var val=conf[n if n in ["music","sea"] else ("sea" if n=="rain" else "fx")]
		if conf.mute or (n=="rain" and int(f.s.weather) not in [1,5]): val=0
		sounds[n].volume_db=linear_to_db(maxf(0.00001,val*0.006))

func reframe():
	var z=zoom if slot else 1.0
	pan=pan.clamp(Vector2(1280,720)*(1-z),Vector2.ZERO)
	world.position=pan if slot else Vector2.ZERO
	world.scale=Vector2.ONE*z

func say(msg):
	toast=msg
	ttl=2.6

func save():
	if slot==0 or shots>0: return true
	if not db.write_slot(slot,f.s):
		say(tr3("存档失败","存檔失敗","Save failed"))
		return false
	return true

func pick_with_fx(k,n):
	if f.s.tiles[k].get("growth",0)<1 or f.room(1,f.product(f.s.tiles[k]))<1:return false
	world.animate_pick(k,n)
	return f.harvest(k)

func open_slot(i):
	world.actions.clear()
	var data=db.read_slot(i)
	if db.error!="":
		say(tr3("存档损坏或版本较新","存檔損壞或版本較新","Damaged or newer save"))
		return
	slot=i
	f.fresh()
	panel=""
	if data.size():
		f.restore(data)
		var coins=f.s.coins
		var count=f.s.count
		var elapsed=f.tick(now())
		if elapsed>=60:
			report=[mini(elapsed,int(f.rules.offline)),f.s.count-count,f.s.coins-coins]
			panel="report"
	mode="farm"
	seed_id=-1
	moving=""
	zoom=1.0
	pan=Vector2.ZERO
	reframe()
	audio_levels()
	save()

func companion():
	small=not small
	var w=get_window()
	if small:
		old_mode=w.mode
		old_rect=Rect2i(w.position,w.size)
		w.mode=Window.MODE_WINDOWED
		w.size=Vector2i(480,270)
		var area=DisplayServer.screen_get_usable_rect(w.current_screen)
		w.position=area.end-w.size-Vector2i(12,12)
		panel=""
	else:
		w.size=old_rect.size
		w.position=old_rect.position
		w.mode=old_mode
	w.always_on_top=small and conf.pin
	Engine.max_fps=12 if small else 40

func fullscreen():
	var w=get_window()
	w.mode=Window.MODE_WINDOWED if w.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func close_panel():
	if panel=="pause": f.s.last=maxi(f.s.last,now())
	panel="" if slot else "title"

func pause_game():
	if small: companion()
	panel="pause"

func quit_game():
	if panel=="pause": f.s.last=maxi(f.s.last,now())
	if save():
		await silence()
		get_tree().quit()

func silence():
	for player in sounds.values():
		player.stop()
		player.stream=null
	await get_tree().create_timer(0.2).timeout

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST: quit_game()

func _process(dt):
	timer+=dt
	ttl-=dt
	auto_save+=dt
	if panel!="pause":
		world.animate(dt)
	if timer>=1:
		timer=0
		if slot:
			if panel=="pause": f.s.last=maxi(f.s.last,now())
			else: f.tick(now())
			platform.sync(f.s.seen)
			audio_levels()
			if auto_save>=20:
				save()
				auto_save=0
	world.playing=slot>0
	world.surveying=mode=="farm" and not small and panel==""
	world.cursor=world.target(world.get_local_mouse_position(),mode)
	world.hover=slot>0 and panel=="" and not small and get_local_mouse_position().y<622 and (f.inside(world.cursor) or f.block(world.cursor)>=0)
	if world.hover and mode=="farm" and f.building(world.cursor) and not f.s.tiles.has(f.key(world.cursor)):world.hover=false
	world.arranging=panel=="" and not small and mode in ["build","move"]
	world.ghost=build_id if mode=="build" else -1
	if mode=="move" and f.s.tiles.has(moving):world.ghost=int(f.s.tiles[moving].id)
	world.held="c%d_0"%seed_id if mode=="sow" else ""
	world.highlight=focus_tile if panel=="plant" else ""
	ui.queue_redraw()
	queue_redraw()

func _input(e):
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE] and not e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT and pointer_down and not dragging and press_at.distance_to(e.position)<6 and panel=="" and not small:
			map_click(world.target(world.to_local(press_at),mode))
		sliding=false
		pointer_down=false
		dragging=false
		return
	if e is InputEventMouseMotion:
		if sliding and panel=="quantity":
			slide(e.position.x)
		elif pointer_down and panel=="" and not small:
			if not dragging and press_at.distance_to(e.position)>=6:
				dragging=true
				pan+=e.position-press_at
			elif dragging:pan+=e.relative
			if dragging:reframe()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_F11 and not small: fullscreen()
		if e.keycode==KEY_ESCAPE:
			if small: companion()
			elif panel=="quantity":panel="shop"
			elif panel in ["bag","produce"] and ui.filters:ui.filters=false
			elif panel=="" and mode=="sow":
				mode="farm"
				seed_id=-1
				panel="bag"
			elif panel=="": pause_game()
			elif panel!="title": close_panel()
		if slot and panel=="" and (not small or e.keycode==KEY_M):
			if e.keycode==KEY_B: action("bag")

			if e.keycode==KEY_M: companion()
			if e.keycode==KEY_R: action("tool/rotate")
			if e.keycode==KEY_HOME:
				zoom=1.0
				reframe()

	if not (e is InputEventMouseButton and e.pressed): return
	if panel in ["bag","produce","book"] and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		ui.turn_page(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
		return
	if e.button_index==MOUSE_BUTTON_RIGHT:
		if panel=="bag":
			for hit in ui.hits:
				if hit[0].has_point(e.position) and hit[1].begins_with("use/"):
					ui.filters=false
					action("select/"+hit[1].get_slice("/",1))
					return
		mode="farm"
		seed_id=-1
		moving=""
		if panel!="title": close_panel()
		return
	if e.button_index==MOUSE_BUTTON_LEFT:
		if panel=="quantity" and Rect2(417,336,446,45).has_point(e.position):
			sliding=true
			slide(e.position.x)
			return
		for hit in ui.hits:
			if hit[0].has_point(e.position):
				action(hit[1])
				return
	if panel=="plant" and e.button_index==MOUSE_BUTTON_LEFT:
		if not ui.card_rect.has_point(e.position):close_panel()
		return
	if panel!="" or small or not slot: return
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var anchor=world.get_local_mouse_position()
		zoom=clampf(zoom+(0.15 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -0.15),1.0,3.2)
		pan=e.position-anchor*zoom
		reframe()
	elif e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE]:
		pointer_down=true
		press_at=e.position
		dragging=e.button_index==MOUSE_BUTTON_MIDDLE

func map_click(v):
	if mode=="farm" and world.BOAT.has_point(world.get_local_mouse_position()):
		if f.s.coins<12 and (f.s.seeds[0]==0 or not f.machines().has(0)):
			if f.room(0,"0")<1:
				say(tr3("种子背包已满","種子背包已滿","Seed bag full"))
				return
			f.s.seeds[0]=maxi(1,f.s.seeds[0])
			if not f.machines().has(0): f.s.coins+=12
			say(tr3("潮船送来了萝卜种子","潮船送來了蘿蔔種子","A seed from the tide boat"))
			save()
		else: action("produce")
		return
	if mode in ["build","move","rotate","remove"] and not f.building(v):
		say(tr3("请在田间通道或外围建设","請在田間通道或外圍建設","Build in lanes or around fields"))
		return
	if not f.inside(v):
		if mode=="farm" and f.block(v)>=0:
			pending=f.block(v)
			panel="unlock"
		return
	var s=f.s
	var k=f.key(v)
	var t=s.tiles.get(k,{})
	match mode:
		"farm":
			if t.is_empty():return
			elif t.id==0:
				if t.has("crop"):
					focus_tile=k
					panel="plant"
				else:return
			elif t.id==10: panel="pets"
			else: action("produce")
		"sow":
			if t.get("id")!=0 or t.has("crop"):
				say(tr3("请选择空农田","請選擇空農田","Choose an empty field"))
				return
			if seed_id>=0 and f.plant(k,seed_id,true,seed_rank):sounds.plant.play()
			if f.stock(f.seed_key(seed_id,seed_rank))==0:
				say(tr3("种子已用完","種子已用完","Out of seeds"))
				mode="farm"
				seed_id=-1
				panel="bag"
		"transplant":
			if t.get("id")==0 and not t.has("crop") and s.tiles.get(focus_tile,{}).has("crop"):
				var old=s.tiles[focus_tile]
				if old.get("wilt",false):
					mode="farm"
					return
				s.tiles[focus_tile]=t
				s.tiles[k]=old
				old.zone=1.6 if abs(v.x)>=8 else (1.4 if abs(v.y)>=5 else (1.2 if abs(v.x)>=7 else 1.0))
				mode="farm"
				sounds.step.play()
		"build":
			if t.size(): return
			if pay(f.items[build_id][3]):
				s.tiles[k]={"id":build_id,"r":0}
				sounds.step.play()
		"move":
			if moving=="" and t.size():
				moving=k
				say(tr3("点选空地","點選空地","Choose free ground"))
			elif moving!="" and t.is_empty():
				s.tiles[k]=s.tiles[moving]
				s.tiles.erase(moving)
				moving=""
				sounds.step.play()
		"rotate":
			if t.size(): t.r=(int(t.r)+1)%4
		"remove":
			if t.has("crop"):
				say(tr3("请先收获，或移动整块田","請先收穫，或移動整塊田","Harvest first or move the field"))
			elif t.size():
				s.coins+=int(f.items[int(t.id)][3]/2)
				s.tiles.erase(k)
				sounds.step.play()
	save()

func pay(n):
	if f.s.coins<n:
		say(tr3("金币不足","金幣不足","Need more coins"))
		return false
	f.s.coins-=n
	sounds.coin.play()
	return true

func action(a):
	var parts=a.split("/")
	var id=parts[0]
	var arg=parts[1] if parts.size()>1 else ""
	var i=int(arg)
	var s=f.s
	match id:
		"slots":
			slots.clear()
			for j in range(1,4):
				var data=db.read_slot(j)
				slots.append(data if db.error=="" else {"err":true})
			panel="slots"
		"open": open_slot(i)
		"close": close_panel()
		"pause": pause_game()
		"quit": quit_game()
		"title":
			if save():
				slot=0
				panel="title"
				f.fresh()
				f.s.pets[0]=0
				reframe()
		"small": companion()
		"full": fullscreen()
		"opt":
			var step=int(parts[2])
			if arg in ["pin","mute"]: conf[arg]=not conf[arg]
			elif arg=="lang": conf.lang=(int(conf.lang)+1)%3
			else: conf[arg]=clampi(conf[arg]+step,0,100)
			audio_levels()
			get_window().always_on_top=small and conf.pin
			for k in conf: cfg.set_value("game",k,conf[k])
			cfg.save("user://options.cfg")
		"buy":
			if not f.unlock(i):return
			purchase=i
			quantity=1
			if limit()<=0:say(tr3("金币或背包空间不足","金幣或背包空間不足","Insufficient coins or space"))
			else:panel="quantity"
			return
		"adjust":
			quantity=clampi(quantity+i,1,maxi(1,limit()))
			return
		"confirm_buy":
			if panel!="quantity":return
			if quantity>limit():
				say(tr3("金币或背包空间不足","金幣或背包空間不足","Insufficient coins or space"))
				return
			if pay(quantity*f.plants[purchase][3]):
				f.seed_delta(str(purchase),quantity)
				s.seen.a2=true
				panel="shop"
				say(tr3("已入袋 %d 粒","已入袋 %d 粒","%d seeds added")%quantity)
		"bag","produce","shop":
			ui.selection=""
			ui.filter_rank=-1
			ui.filter_mut=-1
			ui.sort_by=0
			ui.filters=false
			ui.sale=false
			mode="farm"
			seed_id=-1
			moving=""
			panel=id
			ui.page=0
		"select":
			ui.selection=arg
			ui.sale=false
			return
		"filters":
			ui.sale=false
			ui.filters=not ui.filters
			return
		"filter","sort","mutation":
			if id=="filter":ui.filter_rank=i
			elif id=="mutation":ui.filter_mut=i
			else:ui.sort_by=i
			ui.page=0
			ui.selection=""
			ui.sale=false
			return
		"review":
			ui.sale=not ui.sale
			return
		"prev","next":
			ui.turn_page(1 if id=="next" else -1)
			return
		"preview":
			ui.preview=0 if i<0 else ui.preview^(1<<i)
			return
		"journal":ui.species=i
		"use","seed_sale":
			if panel!="bag" or f.stock(arg)<=0:return
			i=int(arg.get_slice(":",0))
			if id=="seed_sale":
				f.seed_delta(arg,-1)
				f.earn(maxi(1,int(f.plants[i][3]/2))*(1+f.grade(arg)))
				sounds.coin.play()
			else:
				ui.filters=false
				ui.selection=arg
				seed_id=i
				seed_rank=f.grade(arg)
				mode="sow"
				close_panel()
		"care":
			if panel!="plant":return
			var k=focus_tile
			if arg=="move":mode="transplant"
			elif arg=="water" and f.water(k):
				sounds.plant.play()
			elif arg=="pick":
				if pick_with_fx(k,0):sounds.pick.play()
				else:say(tr3("作物背包已满","作物背包已滿","Harvest bag full"))
			elif arg=="clear":
				var drop=s.tiles.get(k,{}).get("drop",-1)
				if f.shovel(k):
					sounds.step.play()
					if drop>=0:say(ui.rarity(int(drop))+tr3("种子 +1","種子 +1"," seed +1"))
			close_panel()
		"batch":
			mode="farm"
			var n=0
			var returned=0
			if arg=="sow":n=f.sow_all()
			else:
				for k in s.tiles.keys():
					if arg=="clear" and s.tiles[k].get("wilt",false) and s.tiles[k].has("drop"):returned+=1
					if (f.water(k) if arg=="water" else f.shovel(k)):n+=1
			if n:sounds.plant.play()
			say(tr3("已处理 %d 格","已處理 %d 格","%d beds tended")%n+(tr3("  ·  种子 +%d","  ·  種子 +%d","  ·  Seeds +%d")%returned if returned else ""))
		"gather":
			var total=0
			var full=false
			for k in s.tiles.keys():
				if pick_with_fx(k,total):total+=1
				elif s.tiles[k].get("growth",0)>=1:full=true
			if total>0:sounds.pick.play()
			say(tr3("已收获 %d 块田","已收穫 %d 塊田","Harvested %d fields")%total+(tr3(" · 背包已满"," · 背包已滿"," · Bag full") if full else ""))
		"sell":
			if s.bag.has(arg):
				f.sell(s.bag,arg,int(parts[2]) if parts.size()>2 else int(f.rules.stack))
				sounds.coin.play()
		"all":
			if not ui.sale:return
			for k in ui.sale_ids:
				if s.bag.has(k):f.sell(s.bag,k)
			ui.sale=false
			sounds.coin.play()
		"claim":
			f.claim()
		"order":
			if f.trade(): sounds.coin.play()
			else: say(tr3("普通作物不足","普通作物不足","Need more plain produce"))
		"pet":
			if s.pets[i]==-1:
				if not f.machines().has(10): say(tr3("请建孵化屋","請建孵化屋","Build a nursery"))
				elif pay(f.pets[i][3]): s.pets[i]=f.pets[i][4]
			elif s.pets[i]==0 and s.xp[i]<5 and pay(40*(s.xp[i]+1)): s.xp[i]+=1
		"tool":
			mode=arg
			seed_id=-1
			moving=""
			close_panel()
		"place":
			if i<=0 or i>=f.items.size():return
			mode="build"
			seed_id=-1
			build_id=i
			close_panel()
		"expand":
			if panel=="unlock" and pending>=0 and not f.opened(pending) and pay(f.rules.expand[int(s.level)]):
				f.add_block(pending)
				pending=-1
				close_panel()
		"category":ui.category=i
		"capacity":
			if pay(f.capacity_price(i)):
				s.caps[i]+=6
				if i==0:f.claim_seeds()
				ui.page=int((s.caps[i]-1)/40)
		"reserve":f.claim_seeds()
		"settings":
			ui.automation=false
			panel="settings"
		"settings_tab":ui.automation=slot>0 and i==1
		"automation","auto":
			var option="auto" if id=="auto" else arg
			if slot and option in f.AUTO_KEYS:s[option]=not s[option]

		"tab":
			ui.tab=i
			ui.species=0
			ui.page=0
		_:
			panel=id
			ui.page=0
	if slot and not id in ["quit","title","open"]: save()
