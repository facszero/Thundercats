extends "res://thundercats/chapter.gd"

const LAND = preload("res://thundercats/bridge-river.webp")
const INLET = preload("res://thundercats/bridge-inlet.webp")
const WINCH = preload("res://thundercats/bridge-winch.webp")
const MONK_FALL = preload("res://thundercats/bridge-monk-fall.webp")
const MONK = preload("res://thundercats/bridge-monk.webp")
const VULTURE = preload("res://thundercats/vulture-workshop.webp")
const PLATFORM = preload("res://thundercats/plundarr-pasarela.webp")
const DECK = preload("res://thundercats/bridge-deck.webp")
const BANKS := Vector2(1440,1840)
const NEAR := 1180.0
const FAR := 2150.0
const PARK := 400.0
enum Phase { APPROACH, LEAP, REPAIR, BOARD, CROSS }
var phase := Phase.APPROACH
var clock := 0.0
var tank := -220.0
var takeoff := Vector2.ZERO
var monk
var hp := 5
var recoil := 0.0
var defeated := 0.0
var first := false
var second := false
var light := 0.0
var charge := 0.0
var target_lane := 0
var alarm := false
var retreat := 0.0
const WAVES := [[0,2,1,0],[2,1,0,2],[1,0,2,1]]
var wave := 0
var wave_delay := 1.1

func on_foot() -> bool:
	return phase==Phase.REPAIR

func solid_posts(lane: int) -> Array:
	match lane:
		0: return [Vector2(FAR-27,15),Vector2(FAR+157,15)]
		1: return [Vector2(NEAR,46)]
		2: return [Vector2(FAR,46)]
	return []

func can_change(p,target: int) -> bool:
	for post:Vector2 in solid_posts(target):
		if absf(p.rider_x-post.x)<post.y: return false
	return light>=1 or p.rider_x<=BANKS.x-15 or p.rider_x>=BANKS.y+15

func set_phase(next: Phase):
	phase=next
	clock=0

func advance(p,dt: float,axis: float):
	clock+=dt
	if second:
		light=minf(1,light+dt*0.95)
		retreat+=dt
	if phase==Phase.REPAIR:
		repair(p,dt,axis)
	else:
		time+=dt
		match phase:
			Phase.APPROACH,Phase.CROSS:
				var before:float=p.rider_x
				p.rider_x=clampf(before+axis*215*dt,210,375)
				p.advance_foot_pose(dt,axis,before)
				tank+=dt*(160 if phase==Phase.APPROACH else 320)
				p.distance+=dt*260
				if phase==Phase.APPROACH and tank>=PARK:
					tank=PARK
					takeoff=Vector2(tank+p.rider_x,p.ROOF_FEET-p.altitude)
					set_phase(Phase.LEAP)
				elif phase==Phase.CROSS and tank>=2520:p.finish_chapter(true)
			Phase.LEAP:
				if clock>=0.85:
					p.rider_x=takeoff.x-145
					reset_pose(p)
					set_phase(Phase.REPAIR)
					monk=p.RoadFoe.new(NEAR+60,1,false)
					p.setup_foot_controls()
			Phase.BOARD:
				if clock>=0.85:
					reset_pose(p)
					p.rider_x=332
					set_phase(Phase.CROSS)
	var focus:float=p.rider_x if on_foot() else tank+332
	if phase==Phase.LEAP:focus=lerpf(tank+332,takeoff.x-145,clampf(clock/0.85,0,1))
	elif phase==Phase.BOARD:focus=lerpf(takeoff.x,tank+332,clampf(clock/0.85,0,1))
	camera=clampf(focus-515,0,2080)
	p.queue_redraw()

func reset_pose(p):
	p.altitude=0
	p.vertical_speed=0
	p.grounded=true
	p.air_jump=true
	p.walking=false
	p.facing=1
	p.swing=0

func beside_winch(p,x: float) -> bool:
	return absf(p.rider_x-x)<=144 and p.altitude<95

func bridge_clear(p) -> bool:
	return wave==WAVES.size() and p.patrol.is_empty()

func reinforcements(p,dt: float,striking: bool):
	if light<1 or bridge_clear(p): return
	if p.patrol.is_empty():
		wave_delay-=dt
		if wave_delay>0: return
		for i in WAVES[wave].size():
			var from_left: bool = (i+wave)%2==0
			var offset := 420.0+floori(i/2.0)*185
			var x: float = p.rider_x+(-offset if from_left else offset)
			guard(p,x,WAVES[wave][i])
		wave+=1
		wave_delay=0.85
	if p.update_foot_guards(dt,striking): hit_player(p)

func repair(p,dt: float,axis: float):
	var left:=350.0
	var right:=2350.0 if first else BANKS.x-55
	if light<1 and (not p.in_lane(0) or p.lane!=0):
		if p.rider_x<=BANKS.x:right=minf(right,BANKS.x-15)
		elif p.rider_x>=BANKS.y:left=BANKS.y+15
	for post:Vector2 in solid_posts(p.lane):
		if p.rider_x<=post.x-post.y:right=minf(right,post.x-post.y)
		elif p.rider_x>=post.x+post.y:left=maxf(left,post.x+post.y)
	var striking:=walk(p,dt,axis,left,right)
	recoil=maxf(0,recoil-dt)
	if monk!=null:monk.walking=false
	if hp>0 and p.rider_x>=NEAR-520:
		var contact:bool=p.chase(monk,dt,true)
		if striking and recoil==0 and in_reach(p,monk.x,roundi(monk.y)):
			hp-=1
			p.castle_audio.impact()
			recoil=0.53
			monk.punch=-1
			monk.cooldown=0.8
		elif contact:hit_player(p)
	elif hp==0:defeated+=dt
	if hp==0 and not first and striking and beside_winch(p,NEAR):
		first=true
		p.castle_audio.impact()
	if first and not second and p.rider_x>BANKS.y-45:
		if striking and beside_winch(p,FAR):
			p.castle_audio.impact()
			second=true
		else:
			var before:=charge
			charge+=dt
			if before<1.0 and charge>=1.0:target_lane=p.lane
			alarm=charge>=1
			if before<2.3 and charge>=2.3 and p.in_lane(target_lane) and p.altitude<95:hit_player(p)
			if charge>=3.25:
				charge=0
				alarm=false
	else:
		charge=0
		alarm=false
	if second:
		reinforcements(p,dt,striking)
		if bridge_clear(p): fight_tug(p,dt,striking)
	if p.hits>=p.MAX_LIVES:
		p.finish_chapter(false)
	elif tug_down>=1.6 and p.rider_x<=tank+355 and p.in_lane(0):
		takeoff=Vector2(p.rider_x,p.GROUND_Y+p.lane_depth-p.altitude)
		set_phase(Phase.BOARD)
		p.setup_foot_controls()

func river(p):
	var center:=(BANKS.x+BANKS.y)*0.5-camera
	var shore:=Rect2(center-210,494,420,58)
	var start_uv:=(shore.position.y-450)/285
	var end_uv:=(shore.end.y-450)/285
	p.draw_polygon(PackedVector2Array([shore.position,Vector2(shore.end.x,shore.position.y),shore.end,Vector2(shore.position.x,shore.end.y)]),
		PackedColorArray([Color(1,1,1,0),Color(1,1,1,0),Color.WHITE,Color.WHITE]),
		PackedVector2Array([Vector2(0,start_uv),Vector2(1,start_uv),Vector2(1,end_uv),Vector2(0,end_uv)]),INLET)
	p.draw_texture_rect_region(INLET,Rect2(center-210,552,420,183),Rect2(0,102,420,183))
	# The upper-lane service walkway overlaps dry rock on both banks.
	if light<1:
		p.draw_texture_rect_region(PLATFORM,Rect2(center-220,604,440,25),Rect2(0,0,PLATFORM.get_width(),PLATFORM.get_height()*0.16))
	if light>0:
		var deck:=Rect2(center-259,548,518,207)
		var area:=Rect2(Vector2.ZERO,DECK.get_size())
		area.size.x*=light
		deck.size.x*=light
		p.draw_texture_rect_region(DECK,deck,area)

func winch(p,x: float,lane: int,lit: bool):
	var feet:=Vector2(x-camera,p.GROUND_Y+lane*p.LANE_WIDTH)
	shadow(p,feet,61)
	p.draw_texture_rect(WINCH,Rect2(feet-Vector2(86,115),Vector2(172,115)),false)
	if lit:
		var lamp := feet+Vector2(59.5,-38.5)
		p.draw_circle(lamp,17+2*sin(time*5),Color(0.10,1,0.23,0.32),true,-1,true)
		var gem := PackedVector2Array()
		for point in [Vector2(0,-9),Vector2(5,-5),Vector2(5,5),Vector2(0,9),Vector2(-5,5),Vector2(-5,-5)]:
			gem.append(lamp+point)
		p.draw_colored_polygon(gem,Color("#36ff57"))
		p.draw_circle(lamp,2.6,Color("#ddffad"))

func paint(p):
	p.draw_texture_rect(LAND,Rect2(-camera,0,3360,720),false)
	river(p)
	var post:=Vector2(FAR+65-camera,480)
	p.draw_texture_rect(PLATFORM,Rect2(post-Vector2(116,3),Vector2(232,151)),false)
	if retreat<1.4:
		var pose:=4 if alarm else 0
		var step:=smoothstep(0,1.4,retreat)
		var feet:=post+Vector2(step*225,-sin(PI*step)*68+step*115)
		p.draw_texture_rect_region(VULTURE,Rect2(feet-Vector2(84,164),Vector2(168,168)),Rect2((pose%4)*256,floori(pose/4.0)*256,256,256),Color(1,1,1,1-step))
	var offset:=tank-camera
	var moving:=phase in [Phase.APPROACH,Phase.CROSS]
	var bob:=sin(p.distance/19)*0.65 if moving else 0.0
	p.draw_vehicle(offset,bob,moving)
	for lane in 3:
		if lane==1:winch(p,NEAR,1,first)
		if lane==2:winch(p,FAR,2,second)
		if alarm and not second and lane==target_lane:
			var y:float=p.GROUND_Y+lane*p.LANE_WIDTH
			for i in 22:
				var x:=BANKS.y-camera+i*29
				if charge<2.3:p.draw_line(Vector2(x,y),Vector2(x+17,y),Color("#ffbb52"),3)
				elif charge<2.64:p.draw_line(Vector2(x,y-23+sin(i*1.7)*8),Vector2(x+29,y-23+sin((i+1)*1.7)*8),Color("#9affff"),6,true)
		var mx:float=monk.x if monk!=null else NEAR+60
		var ml:float=monk.y if monk!=null else 1
		if roundi(ml)==lane and defeated<1.6:
			var feet:=Vector2(mx-camera,p.GROUND_Y+ml*p.LANE_WIDTH)
			var pose:=0
			if monk!=null and monk.punch>=0:pose=1 if monk.punch<0.32 else 2
			shadow(p,feet,36)
			if hp>0 and monk!=null and monk.walking and monk.punch<0:
				p.walk_boss(feet,0,monk.stride,monk.heading,139)
			else:
				p.draw_set_transform(feet,0,Vector2(-monk.heading if monk!=null else 1,1))
				var sheet:=MONK
				if hp==0:
					sheet=MONK_FALL
					pose=0 if defeated<0.2 else (1 if defeated<0.46 else 2)
				p.draw_texture_rect_region(sheet,Rect2(-123,-240,246,246),Rect2(pose*256,0,256,256))
				p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

		if on_foot():
			if tug!=null and roundi(tug.y)==lane: draw_tug(p)
			figures(p,lane)
	if rocket_active:
		var at:=Vector2(rocket_x-camera,p.GROUND_Y+rocket_lane*p.LANE_WIDTH-112)
		p.draw_set_transform(at,0,Vector2(-rocket_direction,1))
		p.draw_rocket(Vector2.ZERO)
		p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if moving:p.draw_rider(Vector2(offset+p.rider_x,p.ROOF_FEET+bob-p.altitude),p.facing,true)
	elif phase in [Phase.LEAP,Phase.BOARD]:
		var t:=clampf(clock/0.85,0,1)
		var goal:=Vector2(takeoff.x-145,p.GROUND_Y) if phase==Phase.LEAP else Vector2(tank+332,p.ROOF_FEET)
		var cell:=Vector2(p.hero%2,floori(p.hero/2.0))*256
		var feet:=takeoff.lerp(goal,t)-Vector2(camera,125*sin(PI*t))
		p.draw_texture_rect_region(p.LEAPS,Rect2(feet-Vector2(69,138),Vector2(138,138)),Rect2(cell,Vector2(256,256)))
	var hint:="El convoy cortó el puente. Acercate al contrapeso."
	if on_foot():
		if hp==0 and not second:
			var x:=FAR if first else NEAR
			var feet:=Vector2(x-camera,p.GROUND_Y+(2 if first else 1)*p.LANE_WIDTH)
			speech(p,feet-Vector2(0,112),"Atacar" if beside_winch(p,x) else ("Segundo torno" if first else "Primer torno"))
		if hp>0:hint="Monkian guarda el torno. Esquivá la maza y atacá."
		elif not first:hint="Acercate al primer torno y pulsá Atacar."
		elif not second:hint="Cruzá por la pasarela de arriba y pulsá Atacar junto al segundo torno."
		elif not bridge_clear(p):
			hint="¡Emboscada! Despejá el puente antes de volver al tanque."
		elif tug_hp>0:hint="Esquivá el salto de Tug Mug y golpealo cuando aterrice. Podés desviar el cohete."
		elif tug_down<1.6:hint="¡Tug Mug cayó!"
		else:hint="¡El puente tiene luz! Volvé al tanque por el carril de arriba."
	elif phase>=Phase.BOARD:hint="El ThunderTank cruza hacia el Desierto de las Arenas Hundidas."
	var progress := "Tornos %d/2" % (int(first)+int(second))
	if second and not bridge_clear(p):
		var current := wave+1 if p.patrol.is_empty() else wave
		progress="Oleada %d/%d" % [current,WAVES.size()]
	if tug!=null and tug_down<1.6: progress="Tug Mug %d/%d" % [tug_hp,TUG_MAX*p.boss_scale()]
	hud(p,"Nivel 11 · Puente de la Luz",hint,progress,"¡El ThunderTank llegó a la otra orilla!")
const TUG_ART = preload("res://thundercats/tug-mug.png")
const TUG_MAX := 7
# The horizontal anchor stays on the torso even when the launcher extends.
const TUG_FRAMES := [
	Rect2(48,52,328,350),Rect2(452,110,338,292),Rect2(888,8,345,365),
	Rect2(20,467,362,327),Rect2(431,465,367,329),Rect2(800,467,443,327),
	Rect2(35,859,350,360),Rect2(436,858,392,358),Rect2(843,944,411,275)
]
const PIVOTS := [170,175,175,228,230,307,174,187,195]
var tug
var tug_hp := TUG_MAX
var tug_down := 0.0
var tug_clock := 0.0
var tug_recoil := 0.0
var tug_pose := 0
var jump_start := Vector2.ZERO
var landing := Vector2.ZERO
var rocket_active := false
var rocket_x := 0.0
var rocket_lane := 0
var rocket_direction := -1

func tug_feet(p) -> Vector2:
	return Vector2(tug.x-camera,p.GROUND_Y+tug.y*p.LANE_WIDTH-tug.lift)

func draw_tug(p):
	var feet := tug_feet(p)
	var cell: Rect2 = TUG_FRAMES[tug_pose]
	var size := cell.size*0.53
	shadow(p,feet+Vector2(0,tug.lift),66-tug.lift*0.16)
	p.draw_set_transform(feet,0,Vector2(-tug.heading,1))
	p.draw_texture_rect_region(TUG_ART,Rect2(Vector2(-PIVOTS[tug_pose]*0.53,2-size.y),size),cell,Color(1,1,1,1-smoothstep(1.05,1.6,tug_down)))
	p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func hurt_tug(p,damage: int):
	tug_hp=maxi(0,tug_hp-damage)
	tug_recoil=0.61
	p.castle_audio.impact(true)
	if tug_hp==0:
		rocket_active=false
		tug_pose=6

func fight_tug(p,dt: float,striking: bool):
	if tug==null:
		var side := 1 if p.rider_x<1450 else -1
		tug=p.RoadFoe.new(p.rider_x+side*410,1,false)
		tug.heading=-side
	if tug_hp==0:
		tug_down+=dt
		tug.lift=move_toward(tug.lift,0,520*dt)
		tug_pose=6 if tug_down<0.18 else (7 if tug_down<0.48 else 8)
		return
	tug_recoil=maxf(0,tug_recoil-dt)
	var previous := tug_clock
	tug_clock+=dt
	if tug_clock<1.2:
		tug_pose=0
		tug.heading=1 if p.rider_x>tug.x else -1
		tug.y=move_toward(tug.y,p.lane,dt*3)
	elif tug_clock<2.1:
		tug_pose=3 if tug_clock<1.65 else 4
	elif tug_clock<2.42:
		tug_pose=5
		if previous<2.1:
			rocket_direction=tug.heading
			rocket_lane=roundi(tug.y)
			rocket_x=tug.x+rocket_direction*135
			rocket_active=true
			p.castle_audio.slithe_swing()
	elif tug_clock<3.1:
		tug_pose=1
		jump_start=Vector2(tug.x,tug.y)
		landing=Vector2(p.rider_x,p.lane)
	elif tug_clock<4.0:
		tug_pose=2
		var progress := (tug_clock-3.1)/0.9
		var pos := jump_start.lerp(landing,progress)
		tug.x=pos.x
		tug.y=pos.y
		tug.lift=195*sin(PI*progress)
	else:
		if previous<4.0:
			tug.x=landing.x
			tug.y=landing.y
			tug.lift=0
			if absf(p.rider_x-tug.x)<88 and p.same_depth(tug) and p.altitude<58: hit_player(p)
		tug_pose=1
		if tug_clock>=5.3:tug_clock=0
	if rocket_active:
		rocket_x+=rocket_direction*435*dt
		if rocket_x<0 or rocket_x>3360:rocket_active=false
		elif p.in_lane(rocket_lane) and p.altitude<90:
			if striking and in_reach(p,rocket_x,rocket_lane):
				rocket_active=false
				p.castle_audio.impact()
			elif absf(rocket_x-p.rider_x)<36:
				rocket_active=false
				hit_player(p)
	if striking and tug_recoil<=0 and absf(tug.lift-p.altitude)<90 and p.same_depth(tug):
		var gap: float = (tug.x-p.rider_x)*p.facing
		if gap>=-30 and gap<p.STRIKE_REACH[p.hero]+30: hurt_tug(p,1)
	if tug_recoil>0.36 and tug.lift==0:tug_pose=6
