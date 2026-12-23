extends "res://thundercats/chapter.gd"

const LAND = preload("res://thundercats/desert-panorama.webp")
const MACHINE = preload("res://thundercats/desert-raider.webp")
const SAND = preload("res://thundercats/desert-sink.webp")
const SPEED := 255.0
const ARRIVAL := 22.0
const PERIOD := 6.6
const SINK_TIMES := [6.0,12.6,19.1]
const REAR_WHEEL := 320.0
const MACHINE_SIZE := Vector2(530,265)
var encounter := false
var beat := 0.0
var armor := 4
var parried := false
var pushed := false
var collapse := -1.0
var finish := 0.0
var flashes := 0.0
var spark_at := Vector2.ZERO
var passed := 0

func tank_x() -> float:
	if not pushed:return 0
	return -78*smoothstep(2.9,3.48,beat)*(1-smoothstep(4.25,5.35,beat))

func machine_rect() -> Rect2:
	var advance:=smoothstep(0.45,1.95,beat)*(1-smoothstep(3.1,4.3,beat))
	var entry:=1-smoothstep(ARRIVAL-3,ARRIVAL,time)
	var x:=844+entry*530-advance*445+14*sin(time*1.2)*(1-advance)
	var y:=614+sin(time*14)*1.1
	if parried:
		x+=115*smoothstep(2,3.4,beat)
		y+=20*smoothstep(3.1,3.75,beat)*(1-smoothstep(4.6,5.6,beat))
	if armor==0:
		x-=finish*320
		y+=minf(34,finish*17)
	return Rect2(Vector2(x,y-MACHINE_SIZE.y),MACHINE_SIZE)

func coupling() -> Vector2:
	var machine:=machine_rect()
	return machine.position+machine.size*Vector2(0.04,0.29)

func jolt(p):
	collapse=0
	if p.altitude<45:hit_player(p)

func advance(p,dt: float,axis: float):
	var striking:=walk(p,dt,axis,212,392)
	p.distance+=SPEED*dt
	flashes=maxf(0,flashes-dt)
	if collapse>=0:
		collapse+=dt
		if collapse>0.7:collapse=-1
	if armor==0:
		finish+=dt
		if finish>=3:p.finish_chapter(true)
	elif time<ARRIVAL:
		if passed<SINK_TIMES.size() and time>=SINK_TIMES[passed]:
			passed+=1
			jolt(p)
	else:
		encounter=true
		var previous:=beat
		beat+=dt
		if beat>=PERIOD:
			beat-=PERIOD
			parried=false
			pushed=false
		var target:=coupling()
		var dx:float=(target.x-p.rider_x)*p.facing
		if not parried and beat>=1.8 and beat<2.9 and striking and dx>=-18 and dx<=p.STRIKE_REACH[p.hero] and absf(p.DECK-p.altitude-45-target.y)<82:
			parried=true
			armor-=1
			p.castle_audio.impact()
			spark_at=target
			flashes=0.38
		if previous<2.9 and beat>=2.9 and not parried:pushed=true
		if previous<3.6 and beat>=3.6 and pushed:jolt(p)
	if p.hits>=p.MAX_LIVES:p.finish_chapter(false)
	p.queue_redraw()

func ground(p):
	var size:=Vector2(2172,724)
	var pan:=smoothstep(0,ARRIVAL+15,time)
	p.draw_texture_rect(LAND,Rect2(-890*pan,-4,size.x,size.y),false)
	# Blend the moving foreground into the dunes, mirroring alternate strips at their joints.
	var width:=1086.0
	var scroll:=fmod(p.distance,width*2)
	for i in 4:
		p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		var x:=i*width-scroll
		var a:=0.0 if i%2==0 else 0.5
		var b:=0.5-a
		p.draw_polygon(PackedVector2Array([Vector2(x,570),Vector2(x+width,570),Vector2(x+width,617),Vector2(x,617)]),
			PackedColorArray([Color(1,1,1,0),Color(1,1,1,0),Color.WHITE,Color.WHITE]),
			PackedVector2Array([Vector2(a,574.0/724),Vector2(b,574.0/724),Vector2(b,621.0/724),Vector2(a,621.0/724)]),LAND)
		p.draw_set_transform(Vector2(x+(width if i%2 else 0),617),0,Vector2(-1 if i%2 else 1,1))
		p.draw_texture_rect_region(LAND,Rect2(0,0,width,103),Rect2(0,621,width,103))
	p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func pit(p,x: float,remaining: float):
	if x< -220 or x>1490:return
	var open:=smoothstep(0,0.29,-remaining)
	var rect:=Rect2(x-167,597,334,86)
	var cell:=Vector2(SAND.get_width()/2.0,SAND.get_height())
	p.draw_texture_rect_region(SAND,rect,Rect2(Vector2.ZERO,cell))
	if open>0:p.draw_texture_rect_region(SAND,rect,Rect2(Vector2(cell.x,0),cell),Color(1,1,1,open))
	if remaining<2.5 and remaining> -0.55:
		for i in 8:
			var t:=fmod(time*1.6+i*0.21,1.0)
			var dust:=Vector2(x+sin(i*13.7)*110-17*t,619-42*t)
			p.draw_circle(dust,3+8*t,Color(0.96,0.75,0.46,0.64*(1-t)))

func paint(p):
	ground(p)
	for t:float in SINK_TIMES:
		pit(p,REAR_WHEEL+(t-time)*SPEED,t-time)
	if encounter and armor>0:
		var until:=3.6-beat
		pit(p,REAR_WHEEL-78+until*SPEED,until)
	var vehicle:=machine_rect()
	shadow(p,Vector2(vehicle.get_center().x+44,610),146)
	p.draw_texture_rect(MACHINE,vehicle,false)
	raider_tracks(p,vehicle,p.distance+vehicle.position.x)
	if encounter and beat>=1.5 and beat<2.9 and not parried:
		p.draw_arc(coupling(),17+3*sin(time*12),0,TAU,28,Color("#ffdf77"),3,true)
	var offset:=tank_x()
	var bounce:=0.0
	if collapse>=0:bounce=sin(PI*collapse/0.7)*19
	var bob:=sin(p.distance/19)*0.7
	p.draw_vehicle(offset,bob,true,bounce)
	if grace<=0 or fmod(grace,0.16)<0.11:
		p.draw_rider(Vector2(offset+p.rider_x,p.ROOF_FEET+bob+bounce-p.altitude),p.facing,true)
	if flashes>0:p.draw_blast(spark_at,1-flashes/0.38)
	var hint:="Cuando las grietas lleguen a las orugas, saltá para evitar la sacudida."
	if time>=ARRIVAL-3:hint="Avanzá sobre el techo y golpeá el enganche amarillo cuando brille."
	if pushed:hint="¡Ratar-O empuja! Saltá antes de que la arena ceda."
	if armor==0:hint="¡La máquina quedó atrás! Seguí las huellas hasta la Pirámide Negra."
	var progress:="Ratar-O %d/%d" % [armor,4*p.boss_scale()] if encounter else "Dunas %d/3" % passed
	hud(p,"Nivel 12 · Arenas Hundidas",hint,progress,"¡Ruta abierta hacia la Pirámide Negra!")

var belt := Curve2D.new()
const AXLES := [Vector2(271,291),Vector2(401,291),Vector2(533,291)]

func raider_tracks(p,bounds: Rect2,travel: float):
	if bounds.position.x>=1280 or bounds.end.x<=0:return
	if belt.point_count==0:
		for side in 2:
			var hub:=Vector2(542 if side==0 else 244,286)
			for i in 17:
				var angle:=(side-0.5)*PI+i*PI/16
				belt.add_point(hub+Vector2.from_angle(angle)*54)
		belt.add_point(belt.get_point_position(0))
	var scale_xy:=bounds.size/MACHINE.get_size()
	var basis:=Transform2D(0,scale_xy,0,bounds.position)
	var travel_px:=travel/scale_xy.x
	p.draw_belt(belt,basis,travel_px,32,false,7.0)
	# Clip the rotating spokes behind the fixed connecting rod.
	for axle:Vector2 in AXLES:
		var angle:=travel_px/49.0
		p.draw_set_transform_matrix(basis*Transform2D(0,axle))
		for span in [Vector2(0.51,2.63),Vector2(3.21,6.21)]:
			for i in 96:
				var a:=lerpf(span.x,span.y,i/96.0)
				var b:=lerpf(span.x,span.y,(i+1)/96.0)
				var u:=Vector2.from_angle(a)
				var v:=Vector2.from_angle(b)
				var phase:=fposmod(a-angle,PI/3)
				var shade:=Color("#332323") if phase<0.56 else Color("#f7ab21") if phase<0.98 else Color("#ffd469")
				p.draw_colored_polygon(PackedVector2Array([u*23,u*40,v*40,v*23]),shade)
		p.draw_arc(Vector2.ZERO,43,angle,angle+1.15,12,Color("#ffed9e"),2.4,true)
	p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
