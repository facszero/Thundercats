extends RefCounted

const GUIDE = preload("res://thundercats/pumm-guide.webp")
var camera := 0.0
var time := 0.0
var grace := 0.0
var balloon := StyleBoxFlat.new()

func _init():
	balloon.bg_color = Color("#fff6dc")
	balloon.border_color = Color("#302837")
	balloon.set_border_width_all(3)
	balloon.set_corner_radius_all(19)

func walk(p,dt: float,axis: float,left: float,right: float) -> bool:
	time += dt
	grace = maxf(0,grace-dt)
	var before: float = p.rider_x
	p.rider_x = clampf(before+axis*270*dt,left,right)
	return p.advance_foot_pose(dt,axis,before)

func hit_player(p):
	if grace<=0:
		p.hits+=1
		grace=1.1

func guard(p,x: float,lane: int):
	var foe = p.RoadFoe.new(x,lane,false)
	foe.spacing = 10*p.patrol.size()
	p.patrol.append(foe)

func in_reach(p,x: float,lane: int) -> bool:
	var dx: float = (x-p.rider_x)*p.facing
	return dx>=-20 and dx<p.STRIKE_REACH[p.hero] and p.in_lane(lane) and p.altitude<95

func figures(p,lane: int,height := 0.0):
	for foe in p.patrol:
		if roundi(foe.y)!=lane: continue
		var pose := int(absf(foe.x)/24)%2
		if foe.punch>=0.22: pose=2
		if foe.z>=0: pose=3 if foe.z<0.32 else 4
		p.draw_enemy(Vector2(foe.x-camera,p.GROUND_Y+foe.y*p.LANE_WIDTH),2,pose,1-smoothstep(0.48,0.75,foe.z),foe.heading)
	if lane==roundi(p.lane_depth/p.LANE_WIDTH):
		var feet := Vector2(p.rider_x-camera,p.GROUND_Y+p.lane_depth-height)
		shadow(p,feet,32)
		if grace<=0 or fmod(grace,0.16)<0.11: p.draw_rider(feet-Vector2(0,p.altitude),p.facing)

func shadow(p,feet: Vector2,width: float):
	p.draw_set_transform(feet,0,Vector2(1,0.18))
	p.draw_circle(Vector2.ZERO,width,Color(0.09,0.06,0.10,0.48))
	p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func speech(p,head: Vector2,words: String):
	if head.x<24 or head.x>1256: return
	var font := ThemeDB.fallback_font
	var width := ceilf(font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x)+38
	var box := Rect2(clampf(head.x-width/2,12,1268-width),maxf(100,head.y-77),width,50)
	p.draw_style_box(balloon,box)
	var x := clampf(head.x,box.position.x+22,box.end.x-22)
	var tail := PackedVector2Array([Vector2(x-13,box.end.y-3),head,Vector2(x+9,box.end.y-3)])
	p.draw_colored_polygon(tail,balloon.bg_color)
	p.draw_polyline(tail,balloon.border_color,3,true)
	p.draw_string(font,box.position+Vector2(19,33),words,HORIZONTAL_ALIGNMENT_LEFT,-1,24,balloon.border_color)

func hud(p,title: String,hint: String,progress: String,result: String):
	p.draw_rect(Rect2(0,0,1280,76),Color(0.06,0.06,0.10,0.93))
	p.caption(Vector2(30,46),title+"   /   "+p.HEROES[p.hero],26)
	p.stage_status=progress
	p.caption(Vector2(1030,50),p.lives_text(),21)
	if p.mode=="chapter_done":
		p.plate(232,214,816,330,"#e9a547")
		p.plate(235,217,810,324,"#151425")
		p.label(310,316,result.to_upper() if p.hits<p.MAX_LIVES else "SE AGOTARON LAS VIDAS",32,"#fff1c4",660)
