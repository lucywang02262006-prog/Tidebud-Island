extends SceneTree

func _initialize():
	var dir=ProjectSettings.globalize_path("res://")+"/../.build/atlas/"
	var groups=[["well","stone","wild","tuft"],["bloom","winter","autumn","spring"],["fruit","sail","pier","cottage"]]
	for file in DirAccess.get_files_at(dir):
		var img=Image.load_from_file(dir+file)
		print(file.left(10),img.get_size(),img.get_format())
		if file.begins_with("exec-9e77"):
			img.save_png("res://scenery/lawn.png")
			var rows={}
			for y in range(-7,8):
				var row=[]
				for x in range(-10,11):
					var good=true
					for dx in [-16,0,16]:
						for dy in [-16,0,16]:
							var c=img.get_pixel(roundi(img.get_width()*0.48+(x*32+dx)/0.84),roundi(img.get_height()*0.49+(y*32+dy)/0.84))
							if c.g<=c.r or c.b>0.6 or c.a<0.7:good=false
					if good:row.append(x)
				rows[str(y)]=row
			var out=FileAccess.open("res://data/lawn.json",FileAccess.WRITE)
			out.store_string(JSON.stringify(rows,"  "))
			print(rows)
			continue
		var names=groups[0 if file.begins_with("exec-92") else (1 if file.begins_with("exec-a5") else 2)]
		var size=img.get_size()/2
		for i in 4:
			var part=img.get_region(Rect2i(Vector2i(i%2,i/2)*size,size))
			var mask=BitMap.new()
			mask.create_from_image_alpha(part,0.5)
			var rect=mask.convert_to_image().get_size()
			var used=Rect2i()
			for poly in mask.opaque_to_polygons(Rect2i(Vector2i.ZERO,rect),1):
				var r=Rect2i(Rect2(poly[0],Vector2.ZERO))
				for point in poly:r=r.expand(Vector2i(point))
				if r.get_area()>300:used=r if not used.has_area() else used.merge(r)
			print(names[i],used)
			part.get_region(used.grow(3)).save_png("res://scenery/"+names[i]+".png")
	quit()

