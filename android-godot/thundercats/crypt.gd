extends "res://thundercats/chapter.gd"

const LAND = preload("res://thundercats/crypt-interior.webp")
const MUMMY = preload("res://thundercats/mumm-reveal.webp")
const IMMORTAL = preload("res://thundercats/mumm-immortal.webp")
const ALTAR := Vector2(2272,474)
const HALL_END := 1670.0
enum Phase { HALL, CHAMPIONS, SHADOWS, INVOCATION, DUEL, SEAL }
var phase := Phase.HALL
var clock := 0.0
var wave := 0
const NAMES:=["Monkian","Vultureman","Slithe"]
const MAX_HP:=[4,4,5]
const LINES:=["¡Te voy a aplastar!","¡Mi última creación va por vos!","¡Esta vez no vas a pasar!"]
const MONK=preload("res://thundercats/bridge-monk.webp")
const FALL=preload("res://thundercats/bridge-monk-fall.webp")
var bird=preload("res://thundercats/fortress.gd").new()
var lizard=preload("res://thundercats/plundarr.gd").new()
var champ
var champ_index:=0
var hp:=0
var down:=0.0
var bolt:=Vector2.INF
var bolt_speed:=0.0
var cycle:=0.0
var rush:=0
var seal_camera:=0.0
var seal_hero:=Vector2.ZERO
var seal_dir:=1

var round_index := 0
var true_hits := 3
var strength := 7
var hit_round := false
var recoil := 0.0
var foe
var flight_start := Vector2.ZERO
var destination := Vector2.ZERO
var lift := 0.0
var direction := -1
var wave_hit := false
var exile_start := Vector2.ZERO

func real_lane() -> int:
	return [1,0,2,0,1][round_index%5]

func shade_x(lane: int) -> float:
	return ALTAR.x+(lane-1)*90

func begin(next: Phase):
	phase=next
	clock=0
	recoil=0

func start_shadows(p):
	true_hits=3*p.boss_scale()
	round_index=0
	hit_round=false
	begin(Phase.SHADOWS)

func finish_shadows(p):
	if champ_index==1:
		begin(Phase.CHAMPIONS)
		spawn_champ(p)
	else:begin(Phase.INVOCATION)

func advance(p,dt: float,axis: float):
	if phase==Phase.SEAL:
		var old:=clock
		clock+=dt
		camera=lerpf(seal_camera,1632.0,smoothstep(0,1.6,clock))
		for cue in [0.18,1.4,2.45,5.05,5.84]:
			if old<cue and clock>=cue:p.castle_audio.impact(true)
		if old<3.4 and clock>=3.4:p.castle_audio.slithe_swing()
		if clock>=7.2:p.finish_chapter(true)
		p.queue_redraw()
		return
	var left:=70.0 if phase==Phase.HALL else HALL_END-80
	var right:=2840.0
	if phase==Phase.HALL:
		if wave<4 or not p.patrol.is_empty():right=850+wave*170
		else:right=HALL_END+35
	var striking:=walk(p,dt,axis,left,right)
	clock+=dt
	recoil=maxf(0,recoil-dt)
	match phase:
		Phase.HALL:
			if wave<4 and p.patrol.is_empty() and p.rider_x>=510+wave*225:
				var front:float=p.rider_x+560
				for i in (3 if wave<2 else 4):
					var behind:=wave>0 and i==1
					guard(p,p.rider_x-390 if behind else front+i*94,(wave+i)%3)
				wave+=1
			if p.update_foot_guards(dt,striking):hit_player(p)
			if wave==4 and p.rider_x>=HALL_END and p.patrol.is_empty():
				begin(Phase.CHAMPIONS)
				spawn_champ(p)
		Phase.CHAMPIONS:
			challenge(p,dt,striking)
		Phase.SHADOWS:
			var lane:=real_lane()
			if striking and not hit_round and in_reach(p,shade_x(lane),lane):
				hit_round=true
				true_hits-=1
				p.castle_audio.impact()
				recoil=0.4
				if true_hits==0:finish_shadows(p)
			if phase==Phase.SHADOWS:
				if clock>=2.3 and clock-dt<2.3 and not hit_round and p.in_lane(lane) and p.altitude<70:hit_player(p)
				if clock>=3.5:
					round_index+=1
					hit_round=false
					clock=0
		Phase.INVOCATION:
			if clock>=2.3:
				foe=p.RoadFoe.new(ALTAR.x,1,false)
				begin(Phase.DUEL)
		Phase.DUEL:
			duel(p,dt,striking)

	camera=clampf(p.rider_x-440,0,1760)
	if p.mode=="chapter" and p.hits>=p.MAX_LIVES:p.finish_chapter(false)
	p.queue_redraw()

func duel(p,dt: float,striking: bool):
	if clock<2.3:
		var contact:bool=p.chase(foe,dt,true)
		direction=foe.heading
		if contact:hit_player(p)
		flight_start=Vector2(foe.x,foe.y)
		destination=Vector2(clampf(p.rider_x,1710,2750),p.lane)
	elif clock<4.35:
		var t:=smoothstep(2.8,4.35,clock)
		foe.x=lerpf(flight_start.x,destination.x,t)
		foe.y=lerpf(flight_start.y,destination.y,t)
		lift=215*smoothstep(2.3,2.85,clock)*(1-smoothstep(3.88,4.35,clock))
		direction=1 if destination.x>=flight_start.x else -1
		foe.punch=-1
	else:
		lift=0
		var radius:=(clock-4.35)*420
		var gap:float=absf(p.rider_x-destination.x)
		if not wave_hit and clock<5.6 and absf(gap-radius)<38 and p.altitude<52:
			wave_hit=true
			hit_player(p)
	if striking and recoil<=0 and lift<65 and p.same_depth(foe) and in_reach(p,foe.x,roundi(foe.y)):
		strength-=1
		p.castle_audio.impact()
		recoil=0.65
		if strength==0:
			exile_start=Vector2(foe.x,p.GROUND_Y+foe.y*p.LANE_WIDTH)
			start_seal(p)
	if clock>=6.25:
		wave_hit=false
		clock=0

func body(p,texture:Texture2D,feet:Vector2,frame:int,size:float,heading:int,tint:=Color.WHITE):
	var flip:=heading if texture==MUMMY else -heading
	p.draw_set_transform(feet,0,Vector2(flip,1))
	p.draw_texture_rect_region(texture,Rect2(-size/2,-size*250/256,size,size),Rect2(frame*256,0,256,256),tint)
	p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func paint(p):
	p.draw_texture_rect(LAND,Rect2(-camera,-66,3040,795),false)
	if phase==Phase.SEAL:
		finale(p)
		if p.mode=="chapter":return
	for lane in 3:
		if phase==Phase.SEAL:break
		if phase==Phase.CHAMPIONS and roundi(champ.y)==lane:draw_champ(p)
		var floor_y:float=p.GROUND_Y+lane*p.LANE_WIDTH
		if phase==Phase.SHADOWS:
			var feet:=Vector2(shade_x(lane)-camera,floor_y)
			if lane==real_lane():
				shadow(p,feet,44)
				if clock>1.42 and not hit_round:
					var start:=Vector2(maxf(0,HALL_END-camera-80),floor_y)
					var end:=Vector2(1280,floor_y)
					var firing:=clock>=2.3 and clock<2.56
					if clock<2.3 or firing:p.draw_line(start,end,Color("#9ef4de") if firing else Color("#b09779"),7 if firing else 2,true)
			body(p,MUMMY,feet,3 if clock>1.42 else 0,181,-1,Color("#ffceac") if lane==real_lane() and recoil>0 else Color.WHITE)
		elif phase==Phase.INVOCATION and lane==1:
			var feet:=Vector2(ALTAR.x-camera,floor_y)
			var mix_value:=smoothstep(0.72,1.72,clock)
			shadow(p,feet,52)
			if mix_value<1:body(p,MUMMY,feet,3,181,-1,Color(1,1,1,1-mix_value))
			if mix_value>0:body(p,IMMORTAL,feet,0,246,-1,Color(1,1,1,mix_value))
			for i in 4:
				var t:=fmod(clock*0.78+i/4.0,1.0)
				var center:=feet-Vector2(0,t*229)
				p.draw_set_transform(center,0,Vector2(1,0.23))
				p.draw_arc(Vector2.ZERO,69-31*t,clock*5+i,clock*5+i+4.7,32,Color(0.54,0.97,0.83,sin(t*PI)),3,true)
				p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		elif phase==Phase.DUEL:
			if clock>=2.3 and clock<4.35 and lane==roundi(destination.y):
				var at:=Vector2(destination.x-camera,floor_y)
				p.draw_set_transform(at,0,Vector2(1,0.2))
				p.draw_arc(Vector2.ZERO,47+4*sin(time*10),0,TAU,30,Color("#f7ac65"),6,true)
				p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
			if clock>=4.35 and clock<5.6:
				var radius:=(clock-4.35)*420
				for side in [-1,1]:
					var x:float=destination.x+side*radius-camera
					p.draw_line(Vector2(x,floor_y-21),Vector2(x+5*side,floor_y+8),Color("#b6f7e3"),6,true)
			if roundi(foe.y)==lane:
				var feet:=Vector2(foe.x-camera,floor_y+(foe.y-lane)*p.LANE_WIDTH)
				shadow(p,feet,maxf(18,54-lift*0.12))
				var pose:=0
				if clock>=2.3:pose=2 if clock<4.35 else 3
				elif foe.punch>=0.18:pose=1
				if clock<2.3 and foe.walking and foe.punch<0:
					p.walk_boss(feet,2,foe.stride,direction,212,Color("#ffd1ab") if recoil>0.44 else Color.WHITE)
				else:body(p,IMMORTAL,feet-Vector2(0,lift),pose,246,direction,Color("#ffd1ab") if recoil>0.44 else Color.WHITE)
		figures(p,lane)
	var hint:="Cruzá el corredor y derrotá a los guardianes del sarcófago."
	var progress:="Oleada %d / 4"%wave if wave>0 else "Corredor"
	match phase:
		Phase.SHADOWS:
			hint="Buscá la figura que proyecta sombra y golpeala antes del conjuro."
			progress="Hechizo %d/%d" % [true_hits,3*p.boss_scale()]
		Phase.INVOCATION:
			hint="Los Antiguos Espíritus responden a Mumm-Ra…"
			progress="Invocación"
		Phase.DUEL:
			hint="Esquivá sus golpes. Cuando aterrice, saltá la onda y contraatacá."
			progress="Mumm-Ra %d/%d" % [strength,7*p.boss_scale()]
		Phase.SEAL:
			hint="Mumm-Ra vuelve al sarcófago. La Tercera Tierra está a salvo."
			progress="Victoria"
	hud(p,"Nivel 14 · La cámara de Mumm-Ra",hint,progress,"¡Salvaste la Tercera Tierra! Fin de la campaña.")

func spawn_champ(p):
	champ=p.RoadFoe.new(minf(2820,p.rider_x+610) if p.rider_x<2200 else p.rider_x-405,1,false)
	hp=MAX_HP[champ_index]*p.boss_scale()
	recoil=0
	down=0
	cycle=0
	rush=0
	bolt=Vector2.INF

func hurt_champ(p,damage:int):
	hp=maxi(0,hp-damage)
	champ.punch=-1
	champ.cooldown=0.74
	recoil=0.58
	p.castle_audio.impact(hp==0)
	if hp==0:bolt=Vector2.INF

func challenge(p,dt:float,striking:bool):
	champ.walking=false
	if hp<=0:
		down+=dt
		if down>=1.22:
			champ_index+=1
			if champ_index in [1,3]:
				start_shadows(p)
			else:spawn_champ(p)
		return
	var prev:=cycle
	cycle+=dt
	if cycle>=4.1:cycle=0
	if striking and recoil<=0 and p.same_depth(champ) and in_reach(p,champ.x,roundi(champ.y)):
		hurt_champ(p,1)
		return
	if champ_index==1 and cycle<2.0 and absf(champ.x-p.rider_x)>138:
		champ.heading=1 if p.rider_x>champ.x else -1
		if cycle<1:
			var previous:=Vector2(champ.x,champ.y)
			champ.y=move_toward(champ.y,p.lane,dt*3)
			champ.step_from(previous)
		if prev<1.4 and cycle>=1.4:
			bolt=Vector2(champ.x,roundi(champ.y))
			bolt_speed=champ.heading*365
			p.castle_audio.slithe_swing()
	elif champ_index==2 and cycle>=2.3 and cycle<3.44:
		if prev<2.3:
			rush=champ.heading
			p.castle_audio.slithe_swing()
		if cycle>2.9:
			champ.x=clampf(champ.x+rush*580*dt,1600,2820)
			if p.same_depth(champ) and absf(champ.x-p.rider_x)<58 and p.altitude<65:hit_player(p)
	elif recoil<0.31 and p.chase(champ,dt,true):hit_player(p)
	if bolt.is_finite():
		bolt.x+=bolt_speed*dt
		if striking and in_reach(p,bolt.x,int(bolt.y)):
			bolt=Vector2.INF
			p.castle_audio.impact()
		elif absf(bolt.x-p.rider_x)<30 and p.in_lane(int(bolt.y)) and p.altitude<80:
			bolt=Vector2.INF
			hit_player(p)
		elif bolt.x<1400 or bolt.x>3100:bolt=Vector2.INF

func draw_champ(p):
	var feet:=Vector2(champ.x-camera,p.GROUND_Y+champ.y*p.LANE_WIDTH)
	var tint:=Color(1,0.68 if recoil>0.4 else 1.0,0.63 if recoil>0.4 else 1.0,1-smoothstep(0.64,1.2,down))
	var pose:=0 if champ.punch<0 else (1 if champ.punch<0.32 else 2)
	shadow(p,feet,42*tint.a)
	if champ_index<2 and hp>0 and champ.walking and champ.punch<0:
		p.walk_boss(feet,champ_index,champ.stride,champ.heading,139 if champ_index==0 else 156,tint)
		return
	if champ_index==2:
		var frame:=floori(champ.stride/30)%4 if champ.walking else 0
		if pose!=0:frame=8+pose
		if cycle>=2.3 and cycle<3.44:frame=8 if cycle<2.9 else 10
		lizard.draw_lizard(p,feet,champ.heading,173,tint,11 if hp<=0 else frame)
		return
	p.draw_set_transform(feet,0,Vector2(-champ.heading,1))
	if champ_index==0:
		if hp<=0:pose=mini(2,int(down*5))
		p.draw_texture_rect_region(MONK if hp>0 else FALL,Rect2(-123,-240,246,246),Rect2(pose*256,0,256,256),tint)
	else:
		var frame:=11 if hp==0 else (1 if cycle<1.4 else 3 if cycle<2 else pose)
		p.draw_texture_rect_region(bird.VULTURE,Rect2(-96,-187,192,192),Rect2(frame%4*256,floori(frame/4.0)*256,256,256),tint)
	p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if bolt.is_finite():
		p.draw_set_transform(Vector2(bolt.x-camera,p.GROUND_Y+bolt.y*p.LANE_WIDTH-62),0,Vector2(-signf(bolt_speed),1))
		p.draw_rocket(Vector2.ZERO)
		p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)


func start_seal(p):
	seal_camera=camera
	seal_hero=Vector2(p.rider_x,p.GROUND_Y+p.lane_depth-p.altitude)
	seal_dir=1 if p.rider_x<ALTAR.x else -1
	grace=0
	p.swing=0
	p.walking=false
	p.fingers.clear()
	for control in p.controls.get_children():control.hide()
	if p.browser_pad:p.browser_pad.setMode("chapter_done")
	begin(Phase.SEAL)

func finale(p):
	var t:=clock
	var opening:=smoothstep(1.85,3.12,t)*(1-smoothstep(5.36,5.84,t))
	var pull:=smoothstep(3.18,5.08,t)
	var rage:=smoothstep(0.35,1.32,t)*(1-smoothstep(3.5,5.05,t))
	var core:=Vector2(2272-camera,209)
	var hero_at:=seal_hero.lerp(Vector2(2272-seal_dir*367,651),smoothstep(0,1.65,t))-Vector2(camera,0)
	shadow(p,hero_at,34)
	p.draw_rider(hero_at,seal_dir)
	p.draw_rect(Rect2(0,0,1280,720),Color(0.045,0.01,0.08,0.58*smoothstep(0,1,t)*(1-smoothstep(5.8,7,t))))
	if opening>0:
		# Slide both golden halves away from the actual center seam of the painted coffin.
		for side in [-1,1]:
			var src:=Rect2(1623+(0 if side==1 else -59),83,59,332)
			var panel:=Rect2(core+Vector2((0 if side==1 else -83)+side*opening*93,-184),Vector2(83,365))
			p.draw_texture_rect_region(LAND,panel,src)
		p.draw_set_transform(core,0,Vector2(opening,1))
		for i in 12:
			p.draw_circle(Vector2.ZERO,168-i*3,Color(0.16,1,0.76,0.025+i*0.008))
		p.draw_circle(Vector2.ZERO,139,Color("#050314"),true,-1,true)
		for i in 26:
			var f:=fposmod(i/26.0-t*0.68,1.0)
			var angle:=i*2.4+t*5+f*4
			p.draw_arc(Vector2.ZERO,28+110*f,angle,angle+f*2.8,26,Color(0.2+f*0.7,1,0.78,sin(PI*f)),2+f*3,true)
		p.draw_circle(Vector2.ZERO,46,Color.BLACK)
		p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	var point:=exile_start-Vector2(camera,110)
	var focus:=Vector2(640,376)
	var center:=point.lerp(focus,smoothstep(0.26,1.6,t))
	center+=Vector2(6*sin(t*51),5*cos(t*64))*rage
	center=center.lerp(core,pull)+Vector2(132*sin(pull*TAU),65*sin(pull*PI))*sin(PI*pull)
	if t<5.1:
		var size:=(246+275*smoothstep(0.35,1.6,t))*(1-pow(pull,3))
		for i in 10:
			p.draw_circle(center,size*(0.57-0.025*i),Color(1,0.14,0.03,0.055*rage))
		for i in 12:
			var ray:=Vector2.from_angle(i*TAU/12+0.25*t)
			var pts:=PackedVector2Array()
			for j in 8:
				pts.append(center+ray*(45+j*47)+ray.orthogonal()*sin(j*53+i*31+floorf(t*16))*26)
			p.draw_polyline(pts,Color(1,0.21,0.05,0.48*rage),7,true)
			p.draw_polyline(pts,Color(1,0.91,0.5,0.97*rage),2,true)
		var pose:=3 if t<0.5 else (0 if t<3.7 else 2)
		p.draw_set_transform(center,pull*pull*TAU*0.82,Vector2(-direction,1))
		p.draw_texture_rect_region(IMMORTAL,Rect2(-size/2,-size/2,size,size),Rect2(256*pose,0,256,256),Color(1+0.52*rage,1,1))
		p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		if t>0.8 and t<2.93:speech(p,center-Vector2(0,204),"¡NO! ¡Yo soy Mumm-Ra, el Inmortal!")
	for i in 70:
		var f:=fposmod(i*0.618+t*0.58,1.0)
		var angle:=i*2.4+f*3.0
		var pos:=core+Vector2.from_angle(angle)*(1-f)*760
		p.draw_line(pos,pos+(core-pos).normalized()*(9+19*f),Color(0.53,1,0.82,opening*sin(PI*f)),2.6,true)
	if t>5.8:
		var fade:=1-smoothstep(5.84,6.35,t)
		p.draw_rect(Rect2(0,0,1280,720),Color(0.7,1,0.86,0.72*fade))
		p.draw_arc(core,35+(1-fade)*510,0,TAU,72,Color(0.4,1,0.82,fade),6,true)
