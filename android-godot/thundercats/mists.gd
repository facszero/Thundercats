extends RefCounted

const LAND = preload("res://thundercats/mists-panorama.webp")
const GUIDE = preload("res://thundercats/pumm-guide.webp")
const FALLEN_LOG = preload("res://thundercats/mists-log.webp")
const FORK := 1680.0
const EXIT := 13860.0
const CAMERA_END := EXIT-830.0
const PANORAMA_WIDTH := CAMERA_END+1280.0
const GUIDE_X := FORK-195.0
const LOG_WIDTH := 152.0
const LOG_HEIGHT := 44.0
const LOG_RADIUS := LOG_WIDTH/2
const ROOTS := [Vector2(2510,1),Vector2(3440,0),Vector2(4040,2),Vector2(5520,1),Vector2(7190,0),Vector2(8360,2),Vector2(10230,1),Vector2(11820,2)]
var camera := 0.0
var time := 0.0
var branch := -1
var ambush := false
const CLEARINGS := [3710,5940,8110,10640,12110]
var clearing := 0
var rear_guard := false
var grace := 0.0
var guide_fade := 0.0
var blocked := 0.0
var speech_time := 0.0
var balloon := StyleBoxFlat.new()

func _init():
	balloon.bg_color = Color("#fff6dc")
	balloon.border_color = Color("#302837")
	balloon.set_border_width_all(3)
	balloon.set_corner_radius_all(19)


func spawn(p,x: float,lane: int):
	var foe = p.RoadFoe.new(x,lane,false)
	foe.spacing = p.patrol.size()*9
	p.patrol.append(foe)

func can_enter_lane(p,target: int) -> bool:
	for root in ROOTS:
		if target==int(root.y) and absf(p.rider_x-root.x)<LOG_RADIUS and p.altitude<LOG_HEIGHT:
			blocked = 1.2
			return false
	return true

func advance(p,dt: float,axis: float):
	time += dt
	grace = maxf(0,grace-dt)
	blocked = maxf(0,blocked-dt)
	var before: float = p.rider_x
	var limit := EXIT
	if branch<0: limit = FORK
	elif ambush: limit = FORK+480
	elif rear_guard and not p.patrol.is_empty(): limit = EXIT-80
	var destination := clampf(before+axis*270*dt,70,limit)
	# Low fallen branches can be jumped or bypassed in another lane.
	for root in ROOTS:
		if (p.in_lane(int(root.y)) or p.lane==int(root.y)) and p.altitude<LOG_HEIGHT:
			if before<=root.x-LOG_RADIUS and destination>root.x-LOG_RADIUS:
				destination = root.x-LOG_RADIUS
				blocked = 1.2
			elif before>=root.x+LOG_RADIUS and destination<root.x+LOG_RADIUS:
				destination = root.x+LOG_RADIUS
				blocked = 1.2
	p.rider_x = destination
	var striking: bool = p.advance_foot_pose(dt,axis,before)
	var on_wood := false
	for root in ROOTS:
		if p.in_lane(int(root.y)) and absf(p.rider_x-root.x)<LOG_RADIUS and p.vertical_speed>=0 and p.altitude<=LOG_HEIGHT:
			p.altitude = LOG_HEIGHT
			p.grounded = true
			p.air_jump = true
			p.vertical_speed = 0
			on_wood = true
	if p.altitude>0 and p.grounded and not on_wood: p.grounded = false
	if branch<0 and p.rider_x>=FORK and p.lane!=1 and p.in_lane(p.lane):
		branch = p.lane
		ambush = true
		spawn(p,FORK+465,0)
		spawn(p,FORK-420,2)
		if branch==0: spawn(p,FORK+650,1)
	if branch>=0: guide_fade = minf(1,guide_fade+dt/0.85)
	if clearing<CLEARINGS.size() and p.rider_x>=CLEARINGS[clearing]:
		spawn(p,p.rider_x+570,clearing%3)
		spawn(p,p.rider_x-450,(clearing+1)%3)
		clearing+=1
	if not rear_guard and p.rider_x>=EXIT-680:
		rear_guard = true
		spawn(p,EXIT-140,2)
		spawn(p,EXIT+65,1)
	if p.update_foot_guards(dt,striking) and grace<=0:
		grace = 1
		p.hits+=1
	if ambush and p.patrol.is_empty(): ambush = false
	camera = clampf(p.rider_x-420,0,CAMERA_END)
	if branch<0 and absf(p.rider_x-GUIDE_X)<560:
		speech_time += dt

	if p.hits>=p.MAX_LIVES or p.rider_x>=EXIT:
		p.finish_mists(p.hits<p.MAX_LIVES)
	p.queue_redraw()

func paint(p):
	# Ground, props and actors use the same world-to-screen translation.
	var width := float(LAND.get_width())
	var first := floori(camera/width)
	for tile in range(first,first+2):
		var mirrored := tile%2==1
		p.draw_set_transform(Vector2(tile*width-camera+(width if mirrored else 0.0),34),0,Vector2(-1 if mirrored else 1,1))
		p.draw_texture_rect(LAND,Rect2(0,0,width,720),false)
	p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	# A few wisps only, behind the figures and the fighting lanes.
	for i in 8:
		var x := fposmod(241*i+time*(8+i%3)-camera*0.19,1620)-170
		p.draw_set_transform(Vector2(x,431+i%3*34),0,Vector2(1,0.055))
		p.draw_circle(Vector2.ZERO,108+i%4*24,Color(0.71,0.82,0.78,0.065))
	p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if guide_fade<1:
		var guide := Vector2(GUIDE_X-camera,p.GROUND_Y)
		var frame := 1 if speech_time>=2.0 else 0
		p.draw_texture_rect_region(GUIDE,Rect2(guide-Vector2(95,185.55),Vector2(190,190)),Rect2(frame*256,0,256,256),Color(1,1,1,1-guide_fade))
	for lane_index in 3:
		for root in ROOTS:
			if int(root.y)==lane_index:
				var feet := Vector2(root.x-camera,p.GROUND_Y+root.y*p.LANE_WIDTH)
				p.draw_set_transform(feet-Vector2(0,2),0,Vector2(1,0.09))
				p.draw_circle(Vector2.ZERO,LOG_WIDTH*0.43,Color(0.13,0.075,0.045,0.48))
				p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
				p.draw_texture_rect(FALLEN_LOG,Rect2(feet-Vector2(LOG_WIDTH/2,LOG_HEIGHT),Vector2(LOG_WIDTH,LOG_HEIGHT)),false)
		for foe in p.patrol:
			if roundi(foe.y)!=lane_index: continue
			var frame := int(absf(foe.x)/24)%2
			if foe.punch>=0.22: frame = 2
			if foe.z>=0: frame = 3 if foe.z<0.32 else 4
			p.draw_enemy(Vector2(foe.x-camera,p.GROUND_Y+foe.y*p.LANE_WIDTH),0,frame,1-smoothstep(0.48,0.75,foe.z),foe.heading)
		if lane_index==roundi(p.lane_depth/p.LANE_WIDTH):
			var feet := Vector2(p.rider_x-camera,p.GROUND_Y+p.lane_depth)
			p.draw_set_transform(feet,0,Vector2(1,0.18))
			p.draw_circle(Vector2.ZERO,33,Color(0.04,0.09,0.09,0.43))
			p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
			if grace<=0 or fmod(grace,0.16)<0.11: p.draw_rider(feet-Vector2(0,p.altitude),p.facing)
	if p.mode=="mists" and branch<0 and speech_time>0 and absf(p.rider_x-GUIDE_X)<560:
		draw_speech(p,Vector2(GUIDE_X-camera,p.GROUND_Y-175))
	var hint := "Seguí la senda hasta el claro."
	if p.rider_x>750 and branch<0: hint = "Elegí la senda de arriba o la de abajo al llegar al claro."
	if branch>=0: hint = "Buscá la salida entre las piedras del bosque."
	if ambush: hint = "¡Es una trampa! Los mutantes te rodean." if branch==0 else "Viste la emboscada desde abajo. Abrite paso entre los centinelas."
	if blocked>0: hint = "Saltá el tronco caído o rodealo por otro carril."
	if rear_guard and not p.patrol.is_empty(): hint = "Los últimos centinelas vigilan la salida."
	p.draw_rect(Rect2(0,0,1280,76),Color(0.045,0.075,0.10,0.92))
	p.caption(Vector2(30,46),"Nivel 7 · Bosque de las Nieblas   /   "+p.HEROES[p.hero],26)
	p.stage_status="%d%%" % int(100*p.rider_x/EXIT)
	p.caption(Vector2(1030,50),p.lives_text(),21)
	if p.mode=="mists_done":
		p.draw_rect(Rect2(246,205,788,343),Color("#152328"))
		p.caption(Vector2(304,288),"El guía se perdió en la niebla." if p.hits<p.MAX_LIVES else "Se agotaron las vidas",32)
		if p.hits<p.MAX_LIVES: p.caption(Vector2(304,335),"¿Cómo sabía Pumm-Ra dónde esperaban los mutantes?",22)

func draw_speech(p,head: Vector2):
	var words := "¡Saludos, viajero!" if speech_time<2.0 else "El atajo es por arriba."
	var font := ThemeDB.fallback_font
	var width := ceilf(font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x)+38
	var box := Rect2(clampf(head.x-width*0.54,12,1268-width),head.y-87,width,55)
	var tip := head+Vector2(-3,0)
	var base_x := clampf(head.x,box.position.x+23,box.end.x-23)
	p.draw_style_box(balloon,box)
	var tail := PackedVector2Array([Vector2(base_x-15,box.end.y-4),tip,Vector2(base_x+8,box.end.y-4)])
	p.draw_colored_polygon(tail,balloon.bg_color)
	p.draw_polyline(tail,balloon.border_color,3,true)
	p.draw_string(font,box.position+Vector2(19,36),words,HORIZONTAL_ALIGNMENT_LEFT,-1,24,balloon.border_color)
