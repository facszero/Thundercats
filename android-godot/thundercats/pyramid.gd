extends "res://thundercats/chapter.gd"

const LAND = preload("res://thundercats/pyramid-exterior.webp")
const DOOR = preload("res://thundercats/pyramid-door.webp")
const RAT = preload("res://thundercats/ratar-poses.webp")
const EMITTER = preload("res://thundercats/bridge-winch.webp")
const EXTRA := 7000.0
const ROAD := 1400.0+EXTRA
const RATE := 93.0
const POSTS := [935.0,1410.0,1890.0, 2650.0,3010.0,3460.0, 4150.0,4550.0,5010.0,5470.0, 6090.0,6510.0,6880.0, 7620.0,7970.0,8350.0,8810.0]
const MINES := [3,5,8,10,12,15]
const SALVOS := [6,9,11,14,16]
# Distance at which each dive crosses the middle of the roof, between volleys.
const DIVES := [945.0,1550.0,2540.0,3110.0,4100.0,5150.0,6580.0,7910.0]
var flyers:Array=[]

func prepare_dives(count:int):
	for i in count:
		var flyer:=Diver.new()
		flyer.offset=(i-(count-1)*0.5)*78
		flyers.append(flyer)

func down_wing(p):
	for flyer in flyers:flyer.down_wing(p)

var follow_up:=-1.0
var shot_mines:Array[bool]=[]
const ART_SCALE := 1.46
const GATE := 1773.0*ART_SCALE+EXTRA
const RAT_X := GATE-205
enum Phase { TANK, DISMOUNT, FIGHT, ENTER }
var slithe_art := preload("res://thundercats/plundarr.gd").new()
var phase := Phase.TANK
var clock := 0.0
var shots: Array[float] = []
var fired := 0
var crushed := 0
var takeoff := Vector2.ZERO
var slithe
var slithe_hp := 4
var rat_hp := 4
var slithe_recoil := 0.0
var rat_recoil := 0.0
var slithe_fall := 0.0
const RAT_WALK=preload("res://thundercats/rat-walk.png")
var rat_stride:=0.0
var rat_moving:=false
var cycle := 0.0
var aim_lane := 1
var aim_x := 0.0
var rat_lane := 1.0
var next_lane := 1
var rounds := 0
var rat_heading := -1
var gate_open := 0.0
var sparks := 0.0
var impact := Vector2.ZERO

func on_foot() -> bool:
	return phase==Phase.FIGHT

func advance(p,dt: float,axis: float):
	clock+=dt
	sparks=maxf(0,sparks-dt)
	if phase==Phase.FIGHT:
		duel(p,dt,axis)
	else:
		time+=dt
		grace=maxf(0,grace-dt)
		match phase:
			Phase.TANK:
				var before:float=p.rider_x
				p.rider_x=clampf(before+axis*205*dt,210,390)
				var striking:bool=p.advance_foot_pose(dt,axis,before)
				p.distance=minf(ROAD,p.distance+dt*RATE)
				camera=p.distance
				for flyer in flyers:flyer.advance_wing(p,dt,striking,self)
				if fired<POSTS.size() and POSTS[fired]-camera<859:
					shots.append(POSTS[fired])
					shot_mines.append(fired in MINES)
					if fired in SALVOS:follow_up=1.28
					fired+=1
				if follow_up>=0:
					follow_up-=dt
					if follow_up<0:
						shots.append(POSTS[fired-1])
						shot_mines.append(false)
				for i in range(shots.size()-1,-1,-1):
					shots[i]-=dt*(145 if shot_mines[i] else 220)
					var sx:=shots[i]-camera
					var dx:float=(sx-p.rider_x)*p.facing
					if striking and dx>=-12 and dx<p.STRIKE_REACH[p.hero] and p.altitude<68:
						impact=Vector2(shots[i],p.DECK-49)
						sparks=0.4
						shots.remove_at(i);shot_mines.remove_at(i)
					elif absf(dx)<30 and p.altitude<55:
						hit_player(p)
						shots.remove_at(i);shot_mines.remove_at(i)
					elif sx< -35:shots.remove_at(i);shot_mines.remove_at(i)
				if crushed<POSTS.size() and POSTS[crushed]-camera<=610:
					impact=Vector2(POSTS[crushed],584)
					sparks=0.4
					crushed+=1
				if p.distance>=ROAD:
					takeoff=Vector2(camera+p.rider_x,p.DECK-p.altitude)
					phase=Phase.DISMOUNT
					clock=0
					shots.clear()
					shot_mines.clear()
			Phase.DISMOUNT:
				if clock>=0.9:
					p.rider_x=takeoff.x-145
					p.altitude=0
					p.vertical_speed=0
					p.grounded=true
					p.air_jump=true
					p.swing=0
					p.walking=false
					p.facing=1
					slithe=p.RoadFoe.new(ROAD+746,1,false)
					phase=Phase.FIGHT
					clock=0
					p.setup_foot_controls()
			Phase.ENTER:
				if clock>=1.15:p.finish_chapter(true)
	if p.hits>=p.MAX_LIVES and p.mode=="chapter":p.finish_chapter(false)
	p.queue_redraw()

func duel(p,dt: float,axis: float):
	var striking:=walk(p,dt,axis,ROAD+52,GATE+155)
	camera=move_toward(camera,clampf(p.rider_x-430,ROAD-145,EXTRA+LAND.get_width()*ART_SCALE-1280),dt*340)
	slithe_recoil=maxf(0,slithe_recoil-dt)
	rat_recoil=maxf(0,rat_recoil-dt)
	if slithe_hp>0:
		var contact:bool=p.chase(slithe,dt,true)
		if striking and slithe_recoil<=0 and p.same_depth(slithe) and in_reach(p,slithe.x,roundi(slithe.y)):
			slithe_hp-=1
			p.castle_audio.impact()
			slithe_recoil=0.52
			slithe.punch=-1
			slithe.cooldown=0.7
		elif contact:hit_player(p)
	else:slithe_fall+=dt
	rat_moving=false
	if rat_hp>0:
		var before:=cycle
		cycle+=dt
		if cycle<1.45:
			aim_lane=p.lane
			aim_x=p.rider_x
			rat_heading=-1 if aim_x<RAT_X else 1
			var previous:=rat_lane
			rat_lane=move_toward(rat_lane,float(next_lane),dt*2.4)
			rat_moving=previous!=rat_lane
			rat_stride+=absf(previous-rat_lane)*4
		if striking and rat_recoil<=0 and in_reach(p,RAT_X,roundi(rat_lane)):
			rat_hp-=1
			p.castle_audio.impact()
			rat_recoil=0.54
		elif before<2.55 and cycle>=2.55 and p.in_lane(aim_lane) and p.altitude<78 and (p.rider_x-RAT_X)*(aim_x-RAT_X)>=0:
			hit_player(p)
		if cycle>=4.45:
			cycle=0
			rounds+=1
			next_lane=[1,2,0][rounds%3]
	if slithe_hp==0 and rat_hp==0:
		gate_open=minf(1,gate_open+dt*0.92)
		if gate_open>=1 and absf(p.rider_x-GATE)<82 and p.in_lane(0) and p.grounded:
			takeoff=Vector2(p.rider_x,p.GROUND_Y+p.lane_depth)
			phase=Phase.ENTER
			clock=0
			p.setup_foot_controls()

func backdrop(p):
	var zoom:=lerpf(1.02,ART_SCALE,smoothstep(0,ROAD,p.distance))
	var pan:=camera-EXTRA if camera>=ROAD else camera*1400.0/ROAD
	var origin:=Vector2(-pan,618-581*zoom)
	p.draw_texture_rect(LAND,Rect2(origin,LAND.get_size()*zoom),false)
	# Keep the horizon distant while the sand moves at track speed.
	var opacity:=1-smoothstep(ROAD-580,ROAD,camera)
	if opacity>0:
		var scroll:=fposmod(camera,1920.0)
		for i in 4:
			var x:=i*960-scroll
			if x>=1280 or x+960<0:continue
			var a:=0.0 if i%2==0 else 0.44
			var b:=0.44-a
			var clear:=Color(1,1,1,0)
			var solid:=Color(1,1,1,opacity)
			p.draw_polygon(PackedVector2Array([Vector2(x,580),Vector2(x+960,580),Vector2(x+960,620),Vector2(x+960,721),Vector2(x,721),Vector2(x,620)]),
				PackedColorArray([clear,clear,solid,solid,solid,solid]),PackedVector2Array([Vector2(a,0.78),Vector2(b,0.78),Vector2(b,0.84),Vector2(b,0.98),Vector2(a,0.98),Vector2(a,0.84)]),LAND)
	var frame:=Rect2(origin+Vector2(1665,205)*zoom,Vector2(214,318)*zoom)
	var half:=DOOR.get_width()*0.5
	var visible_width:=1-smoothstep(0,1,gate_open)
	if visible_width>0:
		var width:=frame.size.x*0.5*visible_width
		var img:=Vector2(half*visible_width,DOOR.get_height())
		p.draw_texture_rect_region(DOOR,Rect2(frame.position,Vector2(width,frame.size.y)),Rect2(Vector2(half-img.x,0),img))
		p.draw_texture_rect_region(DOOR,Rect2(frame.end.x-width,frame.position.y,width,frame.size.y),Rect2(Vector2(half,0),img))

func combat_art(p):
	if rat_hp>0 and cycle>=1.45 and cycle<2.93:
		var start:=Vector2(RAT_X-camera,p.GROUND_Y+aim_lane*p.LANE_WIDTH-4)
		var direction:float=signf(aim_x-RAT_X)
		for i in 40:
			var pos:=start+Vector2(i*34*direction,0)
			if cycle<2.55:p.draw_line(pos,pos+Vector2(15*direction,0),Color("#e6ad69"),3,true)
			else:
				var a:=sin(i*2+time*23)*7
				var b:=sin((i+1)*2+time*23)*7
				p.draw_line(pos+Vector2(0,a-40),pos+Vector2(34*direction,b-40),Color("#ff79ce"),5,true)
	for lane in 3:
		if slithe!=null and roundi(slithe.y)==lane and slithe_fall<0.9:
			var feet:=Vector2(slithe.x-camera,p.GROUND_Y+slithe.y*p.LANE_WIDTH)
			var pose:=floori(slithe.stride/30)%4 if slithe.walking else 0
			if slithe.punch>=0:pose=8+mini(2,int(slithe.punch*7))
			if slithe_recoil>0.27 or slithe_hp==0:pose=11
			shadow(p,feet,48)
			slithe_art.draw_lizard(p,feet,slithe.heading,172,Color(1,1,1,1-smoothstep(0.38,0.9,slithe_fall)),pose)
		if roundi(rat_lane)==lane:
			var feet:=Vector2(RAT_X-camera,p.GROUND_Y+rat_lane*p.LANE_WIDTH)
			var pose:=0 if cycle<1.45 else (1 if cycle<2.55 else (2 if cycle<3.15 else 0))
			if rat_hp==0:pose=3
			shadow(p,feet,42)
			p.draw_set_transform(feet,0,Vector2(-rat_heading,1))
			if rat_moving and rat_hp>0 and rat_recoil<=0.36:
				var step:=floori(rat_stride)%4
				var cell:=RAT_WALK.get_size()/2
				p.draw_texture_rect_region(RAT_WALK,Rect2(-85,-152,168,168),Rect2(Vector2(step%2,step/2)*cell,cell))
			else:p.draw_texture_rect_region(RAT,Rect2(-92,-179.7,184,184),Rect2(pose*256,0,256,256),Color("#ffceb8") if rat_recoil>0.36 else Color.WHITE)
			p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		if on_foot():figures(p,lane)

func paint(p):
	backdrop(p)
	for i in range(crushed,POSTS.size()):
		if POSTS[i]-camera>1360:break
		var base:=Vector2(POSTS[i]-camera,619)
		shadow(p,base,56)
		p.draw_texture_rect(EMITTER,Rect2(base-Vector2(75,92),Vector2(150,92)),false)
	if phase==Phase.TANK or phase==Phase.DISMOUNT:
		var offset:=0.0 if phase==Phase.TANK else 1000*clock*clock
		var bob:=0.7*sin(p.distance/17)
		for flyer in flyers:
			if flyer.fall_age<0.86:
				var feet:Vector2=flyer.fall_at+Vector2(-flyer.fall_age*165,(p.GROUND_Y-flyer.fall_at.y)*smoothstep(0,0.54,flyer.fall_age))
				p.draw_enemy(feet,2,3 if flyer.fall_age<0.43 else 4,1-smoothstep(0.51,0.86,flyer.fall_age))
		p.draw_vehicle(offset,bob)
		for flyer in flyers:
			if flyer.wing.is_finite():
				var frame:=2 if flyer.wing.x>p.rider_x-28 and flyer.wing.x<p.rider_x+170 else int(time*9)%2
				p.draw_enemy(flyer.wing,2,frame)
		if phase==Phase.TANK:p.draw_rider(Vector2(p.rider_x,p.ROOF_FEET+bob-p.altitude),p.facing,true)
		else:
			var t:=clampf(clock/0.9,0,1)
			var feet:=takeoff.lerp(Vector2(takeoff.x-145,p.GROUND_Y),t)-Vector2(camera,130*sin(PI*t))
			var cell:=Vector2(p.hero%2,floori(p.hero/2.0))*256
			p.draw_texture_rect_region(p.LEAPS,Rect2(feet-Vector2(69,138),Vector2(138,138)),Rect2(cell,Vector2(256,256)))
		for i in shots.size():
			var loc:=Vector2(shots[i]-camera,p.DECK-49)
			if shot_mines[i]:p.draw_mine(loc)
			else:p.draw_rocket(loc)
	else:
		combat_art(p)
		if phase==Phase.ENTER:
			var t:=smoothstep(0,1.15,clock)
			var feet:=takeoff.lerp(Vector2(GATE,618-60*ART_SCALE),t)-Vector2(camera,0)
			var size:=Vector2(164,160)*(1-0.42*t)
			var frame:=floori(clock*9)%4
			p.draw_texture_rect_region(p.WALK_CYCLE,Rect2(feet-Vector2(size.x/2,size.y),size),Rect2(frame*192,p.hero*192,192,192),Color(1,1,1,1-smoothstep(0.65,1,t)))
	if sparks>0:p.draw_blast(impact-Vector2(camera,0),1-sparks/0.4)
	var hint:="Rompé el cerco con el tanque. Saltá los disparos o desvialos."
	var progress:="Cerco %d/5   ·   %d/%d"%[1+int(crushed>=3)+int(crushed>=6)+int(crushed>=10)+int(crushed>=13),crushed,POSTS.size()]
	if phase>=Phase.FIGHT:
		hint="Slithe te persigue. Cambiá de carril cuando Ratar-O alce las dagas."
		progress="Slithe %d · Ratar-O %d"%[slithe_hp,rat_hp]
		if slithe_hp==0 and rat_hp==0:hint="La puerta se abre. Entrá por el carril de arriba."
	hud(p,"Nivel 13 · Cerco de la Pirámide",hint,progress,"¡Entraste en la Pirámide Negra!")

class Diver:
	var offset:=0.0
	var next_dive:=0
	var wing:=Vector2.INF
	var spent:=false
	var fall_at:=Vector2.ZERO
	var fall_age:=2.0

	func advance_wing(p,dt:float,striking:bool,level):
		fall_age+=dt
		if next_dive>=level.DIVES.size():return
		var x:float=310+(level.DIVES[next_dive]+offset-level.camera)*3.65
		if x>1360:return
		if x< -80:
			wing=Vector2.INF
			next_dive+=1
			spent=false
			return
		var dive:=1-smoothstep(115,670,absf(x-310))
		wing=Vector2(x,193+sin(level.time*5)*10+dive*216)
		var gap:float=(x-p.rider_x)*p.facing
		var height:float=absf(wing.y-55-(p.ROOF_FEET-p.altitude-78))
		if striking and gap>=-18 and gap<p.STRIKE_REACH[p.hero] and height<80:
			down_wing(p)
		elif not spent and absf(gap)<46 and height<65:
			spent=true
			level.hit_player(p)

	func down_wing(p):
		if not wing.is_finite() or wing.x< -77 or wing.x>1357:return
		fall_at=wing
		fall_age=0
		wing=Vector2.INF
		next_dive+=1
		spent=false
		p.castle_audio.impact()
