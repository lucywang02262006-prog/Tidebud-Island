extends Node2D
var g
var f
var font=SystemFont.new()
var bold=SystemFont.new()
var hits=[]
var page=0
var tab=0
var automation=false
const INK=Color("322f27")
const LINE=Color("907557")
const PAPER=Color("f5ebd6")
const LIGHT=Color("fff9ec")
const TEAL=Color("304e44")
const MINT=Color("d8e1c8")
const GOLD=Color("ebc79b")
const SOFT=Color("e2d6bf")
var titles={
	"quantity":["选购种子","選購種子","Choose quantity"],
	"unlock":["开垦田区","開墾田區","New farmland"],
	"slots":["选择岛屿","選擇島嶼","Choose an island"],
	"shop":["种子铺","種子舖","Seed shop"],
	"produce":["背包 · 收获","背包 · 收穫","Bag · Harvest"],
	"book":["自然图鉴","自然圖鑑","Field journal"],
	"pets":["宠物小屋","寵物小屋","Companions"],
	"build":["岛屿建设","島嶼建設","Construction"],
	"settings":["游戏设置","遊戲設定","Settings"],
	"pause":["小憩片刻","小憩片刻","Paused"],
	"report":["海风捎来的收成","海風捎來的收成","While you were away"],
	"ach":["岛屿纪念册","島嶼紀念冊","Milestones"],
	"bag":["背包 · 种子","背包 · 種子","Bag · Seeds"]}

func init(game):
	material=ShaderMaterial.new()
	material.shader=preload("res://src/mutations.gdshader")
	g=game
	f=g.f
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	font.font_names=PackedStringArray(["KaiTi","Kaiti SC","STKaiti","Microsoft YaHei UI","PingFang SC","Georgia"])
	bold.font_names=font.font_names
	bold.font_weight=600

func t(a,b,c):return g.tr3(a,b,c)
func name_of(a):return a[int(g.conf.lang)]
func box(x,y,w,h,c=PAPER,border=LINE):
	var rect=Rect2(x,y,w,h)
	var panel=StyleBoxFlat.new()
	panel.bg_color=c
	panel.border_color=border
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(4 if w<700 else 10)
	panel.shadow_size=5
	panel.shadow_offset=Vector2(0,2)
	panel.shadow_color=Color("2c261d45")
	draw_style_box(panel,rect)
	var rim=Color("d7b681") if c==TEAL else Color("bda982a6")
	draw_rect(rect.grow(-4),rim,false,1)
	for u in [1,-1]:
		for v in [1,-1]:
			var point=rect.get_center()+Vector2(u*(w*0.5-5),v*(h*0.5-5))
			draw_line(point,point-Vector2(u*7,0),border,1.5)
			draw_line(point,point-Vector2(0,v*7),border,1.5)

func label(text,x,y,w,size=21,c=INK,strong=false):
	var face=bold if strong else font
	text=str(text)
	while size>11 and face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w-6: size-=1
	draw_string(face,Vector2(x,y+round((face.get_ascent(size)-face.get_descent(size))*0.5)),text,HORIZONTAL_ALIGNMENT_CENTER,w,size,c)

func icon(n,x,y,size=42):
	draw_texture_rect(g.world.tex(n),Rect2(x-size/2.0,y-size/2.0,size,size),false)

func btn(a,text,x,y,w,h=48,c=LIGHT,img="",fs=20):
	var rect=Rect2(x,y,w,h)
	hits.append([rect,a])
	var hot=rect.has_point(get_local_mouse_position())
	box(x,y,w,h,c.lightened(0.16) if hot else c,TEAL if hot else LINE)
	var d=0 if img=="" else mini(52,h)
	if d: icon(img,x+d/2+5,y+h/2,d-6)
	label(text,x+d+2,y+h/2,w-d-4,fs,LIGHT if c==TEAL else INK,true)

func environment():
	var s=f.s
	var a=g.world.time
	var night=clampf((-cos(TAU*(float(s.age)/f.rules.day-0.31))-0.38)*0.9,0,0.54)
	draw_rect(Rect2(0,0,1280,720),Color(0.09,0.13,0.34,night))
	if s.weather==4: draw_rect(Rect2(0,0,1280,720),Color(0.8,0.93,1,0.24))
	if s.weather==6:draw_rect(Rect2(0,0,1280,720),Color("ffc65730"))
	if s.weather==8:draw_rect(Rect2(0,0,1280,720),Color("a8caff30"))
	if s.weather==7:
		for i in 45:
			var p=Vector2(fposmod(i*137+a*325,1280),i*16+sin(a+i)*8)
			draw_line(p,p+Vector2(26,-3),Color("fff8d966"),1)
	if s.weather==5 and fmod(a,7)<0.12:draw_rect(Rect2(0,0,1280,720),Color("ffffff66"))
	if int(s.weather) in [1,5]:draw_rect(Rect2(0,0,1280,720),Color("394b574a"))
	if int(s.weather) in [1,2,5]:
		var rain=s.weather!=2
		for i in 180:
			var q=Vector2(fposmod(i*181-a*115,1280),fposmod(i*43+a*(430 if rain else 42),720))
			if rain: draw_line(q,q+Vector2(-7,26),Color("ecf3f677"),1,true)
			else:draw_circle(q,3,LIGHT)
	if night>0.1 or s.weather==3:
		for i in 48:
			var q=Vector2(240+(i*83)%810+sin(a+i)*18,124+(i*47)%440+cos(a+i)*14)
			draw_circle(q,7,Color(1,1,0.5,0.12))
			draw_circle(q,2.5,Color(1,1,0.5,0.6+0.4*sin(a*2+i)))

func _draw():
	hits.clear()
	environment()
	if g.panel in ["title","slots"]:arrival()
	elif g.panel=="plant":card()
	elif g.panel=="":
		hud()
	else:
		draw_rect(Rect2(0,0,1280,720),Color("18353488"))
		box(194,68,892,584)
		label(name_of(titles[g.panel]),226,116,355,33,TEAL,true)
		if g.slot:
			icon("coin",848,115,36)
			label(int(f.s.coins),872,114,125,23,INK,true)
		btn("close","×",1010,91,48,46,SOFT)
		draw_rect(Rect2(230,152,818,3),SOFT)
		content()
	if g.ttl>0:
		box(419,14 if g.panel!="" else 90,442,48,TEAL)
		label(g.toast,426,38 if g.panel!="" else 114,428,20,LIGHT)

func arrival():
	draw_texture_rect(g.world.tex("arrival"),Rect2(0,0,1280,720),false)
	var picking=g.panel=="slots"
	var width=536 if picking else 460
	for j in 90:
		draw_rect(Rect2(j*7,0,7.2,720),Color(.985,.959,.87,.88*clampf((width+146-j*7)/235.0,0,1)))
	label(t("潮 芽 岛","潮 芽 島","Tidebud"),53,148 if picking else 206,347,80,TEAL,true)
	draw_rect(Rect2(398,108 if picking else 166,33,52),Color("ab4935"))
	label(t("春","春","春"),398,134 if picking else 192,33,23,LIGHT)
	label("T  I  D  E  B  U  D",71,220 if picking else 285,344,18,LINE)
	if picking:
		for i in 3:
			var d=g.slots[i]
			var y=265+i*104
			var rect=Rect2(55,y,419,88)
			var hot=rect.has_point(get_local_mouse_position())
			draw_rect(rect,TEAL if hot else Color("fff9eccc"))
			draw_rect(rect,LINE,false,1)
			var c=LIGHT if hot else TEAL
			label("0%d"%(i+1),62,y+43,67,30,c)
			draw_line(Vector2(134,y+15),Vector2(134,y+73),LINE)
			var title=[t("桃溪","桃溪","Peach Brook"),t("松屿","松嶼","Pine Isle"),t("听雨","聽雨","Soft Rain")][i]
			var desc=t("新存档  ·  开垦第一块田","新存檔  ·  開墾第一塊田","New save · Till your first plot")
			if d.has("err"):desc=t("存档无法读取","存檔無法讀取","Unavailable")
			elif d.size():desc=t("第 %d 天    ·    %d 金    ·    收获 %d","第 %d 天    ·    %d 金    ·    收穫 %d","Day %d    ·    %d G    ·    %d picks")%[1+int(d.age/f.rules.day),d.coins,d.count]
			label(title,144,y+28,266,23,c,true)
			label(desc,144,y+60,266,17,c)
			label("›",419,y+43,42,27,c)
			hits.append([rect,"open/"+str(i+1)])
		chip("close",t("返回","返回","Back"),55,590,127,40)
	else:
		chip("slots",t("入  岛","入  島","Set sail"),88,369,306,61,true)
		chip("settings",name_of(titles.settings),88,450,147,45)
		chip("quit",t("退出游戏","退出遊戲","Exit"),247,450,147,45)
	label("v0.5.5",59,676,121,16,LINE)

func quantity_panel():
	var i=g.purchase
	var n=g.quantity
	var limit=g.limit()
	art(i,true,500,246,128)
	label(name_of(f.plants[i]),576,215,307,30,TEAL,true)
	label(t("可买 %d 粒","可買 %d 粒","Up to %d seeds")%limit,576,268,307,20,LINE)
	chip("adjust/-1","−",350,336,52,44)
	chip("adjust/1","+",878,336,52,44)
	var x=433+414.0*(n-1)/maxi(1,limit-1)
	draw_line(Vector2(433,358),Vector2(847,358),SOFT,7)
	draw_line(Vector2(433,358),Vector2(x,358),TEAL,7)
	draw_circle(Vector2(x,358),13,TEAL)
	draw_circle(Vector2(x,358),8,GOLD)
	label("%d   ×   %d G     =     %d G"%[n,f.plants[i][3],n*f.plants[i][3]],330,444,620,29,TEAL,true)
	chip("shop",t("返回","返回","Back"),361,532,209,54)
	chip("confirm_buy",t("确认购买","確認購買","Buy seeds"),595,532,324,54,true)

func hud():
	var s=f.s
	if g.small:
		btn("small","↗",1136,20,118,92,PAPER,"",50)
		btn("opt/mute/0","♪" if not g.conf.mute else "×",1000,20,114,92,PAPER,"",42)
		box(24,20,300,86)
		icon("coin",76,63,64)
		label(int(s.coins),114,64,190,42)
		return
	var w=f.weather[int(s.weather)]
	box(22,18,275,106,Color("f7efddf5"))
	icon("detail"+str(8+int(s.weather)) if s.weather<5 else "season"+str(int(s.weather)-2),61,55,58)
	label(t("第 %d 天","第 %d 天","Day %d")%(1+int(s.age/f.rules.day))+"   ·   "+name_of(w)+" · "+[t("晨","晨","Dawn"),t("昼","晝","Day"),t("夜","夜","Night")][f.phase()],92,41,190,22,TEAL,true)
	label("%d°C    %s %d%%    %s %d%%"%[w[3],t("湿","濕","RH"),w[4],t("光","光","Lux"),w[5]],88,69,200,16)
	var seconds=f.forecast_seconds()
	label(t("预报","預報","Next")+"   ·   "+name_of(f.weather[int(s.forecast)])+"   %02d:%02d"%[int(seconds/60),seconds%60],31,102,257,18,TEAL,true)
	box(953,18,165,56,Color("f7efddf5"))
	icon("coin",985,46,37)
	label(int(s.coins),1005,46,101,24,INK,true)
	btn("small","↘",1134,18,55,56)
	btn("pause","Ⅱ",1203,18,55,56)
	var names=[t("背包","背包","Bag"),t("商店","商店","Shop"),t("建设","建設","Build"),t("宠物","寵物","Pets"),t("图鉴","圖鑑","Journal"),t("成就","成就","Goals"),t("设置","設定","Options")]
	var icons=["bag","tile8","tools","pet0","book","scroll","gear"]
	for i in 7:
		var action=["bag","shop","build","pets","book","ach","settings"][i]
		var x=312+i*95
		var active=(i==0 and g.mode=="sow") or (i==2 and g.mode in ["build","move","rotate","remove"])
		var hot=Rect2(x,620,85,88).has_point(get_local_mouse_position())
		var y=613 if hot or active else 620
		hits.append([Rect2(x,y,85,708-y),action])
		box(x,y,85,88,Color("fff9eb") if hot else Color("f4ecdbf5"),Color("9f4129") if active else LINE)
		icon(icons[i],x+42,y+32,48)
		draw_rect(Rect2(x+10,y+57,65,24),Color("a64630") if active else Color("dcc6a777"))
		label(names[i],x+6,y+69,73,19,LIGHT if active else INK,true)
	var actions=[t("一键种植","一鍵種植","Plant all"),t("一键浇水","一鍵澆水","Water all"),t("一键收割","一鍵收割","Harvest all"),t("一键铲除","一鍵剷除","Clear wilted")]
	for i in 4:
		var rect=Rect2(1142,297+i*48,116,43)
		var hot=rect.has_point(get_local_mouse_position())
		draw_rect(rect,TEAL if hot else Color("fcf4e1d9"))
		draw_rect(Rect2(rect.position,Vector2(3,43)),LINE)
		label(actions[i],1144,318+i*48,112,17,LIGHT if hot else TEAL,true)
		hits.append([rect,["batch/sow","batch/water","gather","batch/clear"][i]])
	var k=f.key(g.world.cursor)
	var tile=s.tiles.get(k,{})
	var hint=t("点击植株照料  ·  一键种植优先红、黄、紫、蓝","點擊植株照料  ·  一鍵種植優先紅、黃、紫、藍","Click to tend · Plant all uses rarest seeds first")
	if g.world.hover and f.block(g.world.cursor)>=0 and tile.is_empty():
		hint=t("点击解锁田区  ·  25 格","點擊解鎖田區  ·  25 格","Click to unlock 25 beds")
	if g.world.hover and tile.has("crop"):
		var state=[t("种子","種子","Seed"),t("发芽","發芽","Sprout"),t("生长","生長","Growing"),t("成熟","成熟","Ripe"),t("枯萎 · 点击清理","枯萎 · 點擊清理","Wilted · Click to clear")][f.stage(tile)]
		hint=name_of(f.plants[int(tile.crop)])+"   "+state+"   "+(traits(int(tile.mask)) if f.stage(tile)>=3 else "%d%%"%int(tile.growth*100))
	if g.mode=="sow":
		hint=name_of(f.plants[g.seed_id])+"  ×%d"%f.stock(f.seed_key(g.seed_id,g.seed_rank))+t("   Esc 重新选种","   Esc 重新選種","   Esc to choose")
	elif g.mode=="transplant":hint=t("选择空田移植","選擇空田移植","Choose an empty bed")
	elif g.mode!="farm":
		hint={"shovel":t("铲除枯株","剷除枯株","Remove wilted plants"),"build":name_of(f.items[g.build_id]),"move":t("移动","移動","Move"),"rotate":t("旋转","旋轉","Rotate"),"remove":t("拆除","拆除","Remove")}[g.mode]+t("   ·   右键结束","   ·   右鍵結束","   ·   Right click to finish")

	box(415,21,450,43,Color("263c34dc"),Color("a98f69"))
	label(hint,422,43,436,18,LIGHT,true)

func traits(mask):
	var names=[]
	for j in f.mutations.size():
		if mask&(1<<j):names.append(name_of(f.mutations[j]))
	return " ".join(names)

func automation_settings():
	var rows=[
		[t("自动灌溉","自動灌溉","Irrigation"),t("喷灌器为全岛作物供水","噴灌器為全島作物供水","Sprinkler waters the whole island"),5],
		[t("自动收割","自動收割","Harvest"),t("收割机或栗团猫将成熟作物送入货箱","收割機或栗團貓將成熟作物送入貨箱","Harvester or cat sends ripe crops to crates"),6],
		[t("自动铲除","自動剷除","Clear"),t("松土机只清理自动收割留下的枯株","鬆土機只清理自動收割留下的枯株","Tiller clears only auto-harvested plants"),11],
		[t("自动补种","自動補種","Replant"),t("自动铲除后用同品种蓝种补种","自動剷除後用同品種藍種補種","Use common seeds after automatic clearing"),11],
		[t("缺种自动购买","缺種自動購買","Buy seeds"),t("补种时库存不足，按商店价扣除金币","補種時庫存不足，按商店價扣除金幣","Spend coins at shop prices if seeds run out"),-1],
		[t("自动运输","自動運輸","Transport"),t("运货车将货箱里的作物送往待售区","運貨車將貨箱裡的作物送往待售區","Cart transfers crates to the sale queue"),7],
		[t("自动出售","自動出售","Sell"),t("售货亭卖出待售区内的全部作物","售貨亭賣出待售區內的全部作物","Stall sells all queued crops"),8]]
	var machines=f.machines()
	for i in rows.size():
		var row=rows[i]
		var key=f.AUTO_KEYS[i]
		var y=226+51*i
		var on=f.s[key]
		var missing=not machines.has(row[2]) and not (key=="harvest" and f.s.pets[1]==0)
		var note=t("缺设施","缺設施","Missing") if missing else ""
		if key in ["auto","buy_seed"] and not f.s.clear:note=t("需开铲除","需開剷除","Clear off")
		if key=="buy_seed":note="" if f.s.clear and f.s.auto else t("补种未启用","補種未啟用","Replant off")
		draw_rect(Rect2(230,y,818,47),LIGHT if i%2==0 else Color("efe6d2"))
		icon("coin" if row[2]<0 else ("c0_0" if key=="auto" else "tile%d"%row[2]),257,y+23,38)
		label(row[0],280,y+23,142,20,TEAL,true)
		label(row[1],425,y+23,384,17)
		label(note,810,y+23,105,15,LINE)
		chip("automation/"+key,t("已开启","已開啟","On") if on else t("已关闭","已關閉","Off"),922,y+6,111,35,on)
	label(t("仅对当前岛屿生效，离线时沿用。关闭后仍可手动操作。","僅對目前島嶼生效，離線時沿用。關閉後仍可手動操作。","Applies to this island, including offline time. Manual actions remain available."),230,611,820,17,TEAL)

func content():
	var s=f.s
	match g.panel:
		"quantity":quantity_panel()
		"pause":
			btn("close",t("继续","繼續","Resume"),420,205,440,72,MINT)
			btn("title",t("保存并返回主菜单","儲存並返回主選單","Save & return to title"),420,311,440,72)
			btn("quit",t("保存并退出","儲存並退出","Save & exit"),420,417,440,72)
		"report":
			icon("tile7",640,229,110)
			label(t("离线 %d 分钟   ·   自动收获 %d 次","離線 %d 分鐘   ·   自動收穫 %d 次","%d min away   ·   %d auto harvests")%[int(g.report[0]/60),g.report[1]],240,342,800,27)
			label(t("金币变化","金幣變化","Coin change")+"  %+d"%g.report[2],300,416,680,31,TEAL,true)
			btn("close",t("回到岛上","回到島上","Return"),433,518,414,64,MINT)
		"settings":
			if g.slot:
				chip("settings_tab/0",t("常规","一般","General"),230,166,403,44,not automation)
				chip("settings_tab/1",t("自动化","自動化","Automation"),643,166,405,44,automation)
				if automation:
					automation_settings()
					return
			else:
				label(t("入岛后可设置本岛自动化","入島後可設定本島自動化","Enter an island to configure automation"),230,186,820,18,LINE)
			btn("opt/lang/1",["简体中文","繁體中文","English"][int(g.conf.lang)],293,233,336)
			btn("full",t("切换全屏","切換全螢幕","Toggle fullscreen"),652,233,336)
			for i in 3:
				var k=["music","sea","fx"][i]
				var y=303+62*i
				label([t("音乐","音樂","Music"),t("环境","環境","Ambience"),t("音效","音效","Effects")][i],273,y+22,189)
				btn("opt/"+k+"/-10","−",482,y,64)
				label(str(g.conf[k])+"%",560,y+22,201)
				btn("opt/"+k+"/10","+",784,y,64)
			btn("opt/pin/0",t("陪伴模式置顶","陪伴模式置頂","Pin companion")+status(g.conf.pin),293,506,336)
			btn("opt/mute/0",t("静音","靜音","Mute")+status(g.conf.mute),652,506,336)
			label("F11  ·  "+t("全屏     M  ·  陪伴     B  ·  背包     Esc  ·  暂停","全螢幕     M  ·  陪伴     B  ·  背包     Esc  ·  暫停","Fullscreen     M  ·  Mini     B  ·  Bag     Esc  ·  Pause"),230,578,820,19)
		"unlock":
			icon("season8",640,245,112)
			label(t("解锁第 %d 块田区","解鎖第 %d 塊田區","Unlock plot %d")%(s.level+2),240,337,800,29,TEAL)
			label(t("新增 25 格农田，下一次解锁的价格会提高。","新增 25 格農田，下一次解鎖的價格會提高。","Adds 25 beds. The next plot costs more.") if s.level<7 else t("最后 25 格农田","最後 25 格農田","Last 25 beds"),240,401,800)
			btn("expand",t("解锁","解鎖","Unlock")+"   %d G"%f.rules.expand[int(s.level)],440,484,400,65,GOLD,"coin")
		"shop":
			for i in 10:
				var a=f.plants[i]
				var info="   %d G   %d min"%[a[3],a[5]/60]
				if not f.unlock(i):info="   %d"%a[7]+t(" 次收获"," 次收穫"," picks")
				btn("buy/"+str(i),name_of(a)+info,234+i%2*414,177+int(i/2)*73,398,60,LIGHT if f.unlock(i) else SOFT,"c%d_4"%i)
			btn("bag",name_of(titles.bag),433,562,414,55,GOLD,"bag")
		"bag","produce":bag()
		"build": build()
		"pets": pets()
		"book","ach": book()

func status(on):return "   ✓" if on else "   —"


var selection=""
var filter_rank=-1
var sort_by=0
var species=0
var preview=0
const GRADES=["466a83","815787","966719","a44033"]

func rarity(r):
	return [t("蓝","藍","Blue"),t("紫","紫","Purple"),t("黄","黃","Gold"),t("红","紅","Red")][r]

func art(i,seed,x,y,d,mask=0):
	if seed:
		icon("season7",x,y,d)
		d*=.56
		y+=d*.19
	g.world.specimen(self,i,Vector2(x,y),d*(1.12 if mask&1 else 1.0),mask)

func tags(mask,x,y,width):
	var list=[]
	for j in f.mutations.size():
		if mask&(1<<j):list.append(j)
	var w=minf(94,width/maxi(1,list.size()))
	for j in list:
		draw_rect(Rect2(x,y,w-3,25),Color("526658"))
		label(name_of(f.mutations[j]),x,y+12,w-3,16,LIGHT)
		x+=w

var card_rect=Rect2()
func card():
	var tile=f.s.tiles.get(g.focus_tile,{})
	if not tile.has("crop"):
		g.close_panel()
		return
	var p=g.world.project(f.pos(g.focus_tile))*g.zoom+g.pan
	var x=clampf(p.x+55 if p.x<800 else p.x-440,20,875)
	var y=clampf(p.y-183,70,301)
	var i=int(tile.crop)
	var r=int(tile.rank)
	var state=f.stage(tile)
	card_rect=Rect2(x,y,385,352)
	box(x,y,385,352,Color("272e30f5"))
	if state==3:r=f.crop_grade(tile.mask)
	box(x+18,y+19,94,94,PAPER,Color(GRADES[r]))
	art(i,false,x+65,y+66,89,int(tile.mask))
	label(name_of(f.plants[i]),x+116,y+39,212,24,GOLD,true)
	btn("close","×",x+335,y+12,36,35)
	var status_name=[t("种子","種子","Seed"),t("发芽","發芽","Sprout"),t("生长","生長","Growing"),t("成熟","成熟","Ripe"),t("枯萎","枯萎","Wilted")][state]
	label(status_name+("   %ds"%tile.wet if tile.wet else ""),x+116,y+70,242,18,LIGHT)
	if state!=4:
		label((t("预计 ","預計 ","Est. ") if state<3 else "")+("%.1f"%[tile.mass/10.0])+t(" 斤"," 斤"," jin")+"   %d G"%f.price(f.product(tile)),x+116,y+99,242,19,GOLD)
	label(name_of(f.cultivars[i]),x+12,y+141,361,18,PAPER)
	if tile.mask:tags(int(tile.mask),x+22,y+164,344)
	elif state<3:label(t("成熟时揭晓变异","成熟時揭曉變異","Traits revealed at maturity"),x+18,y+178,349,17,MINT)
	draw_rect(Rect2(x+22,y+237,341,6),INK)
	if state!=4:draw_rect(Rect2(x+22,y+237,341*tile.growth,6),Color("7ecc9a"))
	var progress="%d%%"%int(tile.growth*100)
	if state==3:progress=t("收割前不会枯萎","收割前不會枯萎","Stays ripe until harvested")
	if state<3:
		var left=f.seconds_left(tile)
		progress+="    ≈ %02d:%02d"%[int(left/60),left%60]
	label(progress if state!=4 else t("铲除后可以重新播种","剷除後可以重新播種","Clear to sow again"),x+18,y+215,349,17,LIGHT)
	if state<4:btn("care/move",t("移植","移植","Move"),x+21,y+271,124,55,MINT)
	var index=maxi(0,state-2)
	btn("care/"+["water","pick","clear"][index],[t("浇水","澆水","Water"),t("收割","收割","Harvest"),t("铲除","剷除","Clear")][index],x+155,y+271,208,55,GOLD)

const PER_PAGE=40
var pages=1
var filters=false
var sale=false
var sale_ids=[]
var filter_mut=-1

func turn_page(step):
	if g.panel=="book" and tab in [0,4]:
		species=posmod(species+step,int(maxi(f.plants.size(),f.rules.journal_slots)))
	elif g.panel in ["bag","produce"]:
		page=posmod(page+step,pages)
		selection=""
		filters=false
		sale=false

func pager(x,y,current,total):
	chip("prev","‹",x,y,44,35)
	label("%d  /  %d"%[current+1,total],x+45,y+17,103,18,TEAL)
	chip("next","›",x+149,y,44,35)

func chip(action,text,x,y,w,h,active=false):
	var rect=Rect2(x,y,w,h)
	if action!="":hits.append([rect,action])
	var hot=rect.has_point(get_local_mouse_position())
	draw_rect(rect,TEAL if active else (Color("dfd7bc") if hot else Color("eae0cb")))
	draw_rect(rect,Color("99856880"),false,1)
	label(text,x+3,y+h*.5,w-6,18,LIGHT if active else TEAL,true)

func bag():
	var s=f.s
	var kind=int(g.panel=="produce")
	var seed=kind==0
	var cap=int(s.caps[kind])
	var cells=[]
	var inv=f.inventory(kind)
	sale_ids=[]
	var total=0
	for id in inv:
		var mask=0 if seed else int(id.get_slice(":",1))
		var r=f.grade(id) if seed else f.crop_grade(mask)
		if filter_rank>=0 and filter_rank!=r:continue
		if not seed and filter_mut>=0 and not mask&(1<<filter_mut):continue
		var n=inv[id]
		if not seed:
			sale_ids.append(id)
			total+=f.price(id)
		while n>0:
			cells.append([id,mini(n,f.rules.stack),r,int(id.get_slice(":",0)),mask,f.mutation_count(mask),cells.size()])
			n-=f.rules.stack
	if sort_by==1:
		cells.sort_custom(func(a,b):
			if a[2]!=b[2]:return a[2]>b[2]
			if a[5]!=b[5]:return a[5]>b[5]
			return a[6]<b[6])
	if sort_by==2:cells.sort_custom(func(a,b):return a[3]<b[3] if seed else f.price(a[0])>f.price(b[0]))
	pages=ceili((cap if filter_rank<0 and filter_mut<0 else maxi(1,cells.size()))/float(PER_PAGE))
	page=page%pages
	var items=cells.slice(page*PER_PAGE,(page+1)*PER_PAGE)
	var picked=[]
	for item in items:
		if selection==item[0]:picked=item
	if picked.is_empty() and items.size():
		picked=items[0]
		selection=picked[0]
	chip("bag",t("种子","種子","Seeds"),228,166,116,37,seed)
	chip("produce",t("作物","作物","Harvest"),347,166,116,37,not seed)
	label("%d / %d"%[f.used(kind),cap],468,184,102,17,LINE)
	chip("capacity/"+str(kind),"+6   %d G"%f.capacity_price(kind),576,166,120,37)
	chip("filters","◂" if filters else "▸",705,166,41,37,filters or filter_rank>=0 or sort_by>0 or filter_mut>=0)
	for j in PER_PAGE:
		var x=229+j%8*65
		var y=218+int(j/8)*65
		var rect=Rect2(x,y,60,60)
		if j>=items.size():
			draw_rect(rect,Color("82745516") if page*PER_PAGE+j<cap else Color("82745507"))
			draw_rect(rect,Color("90755324"),false,1)
			continue
		var cell=items[j]
		var id=cell[0]
		var selected=cell==picked
		draw_rect(rect,LIGHT if selected or rect.has_point(get_local_mouse_position()) else Color("f0e6cf"))
		draw_rect(rect,Color("9e532e") if selected else Color("bca884aa"),false,2 if selected else 1)
		hits.append([rect,("use/" if seed else "select/")+id])
		art(cell[3],seed,x+30,y+28,51,cell[4])
		if cell[5]>0:
			draw_circle(Vector2(x+11,y+11),9,Color(GRADES[cell[2]]).darkened(.22))
			label(cell[5],x+2,y+11,18,14,LIGHT,true)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(x+2,y+2),Vector2(x+15,y+2),Vector2(x+2,y+15)]),Color(GRADES[cell[2]]))
		if seed:
			draw_rect(Rect2(x+36,y+41,23,18),Color("31483ee8"))
			label(cell[1],x+36,y+50,23,14,LIGHT)
	draw_line(Vector2(759,166),Vector2(759,604),Color("b8a07799"))
	if filters:
		label(t("品质","品質","Grade"),777,189,267,20,TEAL,true)
		for r in range(-1,4):
			chip("filter/"+str(r),rarity(r) if r>=0 else t("全部","全部","All"),776+(r+1)*55,211,51,36,filter_rank==r)
		label(t("排序","排序","Sort"),777,277,267,20,TEAL,true)
		for j in 3:
			chip("sort/"+str(j),[t("默认","預設","Default"),t("品质","品質","Grade"),t("品种","品種","Species") if seed else t("售价","售價","Value")][j],776+j*92,298,87,36,sort_by==j)
		if not seed:
			for j in range(-1,f.mutations.size()):
				chip("mutation/"+str(j),name_of(f.mutations[j]) if j>=0 else t("全部变异","全部變異","All traits"),777+(j+1)%3*92,345+int((j+1)/3)*32,87,29,filter_mut==j)
		chip("filters",t("完成","完成","Done"),777,545,268,45,true)
	elif sale:
		label(t("出售清单","出售清單","Sale summary"),777,198,268,24,TEAL,true)
		label(t("当前筛选共 %d 株","目前篩選共 %d 株","%d matching crops")%sale_ids.size(),777,263,268)
		label("%d G"%total,777,322,268,31,LINE,true)
		chip("all",t("确认出售","確認出售","Confirm sale"),777,432,268,48,true)
		chip("review",t("取消","取消","Cancel"),777,493,268,43)
	elif picked.size():
		var i=picked[3]
		var r=picked[2]
		art(i,seed,910,237,132,picked[4])
		label(name_of(f.plants[i]),772,323,280,24,Color(GRADES[r]),true)
		label(name_of(f.cultivars[i]),768,356,291,16,INK)
		if seed:
			label(t("变异 ×%.1f   ·   %d 至 %d 条","變異 ×%.1f   ·   %d 至 %d 條","Mutations ×%.1f   ·   %d–%d")%[f.rules.boost[r],f.rules.minimum[r],f.rules.maximum[r]],773,401,276,18,TEAL)
			label(t("左键持种  ·  右键查看","左鍵持種  ·  右鍵查看","Left to plant · Right to inspect"),773,580,276,16,LINE)
			chip("use/"+selection,t("连续种植","連續種植","Plant seeds"),777,454,268,46,true)
			chip("seed_sale/"+selection,t("售出一粒","售出一粒","Sell one")+"   %d G"%(maxi(1,int(f.plants[i][3]/2))*(1+r)),777,510,268,41)
		else:
			tags(picked[4],774,380,273)
			label("%.1f"%[float(selection.get_slice(":",2))/10]+t(" 斤"," 斤"," jin")+"     ·     %d G"%f.price(selection),771,437,280,20,LINE,true)
			chip("sell/"+selection,t("出售这株","出售這株","Sell selected"),777,471,268,45,true)
			chip("review",t("批量出售","批量出售","Bulk sale")+"   ·   %d"%sale_ids.size(),777,528,268,41)
	else:label(t("暂无物品","暫無物品","No items"),777,344,268,20,LINE)
	if seed:
		chip("reserve",t("领取暂存","領取暫存","Claim seeds")+" (%d)"%s.reserve.size(),230,549,246,37)
		chip("shop",name_of(titles.shop),484,549,259,37)
	else:
		chip("claim",t("取回货物","取回貨物","Freight")+" (%d)"%[s.crate.size()+s.cargo.size()],230,549,143,37)
		chip("auto",t("自动补种","自動補種","Replant")+status(s.auto),379,549,135,37)
		chip("order",t("订单 · 普通","訂單 · 普通","Order · Plain ")+name_of(f.plants[f.order_crop()])+" ×3",520,549,223,37)
	pager(389,597,page,pages)

var category=0
func build():
	var groups=[[1],[2],[8,10],[5,6,7,11],[3,4,9]]
	var names=[t("道路","道路","Paths"),t("栅栏","柵欄","Fences"),t("建筑","建築","Buildings"),t("农机","農機","Machines"),t("景观","景觀","Garden")]
	for i in groups.size():
		btn("category/"+str(i),names[i],230+i*166,173,155,48,TEAL if category==i else LIGHT)
	var j=0
	for i in groups[category]:
		var x=233+206*j
		var a=f.items[i]
		btn("place/"+str(i),"",x,245,193,151)
		icon("tile"+str(i),x+96,299,89)
		label(name_of(a)+"   %d G"%a[3],x+6,365,181,20)
		j+=1
	for i in 3:
		btn("tool/"+["move","rotate","remove"][i],[t("移动","移動","Move"),t("旋转","旋轉","Rotate"),t("拆除 · 返半价","拆除 · 返半價","Remove · 50%")][i],230+i*277,432,265,50,MINT)
	label(t("可在田间通道和外围建设。点击带锁田区即可解锁。","可在田間通道和外圍建設。點擊帶鎖田區即可解鎖。","Build in lanes or along the perimeter. Click a locked plot to unlock."),232,527,816,19)
	label(t("收割机 → 运货车 → 售货亭。松土机清理自动收割后的枯株，可开启补种。","收割機 → 運貨車 → 售貨亭。鬆土機清理自動收割後的枯株，可開啟補種。","Harvester → cart → stall. A tiller clears machine harvests and enables replanting."),232,579,816,18)

func pets():
	var s=f.s
	for i in 3:
		var x=234+i*276
		box(x,184,258,404,LIGHT)
		icon("pet"+str(i),x+129,269,128)
		label(name_of(f.pets[i]),x+6,355,246,25,TEAL,true)
		label("★".repeat(i+1)+"   Lv."+str(int(s.xp[i])+1),x+6,398,246)
		label([t("全岛生长 +%d%%","全島生長 +%d%%","Growth +%d%%")%(12+s.xp[i]*2),t("每 %d 秒收割","每 %d 秒收割","Harvest / %ds")%(60-10*s.xp[i]),t("每分钟 +%d 金","每分鐘 +%d 金","+%d G / min")%(3+s.xp[i])][i],x+6,448,246)
		if i!=1:
			label(t("每种变异 +%.1f%%","每種變異 +%.1f%%","Each trait +%.1f%%")%(0.3+s.xp[i]*0.1) if i==0 else t("售价 +%d%%","售價 +%d%%","Prices +%d%%")%(10+2*s.xp[i]),x+6,477,246,17,TEAL)
		var msg=t("孵化","孵化","Hatch")+"  %d G"%f.pets[i][3]
		if s.pets[i]>0: msg="%ds"%s.pets[i]
		if s.pets[i]==0: msg=t("培养","培養","Train")+"  %d G"%(40*(1+s.xp[i])) if s.xp[i]<5 else "MAX"
		btn("pet/"+str(i),msg,x+19,502,220,58,GOLD)

func book():
	var ach=g.panel=="ach"
	if not ach:
		for i in 5:
			btn("tab/"+str(i),[t("植物","植物","Plants"),t("变异","變異","Traits"),t("宠物","寵物","Pets"),t("天气","天氣","Weather"),t("种子","種子","Seeds")][i],235+i*164,174,155,47,MINT if i==tab else LIGHT)
		if tab in [0,4]:
			var count=maxi(f.plants.size(),f.rules.journal_slots)
			pager(543,595,species,count)
			if species>=f.plants.size():
				label(t("待发现的品种","待發現的品種","Undiscovered species"),240,400,800,28,LINE)
				return
			var i=species
			art(i,tab==4,366,334,176,preview if tab==0 else 0)
			label(name_of(f.plants[i]),234,451,266,26,TEAL,true)
			label(name_of(f.cultivars[i]),230,487,280,16)
			for j in 5:icon("c%d_%d"%[i,[0,1,2,4,3][j]],256+j*54,543,51)
			if tab==0:
				for j in f.mutations.size():
					var x=515+j%4*133
					var y=242+int(j/4)*72
					var logged=f.s.seen.has("trait%d_%d"%[i,j])
					var cell=Rect2(x,y,127,67)
					hits.append([cell,"preview/"+str(j)])
					var chosen=(preview&(1<<j))!=0
					draw_rect(cell,MINT if chosen else (LIGHT if logged or cell.has_point(get_local_mouse_position()) else Color("e9dfc9")))
					if chosen:draw_rect(cell,TEAL,false,2)
					art(i,false,x+34,y+33,66 if j==0 else 56,1<<j)
					label(name_of(f.mutations[j]),x+64,y+23,61,16,TEAL,true)
					label("×%d"%f.mutations[j][3]+status(logged),x+64,y+45,61,14,LINE)
				label(t("点击变异叠加预览  ·  ✓ 已收集","點擊變異疊加預覽  ·  ✓ 已收集","Click to combine · ✓ Collected"),512,555,396,16,TEAL)
				chip("preview/-1",t("重置","重設","Reset"),921,536,117,37)
			else:
				for r in 4:
					var y=247+r*72
					draw_rect(Rect2(515,y,515,62),LIGHT)
					label(rarity(r)+status(f.s.seen.has("seed"+f.seed_key(i,r))),521,y+31,104,19,Color(GRADES[r]),true)
					label(t("同级 %.1f%%   ·   升级 %.1f%%   ·   变异 %d–%d","同級 %.1f%%   ·   升級 %.1f%%   ·   變異 %d–%d","Same %.1f%% · Higher %.1f%% · Traits %d–%d")%[100*f.rules.return_seed[r],100*f.rules.upgrade_seed[r],f.rules.minimum[r],f.rules.maximum[r]],623,y+31,400,17)
				label(t("铲除枯株时获得种子的概率","剷除枯株時獲得種子的機率","Seed chances when clearing wilted crops"),520,549,500,18)
			if f.unlock(i):chip("shop",t("种子铺","種子舖","Seed shop")+"   %d G"%f.plants[i][3],258,588,219,39)
			return
	var a=4 if ach else tab
	var rows=[f.plants,f.mutations,f.pets,f.weather,f.achievements][a]
	for i in rows.size():
		var seen=f.s.seen.has(["c","m","p","w","a"][a]+str(i))
		var x=234+i%2*415
		var y=237+int(i/2)*(41 if a==1 else 62)
		box(x,y,400,36 if a==1 else 51,MINT if seen else LIGHT)
		var text=name_of(rows[i])+status(seen)
		if a==1:text+="   ×%d   "%rows[i][3]+(name_of(f.weather[f.rules.mutation_weather[i]])+" ↑   " if f.rules.mutation_weather[i]>=0 else "")+"%.1f%%"%(100*f.chance(i))

		label(text,x+7,y+(18 if a==1 else 25),386,18)
	var note=""
	if a==1:note=t("成熟时独立判定，可叠加。晨间偏晨露，白天偏赤焰，夜间偏星砂。","成熟時獨立判定，可疊加。晨間偏晨露，白天偏赤焰，夜間偏星砂。","Traits stack at maturity. Dawn favors Dew, day Ember, night Stardust.")
	if ach:note=t("收获 %d 次    ·    总收入 %d G","收穫 %d 次    ·    總收入 %d G","Harvests %d    ·    Earned %d G")%[f.s.count,f.s.earned]
	if a in [0,1,4]: label(note,230,586,820,20)
