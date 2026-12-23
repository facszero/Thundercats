extends RefCounted

const PANORAMA = preload("res://thundercats/plundarr-panorama.webp")
const CATWALK = preload("res://thundercats/plundarr-pasarela.webp")
const PAVING_Y := 618.0
const LOOKOUT := Rect2(801,433,396,213)
const TRACK_FEET := Vector2(504,PAVING_Y)
const VULTURE = preload("res://thundercats/vulture-workshop.webp")
const POSTS := [820.0,2180.0,3590.0,5010.0,6950.0,8660.0,10340.0,11840.0]
const ENTRANCE := 12580.0
const BENCH := 13430.0
const WORKSHOP_DECK := Rect2(BENCH-150,431,300,215)
const END := 13680.0

const FOOT_CENTERS := [0.11,0.89]
var obstacle_hint := 0.0
var retreat_time := -1.0
var camera := 0.0
var post := 0
var locked := false
var time := 0.0
var cycle := 0.0
var encounter := false
var target_lane := 0
var fired := false
var collapse := 0.0
var hp := 6
var hurt := 0.0
var invulnerable := 0.0

func guards(p,dt: float,striking: bool):
	if post<POSTS.size() and not locked and p.rider_x>=POSTS[post]:
		locked = true
		for i in (2 if post<2 else 3):
			var foe = p.RoadFoe.new(POSTS[post]+510+i*145,(post+i)%3,false)
			foe.spacing = i*12
			p.enlist(foe)
	if p.update_foot_guards(dt,striking): damage(p)
	if locked and p.patrol.is_empty():
		locked = false
		post += 1

func damage(p):
	if invulnerable>0: return
	p.hits += 1
	invulnerable = 1.0

func vulnerable() -> bool:
	return cycle>=3.45 and cycle<6.05

func workshop(p,dt: float,striking: bool):
	cycle = fmod(cycle+dt,6.9)
	hurt = maxf(0,hurt-dt)
	if cycle<0.85:
		target_lane = p.lane
		fired = false
	if cycle>=2.05 and not fired:
		fired = true
		if p.in_lane(target_lane) and p.altitude<74: damage(p)
	var gap: float = (BENCH-p.rider_x)*p.facing
	if vulnerable() and striking and hurt<=0 and p.in_lane(1) and p.altitude<90 and gap>=-18 and gap<p.STRIKE_REACH[p.hero]:
		hp -= 1
		p.castle_audio.impact()
		hurt = 0.83

# Include the hero's stance in the width of each stone base.
func pillar_motion(start: float, dest: float, depth: float) -> float:
	for deck: Rect2 in [LOOKOUT,WORKSHOP_DECK]:
		if depth>deck.end.y-PAVING_Y+17: continue
		var radius := deck.size.x*0.105+15.0
		for fraction in FOOT_CENTERS:
			var center := deck.position.x+deck.size.x*float(fraction)
			if start<=center-radius and dest>center-radius: dest=center-radius
			if start>=center+radius and dest<center+radius: dest=center+radius
	return dest

func can_change_lane(x: float,dest_depth: float) -> bool:
	for deck: Rect2 in [LOOKOUT,WORKSHOP_DECK]:
		if dest_depth>deck.end.y-PAVING_Y+17: continue
		for fraction in FOOT_CENTERS:
			var center := deck.position.x+deck.size.x*float(fraction)
			if absf(x-center)<deck.size.x*0.105+15.0:
				obstacle_hint = 1.1
				return false
	return true

func advance(p,dt: float,axis: float):
	time += dt
	if hp<=0:
		collapse += dt
		if collapse>=2.2: p.finish_fortress(true)
		p.queue_redraw()
		return
	if retreat_time>=0 or p.rider_x>=515:
		retreat_time = minf(7,maxf(0,retreat_time)+dt)
	invulnerable = maxf(0,invulnerable-dt)
	var before: float = p.rider_x
	var limit: float = POSTS[post]+400 if locked else END
	var dest := clampf(before+axis*260*dt,ENTRANCE if encounter else 70.0,limit)
	p.rider_x = pillar_motion(before,dest,minf(p.lane_depth,p.lane*p.LANE_WIDTH))
	obstacle_hint = maxf(0,obstacle_hint-dt)
	if absf(dest-p.rider_x)>0.01: obstacle_hint = 1.1
	var striking: bool = p.advance_foot_pose(dt,axis,before)
	guards(p,dt,striking)
	if p.rider_x>=ENTRANCE and not encounter:
		encounter = true
	if encounter: workshop(p,dt,striking)
	camera = clampf(p.rider_x-430,0,CAMERA_LIMIT)
	if p.hits>=p.MAX_LIVES and hp>0: p.finish_fortress(false)
	p.queue_redraw()

func boss_sprite(p,feet: Vector2,frame: int,height: float):
	var cell := Vector2(frame%4,floori(frame/4.0))*256
	p.draw_texture_rect_region(VULTURE,Rect2(feet-Vector2(height/2,height*250/256),Vector2(height,height)),Rect2(cell,Vector2(256,256)))

func platform(p,world_rect: Rect2):
	# The stone footings are centered 11% in from either end of the deck.
	for fraction in FOOT_CENTERS:
		var foot := Vector2(world_rect.position.x+world_rect.size.x*float(fraction)-camera,world_rect.end.y-1)
		p.draw_set_transform(foot,0,Vector2(1,0.12))
		p.draw_circle(Vector2.ZERO,world_rect.size.x*0.115,Color(0.12,0.08,0.12,0.46))
	p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	p.draw_texture_rect(CATWALK,Rect2(world_rect.position-Vector2(camera,0),world_rect.size),false)

# The courtyard and the workshop each appear once. Each gallery pair
# returns to the same cut through the arch, even if the route gets longer.
const MURAL_WIDTH := 3700.0
const ARCH := 2120.0
const GALLERY_START := 1260.0
const CAMERA_LIMIT := END-1040.0
const EXTRA_WIDTH := CAMERA_LIMIT+1280.0-MURAL_WIDTH
const PAIRS := ceili(EXTRA_WIDTH/(2.0*(ARCH-GALLERY_START)))
const BAY_WIDTH := EXTRA_WIDTH/(2.0*PAIRS)

func draw_mural_section(p,world_x: float,source_x: float,width: float,reverse: bool):
	var left := world_x-camera
	if left>=1280 or left+width<=0: return
	assert(source_x>=0 and source_x+width<=MURAL_WIDTH+0.001)
	var scale_x := PANORAMA.get_width()/MURAL_WIDTH
	var region := Rect2(source_x*scale_x,0,width*scale_x,PANORAMA.get_height())
	p.draw_set_transform(Vector2(left+(width if reverse else 0),-77),0,Vector2(-1 if reverse else 1,1))
	p.draw_texture_rect_region(PANORAMA,Rect2(0,0,width,848),region)
	p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func paint(p):
	draw_mural_section(p,0,0,ARCH,false)
	for i in PAIRS*2:
		draw_mural_section(p,ARCH+i*BAY_WIDTH,ARCH-BAY_WIDTH,BAY_WIDTH,i%2==0)
	draw_mural_section(p,ARCH+EXTRA_WIDTH,ARCH,MURAL_WIDTH-ARCH,false)
	if camera<TRACK_FEET.x+176:
		var track := TRACK_FEET-Vector2(camera,0)
		p.draw_set_transform(track,0,Vector2(1,0.075))
		p.draw_circle(Vector2(0,-4),119,Color(0.12,0.08,0.12,0.48))
		p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		p.draw_texture_rect(p.CASTLE.TRANSPORT,Rect2(track-Vector2(159,152),Vector2(318,152)),false)
		for i in 5:
			var age := fmod(time*0.72+i*0.2,1.0)
			p.draw_circle(track+Vector2(88+age*22+5*sin(age*5),-121-age*55),3+age*8,Color(0.57,0.54,0.56,0.32*(1-age)))
	for lane_index in 3:
		if lane_index==1: draw_platforms(p)
		for foe in p.patrol:
			if roundi(foe.y)!=lane_index: continue
			var frame := int(absf(foe.x)/24)%2
			if foe.punch>=0.22: frame=2
			if foe.z>=0: frame=3 if foe.z<0.32 else 4
			p.draw_enemy(Vector2(foe.x-camera,p.GROUND_Y+foe.y*p.LANE_WIDTH),2,frame,1-smoothstep(0.48,0.75,foe.z),foe.heading)
		if lane_index==roundi(p.lane_depth/p.LANE_WIDTH):
			var feet := Vector2(p.rider_x-camera,p.GROUND_Y+p.lane_depth)
			p.draw_set_transform(feet,0,Vector2(1,0.20))
			p.draw_circle(Vector2.ZERO,36,Color(0.12,0.07,0.08,0.42))
			p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
			if invulnerable<=0 or fmod(invulnerable,0.16)<0.11: p.draw_rider(feet-Vector2(0,p.altitude),p.facing)
	var hint := "Cruzá el patio y seguí a Vultureman hacia el taller."
	if p.rider_x>=1740: hint = "Atravesá la galería y llegá al taller."
	if locked: hint = "Los guardias cierran el paso. Cambiá de carril para enfrentarlos."
	if encounter: hint = "Esquivá la franja de descarga." if not vulnerable() else "¡Se trabó la máquina! Atacá a Vultureman en el carril central."
	if hp<=0: hint = "¡Vultureman cayó! El camino está libre."
	elif obstacle_hint>0: hint = "Rodeá el pilar por el carril de abajo."
	p.draw_rect(Rect2(0,0,1280,76),Color(0.07,0.055,0.10,0.91))
	p.caption(Vector2(30,46),"Nivel 6 · Fortaleza de Plun-Darr   /   "+p.HEROES[p.hero],26)
	p.stage_status=("Vultureman %d/%d" % [hp,6*p.boss_scale()]) if encounter else "%d%%" % int(100*p.rider_x/END)
	p.caption(Vector2(1030,50),p.lives_text(),21)
	if p.mode=="fortress_done":
		p.draw_rect(Rect2(272,227,736,318),Color("#231d30"))
		p.caption(Vector2(341,324),"¡El taller de Vultureman cayó!" if hp<=0 else "Se agotaron las vidas",32)

func draw_platforms(p):
	if camera<LOOKOUT.end.x:
		platform(p,LOOKOUT)
	if retreat_time<7:
		var run := clampf(retreat_time/1.05,0,1)
		var jump := clampf((retreat_time-1.05)/0.72,0,1)
		var after := maxf(0,retreat_time-1.77)
		var feet := Vector2(lerpf(905,LOOKOUT.end.x-32,run)+185*jump+after*460-camera,
			lerpf(LOOKOUT.position.y+3,LOOKOUT.end.y,jump)-68*sin(PI*jump))
		var frame := 7 if retreat_time>=0 and fmod(time,0.36)<0.22 else 0
		if jump>0 and jump<1: frame = 5
		elif after>0 and after<0.14: frame = 6
		if retreat_time>=0 and (jump<=0 or after>=0.14):
			p.walk_boss(feet,1,feet.x+camera,1,119)
		else:
			p.draw_set_transform(feet,0,Vector2(-1 if retreat_time>=0 else 1,1))
			boss_sprite(p,Vector2.ZERO,frame,145)
			p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

	var bx := BENCH-camera
	if bx<1490:
		platform(p,WORKSHOP_DECK)
		var lift := smoothstep(2.68,3.45,cycle)*(1-smoothstep(6.05,6.82,cycle))
		var frame := 0 if cycle<0.85 else (1 if cycle<2.05 else 2)
		if cycle>=2.30: frame = 3
		if cycle>=2.55: frame = 4
		if lift>0: frame = 5
		if cycle>=3.28 and cycle<3.45: frame = 6
		if vulnerable(): frame = 11 if hurt>0.55 else 8+int(time*5)%3
		var bench_y: float = p.GROUND_Y+p.LANE_WIDTH
		p.draw_texture_rect_region(p.CASTLE.OPERATOR,Rect2(bx-117,bench_y-95,72,95),Rect2(0,133,87,115))
		if hp>0 and vulnerable():
			var lamp := Vector2(bx-84,bench_y-65)
			p.draw_circle(lamp,6+2*sin(time*14),Color("#ed8b3a"))
		if hp<=0:
			draw_faint(p,bx,bench_y,lift)
		else:
			boss_sprite(p,Vector2(bx,lerpf(WORKSHOP_DECK.position.y+3,bench_y,lift)),frame,194)
		if hp>0 and encounter and cycle>=0.85 and cycle<2.38:
			var y: float = p.GROUND_Y+target_lane*p.LANE_WIDTH
			if cycle<2.05:
				for i in 32: p.draw_line(Vector2(i*42,y),Vector2(i*42+24,y),Color(1,0.61,0.22,0.8),4)
			else:
				for i in 50:
					var x := i*26
					p.draw_line(Vector2(x,y-20+8*sin(x+time*34)),Vector2(x+26,y-20+8*sin(x+26+time*34)),Color("#a6f7ff"),6)

const FAINT = preload("res://thundercats/vulture-faint.png")
# Each pivot follows the supporting boot or knee through the fall.
const FAINT_CELLS := [
	Rect2(122,22,312,471), Rect2(581,70,326,426), Rect2(1080,120,390,373),
	Rect2(65,634,405,343), Rect2(525,700,438,266), Rect2(984,748,547,238)
]
const PIVOTS := [Vector2(157,465),Vector2(186,414),Vector2(222,360),
	Vector2(239,329),Vector2(296,250),Vector2(370,222)]
const FAINT_TIMES := [0.19,0.36,0.51,0.64,0.78]

func draw_faint(p,bx: float,ground: float,lift: float):
	var start_y := lerpf(WORKSHOP_DECK.position.y+3,ground,lift)
	var landing := 0.44*(1.0-lift)
	if collapse<landing:
		var t := collapse/landing
		boss_sprite(p,Vector2(bx,lerpf(start_y,ground,t*t)),5,194)
		return
	var age := collapse-landing
	var pose := 0
	while pose<FAINT_TIMES.size() and age>=FAINT_TIMES[pose]:
		pose+=1
	var scale_factor := 0.355
	var at := Vector2(bx,ground)
	var cell: Rect2 = FAINT_CELLS[pose]
	p.draw_set_transform(at-Vector2(32,0)*smoothstep(0,0.8,age),0,Vector2(1,0.105))
	p.draw_circle(Vector2.ZERO,38+44*smoothstep(0,0.8,age),Color(0.08,0.04,0.10,0.38))
	p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	p.draw_texture_rect_region(FAINT,Rect2(at-PIVOTS[pose]*scale_factor,cell.size*scale_factor),cell)