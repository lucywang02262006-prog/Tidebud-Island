extends SceneTree
# Separate the four-by-four illustrations into game sprites, keying paper on the botanical plate.
func _initialize():
	var folder=ProjectSettings.globalize_path("res://ink/")
	for name in ["herbs","things","detail"]:
		var source=Image.load_from_file(folder+"../../.build/ink_source/"+name+".png")
		var half=source.get_size()/4
		for i in 16:
			var img=source.get_region(Rect2i(Vector2i(i%4,i/4)*half,half))
			for y in half.y:
				for x in half.x:
					var color=img.get_pixel(x,y)
					var alpha=color.a
					if name=="herbs":alpha=1.0-smoothstep(0.91,0.977,minf(color.r,minf(color.g,color.b)))
					else:alpha=smoothstep(0.23,0.75,alpha)
					color.a=alpha
					img.set_pixel(x,y,color)
			img.fix_alpha_edges()
			img.save_png(folder+name+str(i)+".png")
	quit()

