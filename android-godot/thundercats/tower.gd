extends "res://thundercats/chapter.gd"

const LAND = preload("res://thundercats/tower-road.webp")
const TRANSPORT = preload("res://thundercats/plundarr-machine.webp")
const ROOF_POSE = preload("res://thundercats/jack-roof.webp")
const APPROACH := 76.0
const RAID := 5.6
var volley := 3.0
var shells: Array[Vector2] = []
var burst := Vector2.ZERO
var sparks := 0.0
var armor := 5
var stagger := 0.0
var escaped := 0.0

func truck_x() -> float:
	return 886 + 85*sin(time*0.56) + 24*cos(time*1.2)

func raider(p) -> Vector2:
	var roof := Vector2(truck_x()-68,476)
	if time<APPROACH: return roof
	var beat:=fmod(time-APPROACH,RAID)
	var board:=Vector2(383,p.ROOF_FEET)
	if beat<1.15 or beat>4.15: return roof
	var t:=clampf((beat-1.15)/0.8,0,1)
	if beat>=3.35: t=1-clampf((beat-3.35)/0.8,0,1)
	return roof.lerp(board,t)-Vector2(0,sin(PI*t)*152)

func advance(p,dt: float,axis: float):
	var striking:=walk(p,dt,axis,213,394)
	p.distance+=dt*280
	stagger=maxf(0,stagger-dt)
	sparks=maxf(0,sparks-dt)
	if armor==0:
		escaped+=dt
		if escaped>=2.2: p.finish_chapter(true)
	else:
		volley-=dt
		if volley<=0:
			shells.append(Vector2(truck_x()-120,p.DECK-36))
			volley=lerpf(4.2,2.85,time/APPROACH) if time<APPROACH else RAID
		for i in range(shells.size()-1,-1,-1):
			shells[i].x-=410*dt
			var dx:float=(shells[i].x-p.rider_x)*p.facing
			if striking and p.altitude<72 and dx>=-12 and dx<p.STRIKE_REACH[p.hero]:
				p.castle_audio.impact()
				burst=shells[i]
				sparks=0.4
				shells.remove_at(i)
			elif absf(dx)<29 and p.altitude<55:
				hit_player(p)
				shells.remove_at(i)
			elif shells[i].x< -42: shells.remove_at(i)
		if time>=APPROACH:
			var pos:=raider(p)
			var dx:float=(pos.x-p.rider_x)*p.facing
			var beat:=fmod(time-APPROACH,RAID)
			if striking and stagger<=0 and dx>=-30 and dx<p.STRIKE_REACH[p.hero] and absf(pos.y-p.ROOF_FEET+p.altitude)<82:
				armor-=1
				p.castle_audio.impact()
				stagger=0.64
				if armor==0:shells.clear()
			elif beat>=2.9 and beat-dt<2.9 and stagger<=0 and absf(dx)<105 and p.altitude<70:
				hit_player(p)
		if p.hits>=p.MAX_LIVES:p.finish_chapter(false)
	p.queue_redraw()

func transport(p,x: float,feet_y: float,width: float):
	var h:=width*TRANSPORT.get_height()/float(TRANSPORT.get_width())
	shadow(p,Vector2(x,feet_y-2),width*0.39)
	var bounds := Rect2(x-width/2,feet_y-h,width,h)
	p.draw_texture_rect(TRANSPORT,bounds,false)
	p.draw_transport_tracks(bounds,p.distance+x)

func paint(p):
	var pan:=smoothstep(0,APPROACH+3,time)
	p.draw_texture_rect(LAND,Rect2(-900*pan,0,2180,720),false)
	# Scroll the near edge at road speed throughout the fight, including after the tower passes.
	var tile_width:=1086.0
	var shift:=fmod(p.distance,tile_width*2)
	for i in 4:
		p.draw_set_transform(Vector2(i*tile_width-shift+(tile_width if i%2 else 0),620),0,Vector2(-1 if i%2 else 1,1))
		p.draw_texture_rect_region(LAND,Rect2(0,0,tile_width,100),Rect2(0,624,1086,100))
	p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	var departing:=smoothstep(0,2.1,escaped)*750
	transport(p,truck_x()+365+departing,596,305)
	transport(p,truck_x()+departing,624,364)
	var beat:=fmod(maxf(0,time-APPROACH),RAID)
	if armor>0:
		var frame:=0
		if time>=APPROACH:
			if beat>=1.15 and beat<1.95 or beat>=3.35 and beat<4.15:frame=1
			elif beat>=2.55 and beat<3.12:frame=2
			if stagger>0.4:frame=3
		if time<APPROACH or beat<1.15 or beat>=4.15:
			var size:=Vector2(124,124.0*ROOF_POSE.get_height()/ROOF_POSE.get_width())
			var feet:=Vector2(truck_x()-89,492)
			p.draw_texture_rect(ROOF_POSE,Rect2(feet-Vector2(size.x/2,size.y),size),false)
		elif beat<1.55 or beat>3.8:
			p.draw_enemy(raider(p),1,frame)
	var bob:=sin(p.distance/19)*0.65
	p.draw_vehicle(0,bob)
	if armor>0 and time>=APPROACH and beat>=1.55 and beat<=3.8:
		p.draw_enemy(raider(p),1,3 if stagger>0.4 else (2 if beat>=2.55 and beat<3.12 else 1))
	p.draw_rider(Vector2(p.rider_x,p.ROOF_FEET+bob-p.altitude),p.facing,true)
	for shell in shells:
		p.draw_rocket(shell)
	if sparks>0:p.draw_blast(burst,1-sparks/0.4)
	var hint:="Perseguí al convoy. Saltá los proyectiles o desvialos con tu arma."
	if time>=APPROACH:hint="Jackalman aborda el tanque. Golpealo cuando aterrice en la cubierta."
	if armor==0:hint="La retaguardia cayó. El convoy huye hacia el Puente de la Luz."
	hud(p,"Nivel 10 · Torre de los Augurios",hint,"Jackalman %d/%d" % [armor,5*p.boss_scale()] if time>=APPROACH else "Convoy %d%%" % int(100*minf(time/APPROACH,1)), "¡Paso libre hacia el Puente de la Luz!")