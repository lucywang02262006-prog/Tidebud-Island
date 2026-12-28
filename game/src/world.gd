extends Node2D
var farm
var atlas={}
var ground=TileMapLayer.new()
var coast=Sprite2D.new()
var time=0.0
var cursor=Vector2i.ZERO
var hover=false
var ghost=-1
var highlight=""
var held=""
var actions=[]
var pick_time=-10.0
var art_dir=ProjectSettings.globalize_path("res://../art_override") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("art_override")
var painted=false
var level=-1
var arranging=false
var grid_cells=[]
var animals=[Vector2(-292,33),Vector2(253,-46),Vector2(215,80)]
var goals=animals.duplicate()
const BOAT=Rect2(1000,565,270,120)
const CENTER=Vector2(635,409)
const HALF=Vector2(23,10.5)
var surveying=false
var playing=false
const ITEMS=["detail0","detail2","things9","things10","detail3","things11","things12","things13","things2","things14","things15","season2"]
const ICONS={"bag":"things0","can":"things1","tools":"things3","book":"things5","scroll":"things6","gear":"things7","coin":"things8","flowers":"herbs15","pet0":"detail6","pet1":"detail4","pet2":"detail5","tile0_wet":"detail1","basket":"detail13"}

func project(v):
	return CENTER+Vector2(v.x-v.y,v.x+v.y)*HALF

func unproject(p):
	var q=(p-CENTER)/HALF
	return Vector2i(roundi((q.x+q.y)*0.5),roundi((q.y-q.x)*0.5))

func target(p,mode):
	var v=unproject(p)
	if mode!="farm" or farm.s.tiles.get(farm.key(v),{}).has("crop"):return v
	# Over empty space allow the visible crown of a giant crop to be picked.
	for height in range(12,55,6):
		var candidate=unproject(p+Vector2(0,height))
		var t=farm.s.tiles.get(farm.key(candidate),{})
		if not t.has("crop") or farm.stage(t)!=3:continue
		var offset=project(candidate)-p
		var giant=int(t.mask)&1
		if abs(offset.x)<(17 if giant else 9) and offset.y<(52 if giant else 23):return candidate
	return v

func setup(f):
	farm=f
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var detail=ShaderMaterial.new()
	detail.shader=preload("res://src/mutations.gdshader")
	detail.set_shader_parameter("sharpen",true)
	material=detail
	if OS.get_name()=="macOS" and not OS.has_feature("editor"):
		art_dir=art_dir.get_base_dir().path_join("../../..").simplify_path().path_join("art_override")
	add_child(coast)
	add_child(ground)
	ground.visible=false
	ground.tile_set=TileSet.new()
	ground.tile_set.tile_shape=TileSet.TILE_SHAPE_ISOMETRIC
	ground.tile_set.tile_size=Vector2i(HALF*2)
	coast.centered=false
	rebuild()

func tex(n):
	if atlas.has(n):return atlas[n]
	var file=art_dir.path_join(n+".png")
	var texture=null
	if FileAccess.file_exists(file):
		var custom=Image.load_from_file(file)
		if custom!=null:texture=ImageTexture.create_from_image(custom)
	if texture==null:
		var kit=["c0_4","c6_4","season8","season7"].find(n)
		if kit>=0:
			texture=AtlasTexture.new()
			texture.atlas=preload("res://ink/rootkit.png")
			var side=texture.atlas.get_width()/2.0
			texture.region=Rect2((kit%2)*side,int(kit/2)*side,side,side)
			texture.filter_clip=true
			atlas[n]=texture
			return texture
		var id=ICONS.get(n,n)
		if n.begins_with("tile") and n!="tile0_wet":id=ITEMS[int(n.substr(4))]
		if n.begins_with("c") and n.contains("_"):
			var parts=n.substr(1).split("_")
			var stage=int(parts[1])
			var crop=int(parts[0])
			id="herbs"+str(crop)
			if stage!=4:
				var sheet=load("res://ink/sprouts%d.png"%int(crop/5))
				var edges=[0,.23,.465,.70,.94]
				texture=AtlasTexture.new()
				texture.atlas=sheet
				texture.region=Rect2(sheet.get_width()*(crop%5)/5.0,edges[stage]*sheet.get_height(),sheet.get_width()/5.0,(edges[stage+1]-edges[stage])*sheet.get_height())
				atlas[n]=texture
				return texture
		if n.begins_with("tree"):id=["herbs4","herbs13","herbs14"][int(n.right(1))]
		if id.begins_with("season"):
			var j=int(id.right(1))
			texture=AtlasTexture.new()
			texture.atlas=preload("res://ink/season.png")
			var d=texture.atlas.get_width()/3.0
			texture.region=Rect2(j%3*d,int(j/3)*d,d,d)
		var path="res://ink/"+id+".png"
		if ResourceLoader.exists(path):texture=load(path)
	atlas[n]=texture
	return texture

func rebuild():
	level=farm.s.level
	grid_cells.clear()
	for y in range(-9,10):
		for x in range(-14,15):
			var v=Vector2i(x,y)
			if farm.building(v):grid_cells.append(v)
	var island=tex("island%d"%level)
	painted=island!=null
	coast.texture=island if painted else tex("valley")
	coast.scale=Vector2(1280,720)/coast.texture.get_size()

func animate(dt):
	time+=dt
	for j in range(actions.size()-1,-1,-1):
		if time-actions[j].start>.82:actions.remove_at(j)
	if level!=farm.s.level: rebuild()
	for i in 3:
		if animals[i].distance_to(goals[i])<1:
			if randf()<dt*0.3:goals[i]=Vector2(randf_range(-325,325),randf_range(-55,98))
		else:animals[i]=animals[i].move_toward(goals[i],dt*23)
	queue_redraw()

func animate_pick(k,index=0):
	var t=farm.s.tiles[k]
	var delay=minf(index*.038,.6)
	actions.append({"at":project(farm.pos(k)),"start":time+delay,"crop":int(t.crop),"mask":int(t.mask)})
	pick_time=time

func draw_pick(fx,u):
	var lift=sin(u*PI)
	var p=fx.at
	var size=(46 if fx.mask&1 else 30)*(1-u*u)
	specimen(self,fx.crop,p+Vector2(17*u*u,-12-lift*26-14*u),size,fx.mask,u*.42)
	for j in 6:star(self,p+Vector2.from_angle(j*TAU/6)*lift*19,2.4*lift,Color("fff0a9"))

func diamond(p,span=1.0):
	var x=Vector2(HALF.x*span,0)
	var y=Vector2(0,HALF.y*span)
	return PackedVector2Array([p-y,p+x,p+y,p-x,p-y])

func sprite(id,p,size,tint=Color.WHITE,flip=false,angle=0.0):
	var texture=tex(id)
	if texture==null:return
	draw_set_transform(p,angle,Vector2(-1 if flip else 1,1))
	draw_texture_rect(texture,Rect2(Vector2(-size*0.5,-size),Vector2.ONE*size),false,tint)
	draw_set_transform(Vector2.ZERO)

func tile(id,p,rotation_id,wet=false,opacity=1.0):
	var n="tile0_wet" if wet else "tile"+str(id)
	var color=Color(1,1,1,opacity)
	if id<=1:
		# Keep the original painted silhouette and align the soil surface to the cell.
		var size=HALF*Vector2(2.14,3.28)
		var shade=0.95+0.05*sin(p.x*0.32+p.y)
		if id==0:color*=Color(shade,shade,shade,0.96)
		draw_set_transform(p,0,Vector2(-1 if int(rotation_id)%2 else 1,1))
		draw_texture_rect(tex(n),Rect2(-size*Vector2(.52,.55),size),false,color)
		draw_set_transform(Vector2.ZERO)
	else:
		var h=[0,0,26,30,24,29,31,30,36,27,36,29][id]
		sprite(n,p+Vector2(0,10),h,color,int(rotation_id)%2==1)
		if id==9:draw_circle(p-Vector2(0,14),18,Color(1,0.8,0.4,0.21))

# Encode the sixteen flags and the atlas quadrant in the draw color. This lets a
# single material draw different combinations in the same y-sorted canvas.
func specimen(canvas,i,center,d,mask,wind=0.0):
	var texture=tex("c%d_4"%i)
	var ink=Color.WHITE
	if mask:
		var quadrant=0
		if texture is AtlasTexture:quadrant=1+int(texture.region.position.x>0)
		ink=Color8(mask&255,mask>>8,253-quadrant,127)
	var u=d/100.0
	var z=time*1.8+i*.43
	canvas.draw_set_transform(center,wind,Vector2.ONE*u)
	if mask:
		var halo=Color("ffe5a1")
		if mask&(4|1024|4096|512):halo=Color("b6eaff")
		if mask&8:halo=Color("9affb9")
		if mask&16:halo=Color("d8b4ff")
		if mask&32:halo=Color("ffae56")
		if mask&16384:halo=Color("ffb5bc")
		if mask&32768:halo=Color("70dfbb")
		for j in 7:
			canvas.draw_circle(Vector2.ZERO,49-j*4,Color(halo,.045+.016*sin(z)))
		if mask&(8|128|2048|4096) or (mask&(mask-1)):
			for j in 8:
				var q=Vector2(-31+j*9,24)
				var tip=q+Vector2(q.x*.32,-54-22*sin(j*4+z*.67))
				canvas.draw_colored_polygon(PackedVector2Array([q-Vector2(4,0),tip,q+Vector2(4,0)]),Color(halo,.33))
				canvas.draw_line(q,tip,Color(1,1,.98,.29+.21*sin(j+z)),.85,true)
		for j in 5:
			var t=fposmod(j*.37+time*.39,1.)
			var q=Vector2((31+7*sin(z+j))*(-1 if j%2 else 1),34-t*76)
			star(canvas,q,1+4*sin(t*PI),Color(1,.98,.85,.84*sin(t*PI)))
	if mask&64:
		for sign_x in [-1,1]:
			var tip=Vector2(sign_x*48,-26+5*sin(z))
			var root=Vector2(sign_x*17,14)
			for n in 4:
				var point=tip+Vector2(-sign_x*n,n*9)
				var spine=point.lerp(root,.58)
				canvas.draw_colored_polygon(PackedVector2Array([root,spine+Vector2(-sign_x*7,-6),point,spine+Vector2(sign_x*4,5)]),Color("70b89a") if n%2 else Color("c7ffe0"))
				canvas.draw_line(root,point,Color("fbfff4"),1,true)
	canvas.draw_texture_rect(texture,Rect2(-50,-50,100,100),false,ink)
	if mask&1:
		for j in 2:
			canvas.draw_set_transform(center+Vector2(0,34*u),0,Vector2(1,.23)*u)
			canvas.draw_arc(Vector2.ZERO,36+j*5+2*sin(z),.1,3.,26,Color("e9b562cc"),2,true)
		canvas.draw_set_transform(center,wind,Vector2.ONE*u)
	if mask&2:
		star(canvas,Vector2(-23,-18),8+3*sin(z*2),Color("fff8c3"))
		star(canvas,Vector2(19,14),5-2*sin(z*2),Color("fff6bc"))
	if mask&4:
		for n in 2:
			var p=Vector2(22+n*10,33+2*sin(z+n))
			var tip=p+Vector2(4+6*n,-25+n*8)
			var middle=p+Vector2(2,-11)
			var left=middle+Vector2(-7,2)
			var right=middle+Vector2(7,1)
			canvas.draw_colored_polygon(PackedVector2Array([p,left,tip]),Color("388dcee8"))
			canvas.draw_colored_polygon(PackedVector2Array([p,tip,right]),Color("8bf5fff0"))
			canvas.draw_polyline(PackedVector2Array([left,tip,right,p,left]),Color("e6ffff"),1.4,true)
			canvas.draw_line(p,tip,Color.WHITE,1,true)
	if mask&8:
		for n in 5:
			var a=z+n*TAU/5
			var q=Vector2.from_angle(a)*Vector2(38,33)
			canvas.draw_circle(q,5,Color("1aff9766"))
			canvas.draw_circle(q,2.4,Color("dbff87"))
	if mask&16:
		var bolt=PackedVector2Array()
		for j in 10:
			bolt.append(Vector2(27-2*j+9*sin(j*1.7+floor(z*5)),j*7-38))
		for w in [9,5,2]:
			canvas.draw_polyline(bolt,Color("faf4ff") if w==2 else Color("9967e356"),w,true)
		star(canvas,bolt[4],7,Color.WHITE)
	if mask&32:
		for j in 9:
			var q=Vector2(-32+j*8,37-abs(j-4)*2)
			var h=19+7*sin(z*3+j*2)+abs(j-4)*3
			for n in 3:
				var tip=q+Vector2(5*sin(z*2+j),-h*(1-n*.25))
				var mid=q.lerp(tip,.48)+Vector2(4*sin(j+z*3),0)
				var w=8-n*2
				canvas.draw_colored_polygon(PackedVector2Array([q+Vector2(-w,0),mid+Vector2(-w*.65,0),tip,mid+Vector2(w*.65,0),q+Vector2(w,0),q+Vector2(0,3)]),Color(["ff69278a","ffb71bc7","fff593de"][n]))
	if mask&128:
		var moon=Vector2(-31,-32+sin(z)*2)
		canvas.draw_arc(moon,11,.48,4.25,22,Color("6970b5"),7,true)
		canvas.draw_arc(moon,11,.48,4.25,22,Color("fffee8"),5,true)
		star(canvas,moon+Vector2(5,-5),4,Color("fffbe8"))
	if mask&256:
		canvas.draw_set_transform(center,-.44,Vector2.ONE*u)
		var path=PackedVector2Array()
		for j in 33:path.append(Vector2.from_angle(PI*j/32)*Vector2(47,13))
		canvas.draw_polyline(path,Color("ffdb77"),1.9,true)
		for j in 3:star(canvas,Vector2.from_angle(fposmod(z*.56+j*PI/3,PI))*Vector2(47,13),5,Color("fff9ab"))
		canvas.draw_set_transform(center,wind,Vector2.ONE*u)
	if mask&512:
		for j in 3:
			var q=Vector2(-24-j*6,9+12*j+3*sin(z+j))
			canvas.draw_circle(q,5,Color("47bae296"))
			canvas.draw_arc(q,5,.2,3.,10,Color("49a1db"),1,true)
			canvas.draw_circle(q+Vector2(-2,-2),1.8,Color.WHITE)
	if mask&1024:
		for n in 3:
			var q=Vector2(30-n*27,19+11*sin(z+n*3))
			for j in 6:
				var dir=Vector2.from_angle(j*PI/3+z*.22)
				canvas.draw_line(q,q+dir*10,Color.WHITE,1.5,true)
				for side in [-1,1]:canvas.draw_line(q+dir*5,q+dir*5+dir.rotated(side*.87)*4,Color.WHITE,1,true)
	if mask&2048:
		for j in 6:canvas.draw_arc(Vector2.ZERO,40+j,-3+sin(z)*.2,-.25,32,Color.from_hsv(j*.14,.52,1,.75),1.6,true)
	if mask&4096:star(canvas,Vector2(24,-20),10+3*sin(z),Color("f6fcff"))
	if mask&8192:
		for j in 3:
			var q=Vector2(-30+j*9,23+5*sin(z+j))
			canvas.draw_arc(q,6,0,TAU,12,Color("b07e45"),2,true)
			canvas.draw_rect(Rect2(q-Vector2(2,2),Vector2(4,4)),Color("ffd696"))
	if mask&16384:
		for j in 6:
			var q=Vector2(36*cos(j*3+z*.45),fposmod(j*31+time*19,80)-40)
			canvas.draw_colored_polygon(PackedVector2Array([q+Vector2(-4,-4),q+Vector2(3,-2),q+Vector2(4,2),q+Vector2(1,4)]),Color("ef91a2"))
	if mask&32768:
		canvas.draw_arc(Vector2(-26,-20),10,0,TAU,28,Color("22775f"),5,true)
		canvas.draw_arc(Vector2(-26,-20),11,3.2,5.2,12,Color("b7ffce"),2,true)
	canvas.draw_set_transform(Vector2.ZERO)

func star(canvas,p,r,c):
	var rays=PackedVector2Array()
	for j in 8:rays.append(p+Vector2.from_angle(j*PI/4)*Vector2(.78,1.13)*r*(.25 if j%2 else 1))
	canvas.draw_colored_polygon(rays,c)

func plant(t,p):
	var stage=farm.stage(t)
	var mask=int(t.mask)
	var size=[17,23,29,32,25][stage]*(2.05 if mask&1 else (1.12 if int(t.gene)&2 else 1.0))
	var wind=.042*sin(time*1.65+p.x*.11+p.y*.09)
	if stage==3:
		specimen(self,int(t.crop),p+Vector2(0,5-size*.5),size,mask,wind)
	else:
		sprite("c%d_%d"%[t.crop,3 if stage==4 else stage],p+Vector2(0,5),size,Color.WHITE,false,wind)

	if stage<3:
		var q=p+Vector2(-11,2)
		draw_circle(q,3.7,Color("334539"))
		draw_arc(q,2.8,-PI/2,TAU*t.growth-PI/2,16,Color("85e4ba") if t.wet else Color("e7cf83"),1.6,true)


func plots():
	for i in 9:
		var p=project(farm.center(i))
		if farm.opened(i):
			# Soft washes of disturbed grass around the edge, with no grid lines.
			for width in [5.38,5.24,5.1]:
				draw_colored_polygon(diamond(p+Vector2.DOWN,width),Color("72532e22"))
			continue
		if not surveying:continue
		var hot=hover and farm.block(cursor)==i
		if hot:
			draw_colored_polygon(diamond(p,5),Color("fff1bd2d"))
			draw_polyline(diamond(p,5),Color("fff3c89c"),1.2,true)
		sprite("season8",p+Vector2(0,11),38 if hot else 31)
		if hot:
			draw_rect(Rect2(p.x-32,p.y+9,64,18),Color("263c34cc"))
			draw_string(ThemeDB.fallback_font,p+Vector2(-32,23),"%d G"%farm.rules.expand[int(farm.s.level)],HORIZONTAL_ALIGNMENT_CENTER,64,13,Color("fff2cb"))

func borders():
	for i in 9:
		if not farm.opened(i):continue
		var corners=diamond(project(farm.center(i)),5)
		for side in 4:
			for j in 20:
				var seed_value=i*113+side*31+j
				var p=corners[side].lerp(corners[side+1],(j+0.5)/20.0)
				p+=Vector2(sin(seed_value)*2,cos(seed_value*4)*1.8+1)
				draw_circle(p,1.0+sin(seed_value*7)*0.7,Color("81633963"))
				if j%3==0:
					draw_line(p,p+Vector2(-2,-2),Color("6c743baf"),1.3,true)
					draw_line(p,p+Vector2(1,-3),Color("bdba75bc"),1.2,true)

func _draw():
	if not farm:return
	var s=farm.s
	for i in 25:
		var x=30+fposmod(i*53+time*13,236)
		var y=118+fposmod(i*61+time*17,223)
		draw_line(Vector2(x,y),Vector2(x+3,y+2*sin(time*3+i)),Color("f5d1c6cc"),1.8,true)
	for i in 24:
		var x=1085+(i*73)%183
		var y=658+(i*41)%56
		draw_line(Vector2(x,y),Vector2(x+16+8*sin(i+time),y),Color(1,1,0.91,0.16+0.12*sin(time+i)),1,true)
	if not playing:return
	plots()
	if arranging:
		for v in grid_cells:
			if s.tiles.has(farm.key(v)):continue
			var area=diamond(project(v),0.96)
			draw_colored_polygon(area,Color("f7e6b421"))
			draw_polyline(area,Color("fffbe191"),1,true)
	var order=[]
	for k in s.tiles:
		var v=farm.pos(k)
		var t=s.tiles[k]
		var p=project(v)
		if t.id<=1:tile(int(t.id),p,t.r,t.get("wet",0)>0 or (int(s.weather) in [1,5] and t.id==0))
		if t.has("crop") or t.id>1:order.append([p,t])
	borders()
	order.sort_custom(func(a,b):return a[0].y<b[0].y)
	for row in order:
		var t=row[1]
		if t.has("crop"):plant(t,row[0])
		else:tile(int(t.id),row[0],t.r)
	for i in 3:
		if s.pets[i]==0:
			var p=CENTER+animals[i]
			draw_set_transform(p,0,Vector2(1,0.25))
			draw_circle(Vector2.ZERO,17,Color("3d422e49"))
			draw_set_transform(Vector2.ZERO)
			sprite("pet"+str(i),p+Vector2(0,2-abs(sin(time*4+i))*3),47,Color.WHITE,goals[i].x<p.x-CENTER.x)
	var elapsed=time-pick_time
	for fx in actions:
		var progress=(time-fx.start)/.82
		if progress>=0 and progress<1:draw_pick(fx,progress)
	if highlight!="":draw_polyline(diamond(project(farm.pos(highlight))),Color("ffda78"),2,true)
	if hover:
		var p=project(cursor)
		var valid=not arranging or farm.building(cursor) and not s.tiles.has(farm.key(cursor))
		if ghost>=0 and valid:tile(ghost,p,0,false,0.72)
		if not surveying or farm.inside(cursor):draw_polyline(diamond(p),Color("fff5ce") if valid else Color("b44935"),1.6,true)
		if held!="" and elapsed>=0.7:sprite(held,p+Vector2(25,-16),38)
