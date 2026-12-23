extends RefCounted

const LAND = preload("res://thundercats/plundarr-castle.webp")
const TRANSPORT = preload("res://thundercats/plundarr-machine.webp")
const OPERATOR = preload("res://thundercats/plundarr-vulture.webp")
const SLITHE = preload("res://thundercats/slithe-poses.webp")
const TURN = preload("res://thundercats/transport-turn.webp")
const REAR = preload("res://thundercats/transport-rear.webp")
const DOORS = preload("res://thundercats/plundarr-doors.webp")
const MARKERS = [950,1500,2040,2480,2980,3530,4050,4580,4980]
const WINCH := Vector2(1000,618)
var departure_time := 0.0
var gait := 0.0
var moving := false
var gears := 2
var lockout := 0.0
var cycle := 0.0
var shot_x := -300.0
var shot_lane := 0
var opening := 0.0

func assault(p,dt: float,striking: bool):
	lockout = maxf(0,lockout-dt)
	if gears>0:
		cycle += dt
		if cycle<0.85: shot_lane = p.lane
		if cycle>=2.1:
			cycle = 0
			shot_x = WINCH.x-15
		var gap: float = (WINCH.x-p.rider_x)*p.facing
		if striking and lockout<=0 and p.in_lane(0) and p.altitude<95 and gap>=-20 and gap<p.STRIKE_REACH[p.hero]:
			p.castle_audio.impact()
			gears-=1
			lockout=0.62
			p.blasts.append(Vector3(WINCH.x,WINCH.y-62,0))
	if shot_x> -100:
		shot_x-=455*dt
		if absf(shot_x-p.rider_x)<34 and p.in_lane(shot_lane) and p.altitude<83:
			shot_x=-300
			p.hits+=1
			if p.hits>=p.MAX_LIVES: p.finish_run(false); return
	if p.boss_hp==0 and gears==0:
		opening = minf(1,opening+dt/1.5)
		if opening>=1: p.finish_run(true)

func fight(p,dt: float,striking: bool):
	var previous := Vector2(819,0) if p.road_boss==null else Vector2(p.road_boss.x,p.road_boss.y*p.LANE_WIDTH)
	p.update_chief(dt,striking)
	var travel := previous.distance_to(Vector2(p.road_boss.x,p.road_boss.y*p.LANE_WIDTH))
	moving = travel>0.01
	gait = fmod(gait+travel,100.0)

static func threshold(bounds: Rect2) -> Vector2:
	return bounds.position+bounds.size*Vector2(0.843,0.563)

static func draw_doors(p,bounds: Rect2,opened: float,opacity:=1.0):
	var base := threshold(bounds)
	var size := bounds.size*Vector2(0.064,0.226)
	var half_src := Vector2(DOORS.get_width()*0.5,DOORS.get_height())
	var leaf := Vector2(size.x*0.5*lerpf(1,0.065,opened),size.y)
	for i in 2:
		var x := base.x-size.x*0.5 if i==0 else base.x+size.x*0.5-leaf.x
		p.draw_texture_rect_region(DOORS,Rect2(Vector2(x,base.y-size.y),leaf),Rect2(Vector2(i*half_src.x,0),half_src),Color(1,1,1,opacity))

func environment(p):
	var t: float = p.distance/p.road_length()
	var bounds := Rect2(-210*t,-38,1490,696)
	p.draw_texture_rect(LAND,bounds,false)
	p.draw_field_layer(p.FIELD_ROAD,p.distance,588,Vector2(1110,132))
	var gate := threshold(bounds)
	var unlocked := smoothstep(0.25,0.95,departure_time)*(1-smoothstep(2.24,2.65,departure_time))
	draw_doors(p,bounds,maxf(unlocked,opening))
	var turn := smoothstep(0.52,1.28,departure_time)
	var drive := pow(clampf((departure_time-0.88)/1.48,0,1),1.55)
	var start_x := 870+27*sin(p.distance/260)*(1-smoothstep(0.65,0.77,t))
	var feet := Vector2(lerpf(start_x,gate.x,turn),lerpf(622,gate.y-4,drive))
	var side := TRANSPORT.get_size()*0.86
	var angle := inverse_lerp(0.52,1.28,departure_time)
	var sprite := TRANSPORT if angle<0.14 else (TURN if angle<0.72 else REAR)
	var h := lerpf(side.y,49,drive)
	var w := h*sprite.get_width()/float(sprite.get_height())
	if departure_time<2.36:
		p.draw_texture_rect(sprite,Rect2(feet-Vector2(w*0.5,h),Vector2(w,h)),false,Color(1,1,1,1-smoothstep(2.16,2.36,departure_time)))
		if sprite==TRANSPORT:
			var bounds_side := Rect2(feet-Vector2(w*0.5,h),Vector2(w,h))
			p.draw_transport_tracks(bounds_side,p.distance+start_x+turn*100)
	# Slithe jumps clear of the cab before the driver starts the turn.
	if p.dismount>0 and p.dismount<p.DROP_TIME:
		var drop := clampf(p.dismount/p.DROP_TIME,0,1)
		var hold := Vector2(lerpf(start_x+22,819,drop),lerpf(505,618,drop)-95*sin(PI*drop))
		var frame := 5 if drop<0.23 else 6
		if drop>0.86: frame = 7
		draw_lizard(p,hold,-1,lerpf(112,172,drop),Color.WHITE,frame)
	if t>0.43:
		var opacity := smoothstep(0.43,0.73,t)
		p.draw_texture_rect(OPERATOR,Rect2(gate+Vector2(42+45*opening,-8),Vector2(100,121)),false,Color(1,1,1,opacity*(1-opening)))
	if p.dismount>=p.DROP_TIME:
		var cell: Rect2 = p.WINCH_CELLS[gears]
		var size := cell.size*0.19
		var shake := sin(lockout*60)*lockout*5
		var winch_origin := WINCH+Vector2(shake-size.x/2,-size.y)
		p.draw_texture_rect_region(p.MACHINERY,Rect2(winch_origin,size),cell)
		if gears>0:
			var light := Vector2(445,296) if gears==2 else Vector2(416,292)
			p.draw_circle(winch_origin+light*0.19,5,Color(1,0.36,0.1,0.24+0.22*sin(p.water_time*9)))
		if not p.patrol_active() and gears>0 and cycle>=0.9:
			var y: float = p.GROUND_Y+shot_lane*p.LANE_WIDTH
			for i in 14: p.draw_line(Vector2(92+i*65,y),Vector2(117+i*65,y),Color(1,0.63,0.22,0.6),2)
		if shot_x> -100:
			var at := Vector2(shot_x,p.GROUND_Y+shot_lane*p.LANE_WIDTH-53)
			p.draw_rocket(at)

func draw_slithe(p):
	var foe=p.road_boss
	var feet := Vector2(foe.x,p.GROUND_Y+foe.y*p.LANE_WIDTH)
	var frame := 0
	if p.boss_flash>0.28:
		frame = 11
	elif foe.punch>=0:
		if foe.punch<0.20: frame = 8
		elif foe.punch<0.37: frame = 9
		elif foe.punch<0.47: frame = 10
		else: frame = 8
	elif moving:
		frame = [0,1,2,3][int(gait/25)]
	var reach := 18.0 if frame==9 or frame==10 else 0.0
	draw_lizard(p,feet+Vector2(foe.heading*reach,0),foe.heading,172,Color.WHITE,frame)

func draw_lizard(p,feet: Vector2,heading: int,h: float,tint: Color,frame: int):
	var size := h*256/230
	p.draw_set_transform(feet,0,Vector2(-heading,1))
	var cell := Vector2(frame%4,floori(frame/4.0))*256
	p.draw_texture_rect_region(SLITHE,Rect2(-size/2,-size*252/256,size,size),Rect2(cell,Vector2(256,256)),tint)
	p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
