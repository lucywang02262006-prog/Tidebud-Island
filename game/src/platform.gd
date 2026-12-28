extends RefCounted
# Steam Auto-Cloud syncs island*.sav externally. Optional GodotSteam singleton.
var api
var awarded={}
func start():
	if Engine.has_singleton("Steam"):
		var steam=Engine.get_singleton("Steam")
		if steam.has_method("steamInitEx") and steam.call("steamInitEx").get("status",-1)==0:
			api=steam

func sync(seen):
	if api==null: return
	api.call("run_callbacks")
	for i in 8:
		var k="a"+str(i)
		if seen.has(k) and not awarded.has(k):
			if api.call("setAchievement","TIDEBUD_"+str(i)) and api.call("storeStats"):
				awarded[k]=true

