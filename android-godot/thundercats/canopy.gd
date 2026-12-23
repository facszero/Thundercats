extends RefCounted

const TRUNK = preload("res://thundercats/kingdom-trunk.webp")
const FOREST = preload("res://thundercats/kingdom-forest.webp")
const BOUGH = preload("res://thundercats/kingdom-bough.webp")
const ROAD_END := 1680.0
const REST := Vector2(1850,373)
const END_X := 4710.0
const CASTLE = preload("res://thundercats/plundarr-castle.webp")
const MACHINE = preload("res://thundercats/plundarr-machine.webp")
const BRIDGE_START := 3555.0
const BRIDGE_SPAN := 640.0
var birds:Array=[]
var view_time := -1.0
var bridge_step := -1

# World-space landing surfaces. The high bough above the fork is a double-jump shortcut.
const BOUGHS := [
	Rect2(1190,530,270,65), Rect2(1490,455,225,68), Rect2(1740,373,250,85),
	Rect2(2040,309,245,70), Rect2(2330,235,220,66), Rect2(2620,159,215,58),
	Rect2(2045,132,305,66), Rect2(2420,64,295,68), Rect2(2880,78,265,69),
	Rect2(3175,8,400,92), Rect2(4185,11,206,74), Rect2(4420,-70,195,70), Rect2(4645,-140,405,95)
]
var camera := Vector2.ZERO
var resting_y := 618.0
var saved_fork := false
var foes := []
var sentries := {}
var road_open := true
var message_time := 0.0

func begin(p):
	p.walker = Vector2(140,p.GROUND_Y)
	p.rider_x = p.walker.x
	p.grounded = true
	p.air_jump = true
	p.vertical_speed = 0
	p.altitude = 0
	p.facing = 1
	p.hits = 0
	p.stride = 0
	p.walking = false
	p.swing = 0
	p.recovery = 0
	for branch in [1,3,5,7,9,11]:
		var b:Rect2=BOUGHS[branch%BOUGHS.size()]
		for i in p.copies():
			sentries[branch+i*BOUGHS.size()] = p.RoadFoe.new(b.position.x+b.size.x*(i+0.5)/p.copies(),0,false)
	for i in p.copies():
		var flyer:=Bird.new()
		flyer.delay_x=i*140
		birds.append(flyer)
	foes = [p.RoadFoe.new(790,1,false),p.RoadFoe.new(1440,2,false)]
	if p.hard:
		for i in 4:foes.append(p.RoadFoe.new(630+i*290,[0,2,1,0][i],false))

func set_road(p, active: bool):
	if road_open==active: return
	road_open = active
	if p.browser_pad: p.browser_pad.setLanes(active)
	for b in p.controls.get_children():
		if b.get_meta("arrow","") in ["▲","▼"]: b.visible = active and not p.touch_overlay
	if not active: p.lane = 0

func restore(p):
	p.walker = REST if saved_fork else Vector2(1160,p.GROUND_Y)
	p.rider_x = p.walker.x
	p.grounded = true
	p.air_jump = true
	p.altitude = 0
	p.vertical_speed = 0
	p.swing = 0
	p.hits = 0
	resting_y = p.walker.y
	message_time = 1.6
	camera = camera_target(p)
	set_road(p,not saved_fork)

func camera_target(p) -> Vector2:
	return Vector2(clampf(p.walker.x-440,0,4000),clampf(resting_y-495,-645,0))

func bridge_height(x: float) -> float:
	return 9+12*sin(PI*clampf((x-BRIDGE_START)/BRIDGE_SPAN,0,1))

class Bird:
	var delay_x:=0
	var bird_time := -1.0
	var bird_down := -1.0
	var bird_contact := -1

	func bird_position() -> Vector2:
		if bird_time<0: return Vector2(4180,-46)
		var pass_number := floori(bird_time/3.4)
		var t := smoothstep(0.22,3.15,fmod(bird_time,3.4))
		var x := lerpf(4180,3490,t if pass_number%2==0 else 1-t)
		return Vector2(x,-193+166*pow(sin(PI*t),2)+147*(1-smoothstep(0,0.5,bird_time)))

func lookout(p,dt: float):
	view_time += dt
	if view_time<3.6: return
	p.campaign_map(4)

func advance(p, dt: float, axis: float):
	if view_time>=0:
		lookout(p,dt)
		p.queue_redraw()
		return
	var before: Vector2 = p.walker
	p.walker.x = clampf(before.x+axis*350*dt,45,4970)
	if axis!=0: p.facing = signf(axis)
	p.vertical_speed += 1550*dt
	p.walker.y += p.vertical_speed*dt
	var floor_y := INF
	if p.walker.x<=ROAD_END and before.y<=p.GROUND_Y+1: floor_y = p.GROUND_Y
	for b: Rect2 in BOUGHS:
		if p.walker.x>=b.position.x and p.walker.x<=b.end.x and before.y<=b.position.y+0.5:
			floor_y = minf(floor_y,b.position.y)
	if p.walker.x>=BRIDGE_START and p.walker.x<=BRIDGE_START+BRIDGE_SPAN and before.y<=bridge_height(before.x)+1:
		floor_y = minf(floor_y,bridge_height(p.walker.x))
	p.grounded = p.vertical_speed>=0 and p.walker.y>=floor_y
	if p.grounded:
		p.walker.y = floor_y
		resting_y = floor_y
		p.vertical_speed = 0
		p.air_jump = true
		if floor_y==REST.y: saved_fork = true
		if p.walker.x>=BRIDGE_START and p.walker.x<=BRIDGE_START+BRIDGE_SPAN:
			var board := floori((p.walker.x-BRIDGE_START)/44)
			if board!=bridge_step:
				bridge_step = board
				p.play_creak()
		set_road(p,floor_y==p.GROUND_Y)
	p.rider_x = p.walker.x
	p.altitude = 0 if p.grounded else maxf(1,resting_y-p.walker.y)
	p.walking = p.grounded and (absf(before.x-p.walker.x)+p.lane_travel)>0.01
	if p.walking: p.stride = fmod(p.stride+absf(before.x-p.walker.x)+p.lane_travel,4*p.WALK_FRAME_DISTANCE)
	p.swing = maxf(0,p.swing-dt)
	p.recovery = maxf(0,p.recovery-dt)
	message_time = maxf(0,message_time-dt)
	for foe in foes:
		if foe.z>=0:
			foe.z += dt
		elif road_open and absf(foe.x-p.rider_x)<610:
			var hit: bool = p.chase(foe,dt,false)
			var gap: float = (foe.x-p.rider_x)*p.facing
			if p.swing>0 and (p.hero==0 or p.swing<=0.22) and p.same_depth(foe) and p.altitude<84 and gap>=-20 and gap<p.STRIKE_REACH[p.hero]:
				foe.z = 0
				p.castle_audio.impact()
			elif hit: p.hits += 1
	for branch in sentries:
		var foe = sentries[branch]
		var b: Rect2 = BOUGHS[branch%BOUGHS.size()]
		if foe.z>=0:
			foe.z+=dt
			continue
		if p.hard:
			b.size.x/=3
			b.position.x+=floori(float(branch)/BOUGHS.size())*b.size.x
		var close := absf(p.walker.y-b.position.y)<85 and absf(p.walker.x-foe.x)<160
		foe.cooldown = maxf(0,foe.cooldown-dt)
		if close:
			foe.heading = 1 if p.walker.x>=foe.x else -1
		if foe.x<=b.position.x+28: foe.heading=1
		if foe.x>=b.end.x-28: foe.heading=-1
		if not close or absf(p.walker.x-foe.x)>45:
			foe.x=clampf(foe.x+foe.heading*68*dt,b.position.x+27,b.end.x-27)
		var gap: float=(foe.x-p.walker.x)*p.facing
		if close and p.swing>0 and gap>=-22 and gap<p.STRIKE_REACH[p.hero]:
			foe.z=0
			p.castle_audio.impact()
		elif close and absf(gap)<58 and foe.cooldown<=0:
			p.hits+=1
			foe.cooldown=1.65
	for flyer:Bird in birds:
		if p.walker.x>=3510+flyer.delay_x and flyer.bird_time<0: flyer.bird_time = 0
		if flyer.bird_down>=0: flyer.bird_down += dt
		elif flyer.bird_time>=0:
			flyer.bird_time += dt
			var bird := flyer.bird_position()
			var delta: Vector2 = bird-(p.walker-Vector2(0,68))
			if p.swing>0 and (p.hero==0 or p.swing<=0.22) and delta.x*p.facing>=-28 and delta.x*p.facing<p.STRIKE_REACH[p.hero] and absf(delta.y)<82:
				flyer.bird_down = 0
				p.castle_audio.impact()
			elif flyer.bird_contact!=floori(flyer.bird_time/3.4) and absf(delta.x)<42 and absf(delta.y)<65:
				p.hits += 1
				flyer.bird_contact = floori(flyer.bird_time/3.4)
	if p.walker.y>maxf(resting_y+570,780) or p.hits>=p.MAX_LIVES: restore(p)
	camera = camera.lerp(camera_target(p),1-exp(-dt*5.5))
	if p.grounded and p.walker.x>=END_X and floor_y==BOUGHS[-1].position.y:
		view_time = 0
		p.walking = false
	p.queue_redraw()

func bridge(p, origin: Vector2, width: float, height: float):
	for end in [0.0,width]:
		p.draw_line(origin+Vector2(end,7),origin+Vector2(end,-height),Color("#57382b"),6,true)
	var previous := origin
	for i in 21:
		var t := i/20.0
		var now := origin+Vector2(width*t,12*sin(PI*t))
		if i>0:
			p.draw_line(previous,now,Color("#73432e"),8,true)
			p.draw_line(previous-Vector2(0,height),now-Vector2(0,height),Color("#bc9158"),3,true)
		if i%2==0: p.draw_line(now,now-Vector2(0,height),Color("#916e45"),2,true)
		previous = now

func paint(p):
	var blend := smoothstep(150,1050,camera.x)
	p.draw_texture_rect(p.FIELDS,Rect2(-camera.x*0.07,0,1590,720),false)
	p.draw_texture_rect(FOREST,Rect2(-minf(camera.x*0.32,800),-290-camera.y*0.43,2080,1020),false,Color(1,1,1,blend))
	var reveal := smoothstep(3200,3910,camera.x)
	if reveal>0:
		p.draw_texture_rect(CASTLE,Rect2(0,0,1280,720),false,Color(1,1,1,reveal))
		var bounds := Rect2(0,0,1280,720)
		var gate: Vector2 = p.CASTLE.threshold(bounds)
		var opened := smoothstep(0.25,0.9,view_time)*(1-smoothstep(2.7,3.45,view_time))
		p.CASTLE.draw_doors(p,bounds,opened,reveal)
		if view_time>=0:
			var run := smoothstep(0.65,2.7,view_time)
			var size := Vector2(100,84).lerp(Vector2(24,20),run)
			if run<1: p.draw_texture_rect(p.CASTLE.REAR,Rect2(Vector2(gate.x,lerpf(655,gate.y,run))-Vector2(size.x/2,size.y),size),false)

	if camera.x<1150:
		p.draw_texture_rect(p.VILLAGE,Rect2(50-camera.x,345-camera.y,360,252),false)
		p.draw_texture_rect_region(p.VILLAGERS,Rect2(356-camera.x,490-camera.y,74,108),Rect2((int(p.water_time*4)%2)*128,192,128,192))
	# The ropes can already be seen above the trail through a gap in the trees.
	var far_bridge := Vector2(905-camera.x,223-camera.y)
	for anchor in [0,198]:
		p.draw_texture_rect(TRUNK,Rect2(far_bridge+Vector2(anchor-38,-60),Vector2(78,475)),false,Color(0.65,0.72,0.65,0.9))
	bridge(p,far_bridge,198,21)
	for trunk_x in [1320,1620,1855,2180,2460,2715,3000,3330,4270,4530,4830]:
		var breadth := 145.0+fposmod(trunk_x*0.51,115.0)
		var trunk := Rect2(Vector2(trunk_x-breadth*0.5,-530)-camera,Vector2(breadth,1185))
		if trunk.end.x>0 and trunk.position.x<1280:
			var tint := Color(0.77,0.81,0.76)
			if trunk_x<=ROAD_END:
				p.draw_texture_rect(TRUNK,trunk,false,tint)
			else:
				# Past the last patch of soil we see only the shaft, above the distant forest floor.
				var shaft := Rect2(trunk.position.x,-800-camera.y,breadth,1620)
				var bark := Rect2(0,0,TRUNK.get_width(),TRUNK.get_height()*0.70)
				p.draw_texture_rect_region(TRUNK,shaft,bark,tint)
	if camera.x<ROAD_END:
		var first := floori(camera.x/550)
		for i in range(first,4):
			var w := minf(550,ROAD_END-i*550)
			if w<=0: break
			p.draw_texture_rect_region(p.FIELD_ROAD,Rect2(i*550-camera.x,603-camera.y,w,126),Rect2(0,0,p.FIELD_ROAD.get_width()*w/550,p.FIELD_ROAD.get_height()))
	for b: Rect2 in BOUGHS:
		p.draw_texture_rect(BOUGH,Rect2(b.position-camera-Vector2(8,20),b.size+Vector2(16,10)),false)
	bridge(p,Vector2(BRIDGE_START,9)-camera,BRIDGE_SPAN,42)
	for branch in sentries:
		var foe = sentries[branch]
		if foe.z>=0.88: continue
		var feet := Vector2(foe.x,BOUGHS[branch%BOUGHS.size()].position.y)-camera
		var pose := 2 if foe.cooldown>1.25 else int(foe.x/23)%2
		if foe.z>=0: pose=3 if foe.z<0.35 else 4
		p.draw_enemy(feet,1,pose,1-smoothstep(0.55,0.88,foe.z),foe.heading)
	for flyer:Bird in birds:
		if flyer.bird_down<0.8 and (flyer.delay_x==0 or flyer.bird_time>=0):
			var bird := flyer.bird_position()-camera+Vector2(0,maxf(0,flyer.bird_down)*155)
			var frame := 0 if flyer.bird_time<=0 else int(p.water_time*7)%2
			if flyer.bird_time>0 and flyer.bird_position().y>-75: frame = 2
			if flyer.bird_down>=0: frame = 3
			p.draw_enemy(bird,2,frame,1-smoothstep(0.42,0.8,flyer.bird_down),-1 if flyer.bird_time<0 or floori(flyer.bird_time/3.4)%2==0 else 1)
	for index in 3:
		for foe in foes:
			if roundi(foe.y)!=index or foe.z>0.88: continue
			var frame := int(absf(foe.x)/24)%2
			if foe.punch>0.22: frame = 2
			if foe.z>=0: frame = 3 if foe.z<0.42 else 4
			p.draw_enemy(Vector2(foe.x,p.GROUND_Y+foe.y*p.LANE_WIDTH)-camera,0,frame,1-smoothstep(0.6,0.88,foe.z),foe.heading)
		if index==roundi(p.lane_depth/p.LANE_WIDTH):
			p.draw_rider(p.walker+Vector2(0,p.lane_depth)-camera,p.facing)
	p.draw_rect(Rect2(0,0,1280,76),Color(0.05,0.06,0.12,0.88))
	p.caption(Vector2(30,46),"Nivel 4   ·   Reino de las Copas   /   "+p.HEROES[p.hero],27)
	var hint := "Desde el portón, seguí el camino hasta las raíces."
	if p.walker.x>950: hint = "Saltá a las raíces. La horqueta ancha te permite retomar el ascenso."
	if saved_fork: hint = "Seguí por las ramas bajas o usá el doble salto para alcanzar el atajo alto."
	if p.walker.x>3090: hint = "En el puente: esperá la picada, golpeá o cruzá cuando remonte."
	if p.walker.x>4185: hint = "Subí al mirador para descubrir adónde va la máquina."
	if view_time>=0: hint = "La máquina entra a Plun-Darr. ¡Se cierran las puertas!"
	if message_time>0: hint = "Retomás desde la horqueta." if saved_fork else "Retomás al pie del árbol."
	p.caption(Vector2(1030,48),p.lives_text(),21)
	if p.mode=="canopy_done":
		p.draw_route_map(3)
