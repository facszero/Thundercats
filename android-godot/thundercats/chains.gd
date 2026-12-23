extends "res://thundercats/chapter.gd"

const LAND = preload("res://thundercats/chains-land.webp")
const FORK := 1190.0
const GUIDE_X := FORK+335.0
const RELEASE := FORK+17*26.0
const HINGE := FORK+26*26.0
const GAP := Vector2(1670,1780)
const CAGES := [Vector2(2710,2),Vector2(5400,0),Vector2(8170,1),Vector2(10840,2),Vector2(13590,1),Vector2(16430,0)]
const END := 17320.0
var branch := -1
var cut := false
var fall := 0.0
var freed: Array[bool] = []
var release: Array[float] = []
var next_patrol := 4100.0
var last_guard_site := -1
var cleared_sites := 0
var missed := 0.0
var recovery_direction := 0.0

func _init():
	super()
	freed.resize(CAGES.size())
	freed.fill(false)
	release.resize(CAGES.size())
	release.fill(0.0)

func can_change(p) -> bool:
	return branch<0 or p.rider_x<FORK-50 or p.rider_x>GAP.y+95

func elevation(p) -> float:
	if branch!=0 or cut: return 0
	return 113*smoothstep(FORK,FORK+250,p.rider_x)

func advance(p,dt: float,axis: float):
	# A later patrol cannot close a checkpoint already cleared.
	if cleared_sites<CAGES.size() and freed[cleared_sites] and p.patrol.is_empty():
		cleared_sites+=1
	var limit: float = CAGES[cleared_sites].x+180 if cleared_sites<CAGES.size() else END
	if branch<0: limit=FORK
	var before: float = p.rider_x
	if recovery_direction!=0:
		axis=recovery_direction
	var striking := walk(p,dt,axis,65,limit)
	if p.rider_x<=GAP.x or p.rider_x>=GAP.y:
		recovery_direction=0
	if branch<0 and p.rider_x>=FORK and p.lane!=1 and p.in_lane(p.lane):
		branch=p.lane
	if not cut and branch>=0 and p.rider_x>= (RELEASE+8 if branch==0 else FORK+185):
		if branch==0:
			# Transfer the actual deck height into jump physics without changing world X.
			p.altitude+=elevation(p)
			p.vertical_speed=minf(p.vertical_speed,-460)
			p.grounded=false
			p.air_jump=true
			p.lane=2
		cut=true
	if cut: fall+=dt
	missed=maxf(0,missed-dt)
	# Stop at the lip when walking. A short landing inside the gap gets a
	# recovery jump, so the camera never snaps back to an earlier position.
	if p.rider_x>GAP.x and p.rider_x<GAP.y and p.grounded:
		if before<=GAP.x or before>=GAP.y:
			p.rider_x=GAP.x if before<=GAP.x else GAP.y
			p.walking=false
			missed=0.8
		else:
			recovery_direction=-1.0 if p.facing<0 else 1.0
			p.vertical_speed=-450
			p.grounded=false
			p.air_jump=false
	if p.rider_x>=next_patrol and next_patrol<END-1000:
		guard(p,p.rider_x+540,(last_guard_site+1)%3)
		guard(p,p.rider_x-390,(last_guard_site+2)%3)
		next_patrol+=2730
	for i in CAGES.size():
		var c: Vector2=CAGES[i]
		if i > last_guard_site and p.rider_x>=c.x-420:
			last_guard_site = i
			guard(p,c.x+210,int(c.y))
			guard(p,c.x+405,1)
		if not freed[i] and striking and in_reach(p,c.x,int(c.y)):
			freed[i]=true
			p.castle_audio.impact()
		if freed[i]: release[i]=minf(2.4,release[i]+dt)
	if p.update_foot_guards(dt,striking): hit_player(p)
	camera=clampf(p.rider_x-425,0,END-860)
	if p.hits>=5 or p.rider_x>=END: p.finish_chapter(p.hits<5)
	p.queue_redraw()

func deck_height(p,x: float) -> float:
	var y:float=p.GROUND_Y-113*smoothstep(FORK,FORK+250,x)
	return y

func bridge(p):
	var angle:=0.0
	if cut:
		angle=-0.48*smoothstep(0,0.72,fall)
	for support in [FORK+216,HINGE]:
		var foot:=Vector2(support-camera,p.GROUND_Y+6)
		var head:=Vector2(foot.x,deck_height(p,support))
		p.draw_line(foot,head,Color("#4b3c41"),13)
		p.draw_line(foot+Vector2(-4,0),head+Vector2(-4,0),Color("#977f69"),3)
	for i in 26:
		var x:=FORK+i*26.0
		var pivot:=Vector2(HINGE,deck_height(p,HINGE))
		var rotation:=angle if x>=RELEASE else 0.0
		var left:=Vector2(x,deck_height(p,x))-pivot
		var right:=Vector2(x+25,deck_height(p,x+25))-pivot
		p.draw_set_transform(pivot-Vector2(camera,0),rotation,Vector2.ONE)
		p.draw_colored_polygon(PackedVector2Array([left,right,right+Vector2(0,13),left+Vector2(0,13)]),Color("#583930"))
		p.draw_line(left,right,Color("#dea676"),4,true)
		p.draw_line(left+Vector2(0,8),right+Vector2(0,8),Color("#82533d"),2,true)
		var top:=left-Vector2(0,55)
		if i%4==0 or x==RELEASE:p.draw_line(top,left,Color("#645451"),7)
		var end:=right-Vector2(0,55)
		p.draw_line(top,end,Color("#453842"),5,true)
		p.draw_line(top,end,Color("#b29b84"),2,true)
	p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	p.draw_circle(Vector2(HINGE-camera,deck_height(p,HINGE)),6,Color("#ac9375"))

func cage(p,i: int):
	var c: Vector2=CAGES[i]
	var foot := Vector2(c.x-camera,p.GROUND_Y+c.y*p.LANE_WIDTH)
	if foot.x< -340 or foot.x>1570:return
	var lift := 185*smoothstep(0,0.85,release[i])
	var top:=foot-Vector2(0,153+lift)
	p.draw_line(Vector2(foot.x,-10),top,Color("#53494d"),6)
	
	if release[i]<2.2:
		p.draw_set_transform(foot+Vector2(105*maxf(0,release[i]-0.4),0),0,Vector2(0.8,0.8))
		p.draw_texture_rect_region(p.BERBIL,Rect2(-32,-95,64,95),Rect2(int(time*5)%2*96,0,96,144),Color(1,1,1,1-smoothstep(1.6,2.2,release[i])))
		p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	p.draw_texture_rect_region(p.VALLEY_GEAR,Rect2(top-Vector2(66,0),Vector2(132,156)),Rect2(219,0,820,960))

func paint(p):
	# Single valley vista above a road that scrolls at the actors' speed.
	var progress := camera/(END-860.0)
	p.draw_texture_rect_region(LAND,Rect2(-1960*progress,-280,3240,894),Rect2(0,0,2160,596))
	var tile_width := 1620.0
	var first := floori(camera/tile_width)
	for tile in range(first,first+2):
		var flip := tile%2==1
		var left := tile*tile_width-camera
		p.draw_set_transform(Vector2(left+(tile_width if flip else 0.0),613),0,Vector2(-1 if flip else 1,1))
		p.draw_texture_rect_region(LAND,Rect2(0,0,tile_width,124),Rect2(540,596,1620,124))
	p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	bridge(p)
	# The low route has two stone lips on either side of its jump.
	for edge in [GAP.x-105,GAP.y]:
		var lip:=Vector2(edge-camera,p.GROUND_Y+2*p.LANE_WIDTH)
		p.draw_texture_rect(p.LEDGE,Rect2(lip-Vector2(0,5),Vector2(105,35)),false)
	var hole:=Rect2(GAP.x-camera,p.GROUND_Y+2*p.LANE_WIDTH-7,GAP.y-GAP.x,19)
	p.draw_colored_polygon(PackedVector2Array([hole.position,hole.position+Vector2(36,-6),hole.position+Vector2(65,2),hole.position+Vector2(102,-4),hole.end,hole.position+Vector2(41,15)]),Color("#30242e"))
	var guide:=Vector2(GUIDE_X-camera,deck_height(p,GUIDE_X)+3)
	if fall<1.4:
		shadow(p,guide-Vector2(0,3),32)
		p.draw_texture_rect_region(GUIDE,Rect2(guide-Vector2(80,156),Vector2(160,160)),Rect2((1 if not cut else 0)*256,0,256,256),Color(1,1,1,1-smoothstep(0.6,1.4,fall)))
		var axle:=guide+Vector2(62,-27)
		p.draw_rect(Rect2(axle-Vector2(9,0),Vector2(18,26)),Color("#52362d"))
		p.draw_circle(axle,21,Color("#322331"))
		p.draw_circle(axle,17,Color("#955736"))
		p.draw_arc(axle,17,0,TAU,24,Color("#efb666"),3,true)
		var crank:=Vector2.from_angle(3*minf(fall,0.6))*17
		p.draw_line(axle-crank,axle+crank,Color("#e5bb67"),5)
	for lane in 3:
		for i in CAGES.size():
			if int(CAGES[i].y)==lane:cage(p,i)
		figures(p,lane,elevation(p))
	if not cut and absf(p.rider_x-(GUIDE_X))<570:speech(p,guide-Vector2(0,145),"¡Pasá! Yo sostengo el puente.")
	var hint:="Seguí las cadenas hasta el puente."
	if p.rider_x>690 and branch<0:hint="Arriba, el puente de Pumm-Ra. Abajo, la cornisa."
	elif branch>=0 and p.rider_x<GAP.y+95:hint="¡Soltó la cadena! Saltá la grieta de la cornisa." if cut else "Cruzá la pasarela."
	elif freed.count(true)==CAGES.size() and p.patrol.is_empty():hint="Seguí hasta el portón de Mongor."
	elif branch>=0:hint="Golpeá el candado en el carril de cada jaula y vencé a los guardias."
	if missed>0:hint="Saltá hacia adelante para cruzar la grieta."
	hud(p,"Nivel 8 · Valle de las Cadenas",hint,"Rescates %d/%d" % [freed.count(true),CAGES.size()],"Los cautivos están a salvo. Las huellas llevan a Mongor.")
