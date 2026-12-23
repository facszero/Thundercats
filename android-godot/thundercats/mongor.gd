extends "res://thundercats/chapter.gd"

const LAND = preload("res://thundercats/mongor-land.webp")
const PUMM = preload("res://thundercats/pumm-combat.webp")
const BRAZIER = preload("res://thundercats/brazier.webp")
const MUMMY = preload("res://thundercats/mumm-reveal.webp")
const ESCAPE_TIME := 3.6
const LAMPS := [Vector2(1480,0),Vector2(2780,2)]
const ARENA := 3590.0
const CENTER := 4210.0
const END := 4740.0
var lit := [false,false]
var last_guard_site := -1
var reveal := -1.0
var escape := -1.0
var cycle := 0.0
var round_index := 0
var hp := 7
var recoil := 0.0
var landed := false
var ambush_x := CENTER

func true_lane() -> int: return [1,0,2,0,1,2][round_index%6]

func apparition_x(lane: int) -> float:
	var x := CENTER+(lane-1)*112
	if lane==true_lane():
		var rush:=smoothstep(1.35,1.74,cycle)*(1-smoothstep(1.98,2.85,cycle))
		x=lerpf(x,ambush_x,rush)
	return x

func advance(p,dt: float,axis: float):
	var limit:=END
	for i in 2:
		if not lit[i] or (last_guard_site == i and not p.patrol.is_empty()):
			limit=LAMPS[i].x+195
			break
	var striking:=walk(p,dt,axis,ARENA-110 if reveal>=0 else 60.0,limit)
	for i in 2:
		var point:Vector2=LAMPS[i]
		if i > last_guard_site and p.rider_x>=point.x-360:
			last_guard_site = i
			guard(p,point.x+230,(i+1)%3)
			guard(p,point.x+455,int(point.y))
		if not lit[i] and striking and in_reach(p,point.x,int(point.y)):
			lit[i]=true
			p.castle_audio.impact()
	if p.update_foot_guards(dt,striking):hit_player(p)
	if lit[0] and lit[1] and p.rider_x>=ARENA and reveal<0:reveal=0
	if reveal>=0:
		reveal+=dt
		if hp<=0:
			escape+=dt
		elif reveal>=2.6:
			cycle+=dt
			recoil=maxf(0,recoil-dt)
			if cycle<1.30:ambush_x=clampf(p.rider_x,ARENA,END-40)
			var lane:=true_lane()
			var x:=apparition_x(lane)
			if striking and recoil<=0 and cycle>1.86 and in_reach(p,x,lane):
				hp-=1
				p.castle_audio.impact()
				recoil=0.63
				if hp==0:escape=0
			if cycle>=1.72 and not landed:
				landed=true
				if p.in_lane(lane) and absf(x-p.rider_x)<95 and p.altitude<75:hit_player(p)
			if cycle>=4.35:
				cycle=0
				round_index+=1
				landed=false
	camera=clampf(p.rider_x-430,0,END-900)
	if p.hits>=5 or escape>=ESCAPE_TIME:p.finish_chapter(p.hits<5)
	p.queue_redraw()

func sprite(p,feet: Vector2,frame: int,facing: int,tint: Color):
	var cell:=Vector2(frame%4,floori(frame/4.0))*256
	p.draw_set_transform(feet,0,Vector2(facing,1))
	p.draw_texture_rect_region(PUMM,Rect2(-100,-195,200,200),Rect2(cell,Vector2(256,256)),tint)
	p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func mummy(p,feet: Vector2,frame: int,height: float,facing: int,tint: Color):
	var cell:=Vector2(frame%4,floori(frame/4.0))*256
	p.draw_set_transform(feet,0,Vector2(facing,1))
	p.draw_texture_rect_region(MUMMY,Rect2(-height/2,-height*250/256,height,height),Rect2(cell,Vector2(256,256)),tint)
	p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func lamp(p,i: int):
	var point:Vector2=LAMPS[i]
	var foot:=Vector2(point.x-camera,p.GROUND_Y+point.y*p.LANE_WIDTH)
	shadow(p,foot,34)
	var frame:=0
	if lit[i]:
		frame=1+int((time+i*0.2)*7)%3
		var flame:=foot-Vector2(0,88)
		p.draw_circle(flame,46+2*sin(time*6+i),Color(1,0.48,0.12,0.065))
	p.draw_texture_rect_region(BRAZIER,Rect2(foot-Vector2(60,141),Vector2(120,144)),Rect2(frame*160,0,160,192))

func transformation(p,feet: Vector2):
	var t:=escape
	var mix_amount:=smoothstep(0.24,0.92,t)
	var move:=smoothstep(2.0,3.5,t)
	var at:=feet+Vector2(270*move,0)
	if mix_amount<1: sprite(p,feet,9,-1,Color(1,1,1,1-mix_amount))
	var frame:=0
	if t>=0.88: frame=mini(3,1+floori((t-0.88)/0.26))
	if t>=2.0: frame=4+int((t-2.0)*9)%3
	if t>=2.77: frame=7
	if t>=2.99: frame=mini(11,9+floori((t-2.99)/0.2))
	var alpha:=mix_amount*(1-smoothstep(3.35,ESCAPE_TIME,t))
	shadow(p,at,42*alpha)
	if alpha>0: mummy(p,at,frame,214,-1 if t<2.0 else 1,Color(1,1,1,alpha))
	# Wisps gather around the discarded disguise during the crossfade.
	if t>0.15 and t<1.15:
		var phase:=t-0.15
		for i in 5:
			var q:=fmod(phase+i*0.2,1.0)
			var center:=feet+Vector2(0,-22-140*q)
			p.draw_set_transform(center,0,Vector2(1,0.26))
			p.draw_arc(Vector2.ZERO,38+29*q,phase*5+i,phase*5+i+1.8,16,Color(0.5,0.86,1,0.8*sin(PI*phase)),3,true)
		p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func paint(p):
	p.draw_texture_rect(LAND,Rect2(-camera,-230,END+380,1070),false)
	if reveal>=0 and reveal<2.6:
		var foot:=Vector2(CENTER-camera,p.GROUND_Y)
		mummy(p,foot+Vector2(107,-125),3,268,-1,Color(0.11,0.075,0.15,0.88*smoothstep(0,0.65,reveal)))
		sprite(p,foot,9,-1,Color.WHITE)
		speech(p,foot-Vector2(0,180),"¿Todavía confiás en mí?")
	for lane in 3:
		for i in 2:
			if int(LAMPS[i].y)==lane:lamp(p,i)
		if reveal>=2.6 and escape<0:
			var real_body:=lane==true_lane()
			var feet:=Vector2(apparition_x(lane)-camera,p.GROUND_Y+lane*p.LANE_WIDTH)
			if real_body:shadow(p,feet,53)
			var frame:=4 if cycle<0.8 else (5 if cycle<1.35 else (6 if cycle<1.98 else (7 if cycle<2.85 else 0)))
			if real_body and cycle>2.04 and cycle<2.85:
				frame=floori(absf(ambush_x-apparition_x(lane))/32)%4
			if real_body and recoil>0.36:frame=8
			sprite(p,feet,frame,1 if p.rider_x>feet.x+camera else -1,Color.WHITE)
		figures(p,lane)
	if escape>=0:
		transformation(p,Vector2(apparition_x(true_lane())-camera,p.GROUND_Y+true_lane()*p.LANE_WIDTH))
	var hint:="Acercate al primer brasero y golpeá el cuenco para avivar sus brasas."
	if lit[0]:hint="Seguí bajo la arcada y encendé el segundo brasero."
	if lit[0] and lit[1]:hint="Entrá en la cámara iluminada y buscá al guía."
	if not p.patrol.is_empty():hint="Despejá la cámara y encendé el brasero en su carril."
	if reveal>=0:hint="¡La sombra del guía es la de Mumm-Ra!"
	if reveal>=2.6:hint="Solo el verdadero proyecta sombra. Esquivá su embestida y contraatacá."
	if escape>=0:hint="Mumm-Ra abandona el disfraz y escapa hacia el desierto."
	hud(p,"Nivel 9 · Ruinas de Mongor",hint,"Pumm-Ra %d/%d" % [hp,7*p.boss_scale()] if reveal>=0 else "Fuegos %d/2"%(int(lit[0])+int(lit[1])),"Mumm-Ra escapó. El disfraz de Pumm-Ra quedó atrás.")
