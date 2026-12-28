extends RefCounted

const VERSION=5
var plant_count=JSON.parse_string(FileAccess.get_file_as_string("res://data/plants.json")).size()
var root="user://island"
var error=""

func path(slot):
	return root+str(slot)+".sav"

func read_file(p):
	if not FileAccess.file_exists(p): return {}
	var parser=JSON.new()
	if parser.parse(FileAccess.get_file_as_string(p))!=OK: return {}
	var a=parser.data
	if not a is Dictionary: return {}
	if int(a.get("version",0))>VERSION:
		error="future"
		return {}
	if a.get("version")==1 and a.get("data") is Dictionary:
		a.data["auto"]=true
		a.data["genes"]=[0,0,0,0,0,0,0,0,0,0]
		return a.data
	var payload=a.get("payload","")
	if not payload is String or payload.sha256_text()!=a.get("digest"): return {}
	var d=JSON.parse_string(payload)
	if not d is Dictionary or not d.has_all(["tiles","last","seeds","coins","seed","seen","bag","age","level","pets","xp","cargo","crate","count","order","earned","genes","auto","weather"]): return {}
	for key in ["seeds","genes","pets","xp"]:
		if not d[key] is Array:return {}
		if key in ["pets","xp"]:
			if d[key].size()!=3:return {}
		elif d[key].size()<10 or d[key].size()>plant_count:return {}
	for key in ["tiles","bag","crate","cargo","seen"]:
		if not d[key] is Dictionary: return {}
	if not int(d.level) in range(9) or not int(d.weather) in range(9):return {}
	if a.version>=5 and (not d.has("forecast") or int(d.forecast) not in range(9)):return {}
	if a.version>=4:
		if not d.has_all(["serial","rare"]) or not d.rare is Dictionary:return {}
		for id in d.bag:
			if id.split(":").size()!=5 or d.bag[id]!=1:return {}
	if a.version>=3:
		if not d.has_all(["blocks","caps","reserve"]) or not d.caps is Array or d.caps.size()!=2 or not d.reserve is Dictionary:return {}
		if not (int(d.blocks)&16) or int(d.blocks)>511 or String.num_int64(int(d.blocks),2).count("1")!=int(d.level)+1:return {}
	for tile in d.tiles.values():
		if not tile is Dictionary or not tile.has_all(["id","r"]) or not int(tile.id) in range(12):return {}
		if tile.has("crop") and (not int(tile.crop) in range(plant_count) or not tile.has_all(["growth","wet","mask","left","gene"])):return {}
	return d

func read_slot(slot):
	error=""
	var p=path(slot)
	var d=read_file(p)
	if d.is_empty() and error=="":
		d=read_file(p+".tmp")
		if d.is_empty(): d=read_file(p+".bak")
		if d.is_empty() and (FileAccess.file_exists(p) or FileAccess.file_exists(p+".bak")): error="broken"
	return d

func write_slot(slot,data):
	var p=path(slot)
	var tmp=p+".tmp"
	var f=FileAccess.open(tmp,FileAccess.WRITE)
	if f==null: return false
	var raw=JSON.stringify(data,"",false,true)
	f.store_string(JSON.stringify({"version":VERSION,"payload":raw,"digest":raw.sha256_text()}))
	f.flush()
	f.close()
	if read_file(tmp).is_empty(): return false
	if not read_file(p).is_empty():
		if DirAccess.rename_absolute(p,p+".bak")!=OK: return false
	return DirAccess.rename_absolute(tmp,p)==OK
