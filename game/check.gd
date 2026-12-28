extends SceneTree
var game
func _initialize():
	call_deferred("run")

func run():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.shots=1
	for scene in ["title","slots","farm","quantity","layout","bag","water","growing","orchard","plant","zoom","actions","rain","produce","build","book","combined","shop","pets","automation","en"]:
		if scene=="farm":
			game.slot=1
			game.f.s.pets[0]=-1
			game.reframe()
		game.panel="" if scene in ["farm","layout","water","orchard","zoom","actions","rain","en"] else scene
		game.mode="farm"
		if scene=="produce":
			for mask in [3,7,31,63,127]:game.f.store_one("0:%d:30:3"%mask)
			game.action("sort/1")
		if scene=="automation":
			game.action("settings")
			game.action("settings_tab/1")
			game.action("automation/buy_seed")
			game.action("automation/sell")
		if scene=="slots":game.slots=[{"age":3700,"count":28,"coins":321},{},{}]
		if scene=="combined":
			game.panel="book"
			game.ui.preview=2|4|16|256
		if scene=="quantity":
			game.purchase=0
			game.quantity=mini(game.limit(),21)
		if scene=="layout":game.action("place/1")
		if scene=="build":game.ui.category=3
		if scene=="bag":
			for r in 3:game.f.seed_delta(game.f.seed_key(r,r+1),1)
		if scene=="water":
			game.f.sow_all()
			game.action("batch/water")
			game.ttl=0
		if scene=="plant":
			game.focus_tile="-2,-1"
		if scene=="growing":
			game.focus_tile="-2,-2"
			game.panel="plant"
			game.f.s.tiles[game.focus_tile].growth=.35
		if scene=="orchard":
			game.world.actions.clear()
			var f=game.f
			f.fresh()
			for i in 9:f.add_block(i)
			for k in f.s.tiles:
				var v=f.pos(k)
				if v.x%6==0 and v.y%6==0:continue
				f.plant(k,f.block(v),false)
				var tile=f.s.tiles[k]
				tile.growth=1.0 if v.y!=2 else 0.66
			f.s.pets=[0,0,0]
			for i in range(-8,9):
				f.s.tiles[f.key(Vector2i(3,i))]={"id":1,"r":0}
			for m in [278,2,4,8,16,32,64,128,256,512,1024,2048,4096,8192,16384,32768]:
				f.store_one("0:%d:12:2"%m)
			for i in 5:
				f.s.tiles[f.key(Vector2i(i-2,-6))].mask=[2,4,278,32,64][i]
			f.s.tiles["-2,-1"].merge({"crop":0,"rank":2,"mask":278,"mass":12,"growth":1},true)
			f.s.tiles["4,-2"].merge({"rank":2,"mask":5,"mass":38,"growth":1},true)
			f.harvest("-1,0")
		if scene in ["zoom","actions","rain"]:
			game.zoom=2.15
			game.pan=Vector2(-713,-500)
			game.reframe()
			game.world.actions.clear()
			if scene=="actions" and game.pick_with_fx("2,-2",0):
				game.world.actions.back().start-=.32
		else:
			game.zoom=1.0
			game.reframe()
		game.f.s.weather=1 if scene=="rain" else 0
		if scene=="en": game.conf.lang=2
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../.build/"+scene+".png")
	await game.silence()
	quit()
