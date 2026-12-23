extends RefCounted

const EMBLEM = preload("res://thundercats/special-emblem.webp")
const FULL_LOGO := 1.10
const FADE_START := FULL_LOGO+3.0
const END := FADE_START+0.70
var used := false
var clock := -1.0
var origin := Vector2.INF
var run_time := 0.0
var mounted := false
var facing := 1.0
var glow := GradientTexture2D.new()

func _init():
	var gradient:=Gradient.new()
	gradient.offsets=PackedFloat32Array([0,0.12,0.36,0.7,1])
	gradient.colors=PackedColorArray([Color("#fff2ad"),Color("#ffb135"),Color("#ff3620ed"),Color("#ce07158a"),Color("#bd031100")])
	glow.gradient=gradient
	glow.width=256
	glow.height=256
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(0.5,0.5)
	glow.fill_to=Vector2(1,0.5)

func reset():
	used=false
	clock=-1
	origin=Vector2.INF

func start() -> bool:
	if used or not origin.is_finite():return false
	used=true
	clock=0
	run_time=0.0 if mounted else absf(640-origin.x)/730
	return true

func advance(p,dt:float):
	var previous:=clock-run_time
	clock+=dt
	var t:=clock-run_time
	if previous<FULL_LOGO and t>=FULL_LOGO:sweep(p)
	if t>=END:clock=-1
	p.queue_redraw()

func paint(p):
	var t:=clock-run_time
	var center:=origin if mounted else Vector2(640,origin.y)
	var foot:=origin.lerp(center,clampf(clock/maxf(0.001,run_time),0,1))
	var returning:=smoothstep(FADE_START+0.14,END,t)
	foot=foot.lerp(origin,returning)
	p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if mounted:
		p.draw_set_transform(origin,0,Vector2(facing,1))
		p.draw_texture_rect_region(p.ATLAS,Rect2(-82,-160,164,160),Rect2(p.hero*256,170,256,250))
		p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	elif t<0 or returning>0 and returning<1:
		var cell:=Vector2(int(clock*12)%4,p.hero)*192
		var heading:=signf(640-origin.x)
		p.draw_set_transform(foot,0,Vector2((-heading if returning>0 else heading) if heading!=0 else 1,1))
		p.draw_texture_rect_region(p.WALK_CYCLE,Rect2(-82,-159,164,160),Rect2(cell,Vector2(192,192)))
		p.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	else:
		p.draw_texture_rect_region(p.ATLAS,Rect2(foot-Vector2(82,160),Vector2(164,160)),Rect2(p.hero*256,170,256,250))
	if t<0:return
	var energy:=smoothstep(0,1.05,t)
	var fade:=1-smoothstep(FADE_START,FADE_START+0.58,t)
	var at:Vector2=(center-Vector2(0,85)).lerp(Vector2(640,360),energy)
	p.draw_rect(Rect2(0,0,1280,720),Color(0.94,0.045,0.035,0.78*energy*fade))
	var radius:=lerpf(14,655,energy)
	p.draw_texture_rect(glow,Rect2(at-Vector2.ONE*radius,Vector2.ONE*radius*2),false,Color(1,1,1,fade))
	var reveal:=smoothstep(0.40,FULL_LOGO,t)
	if reveal>0:
		var size:=Vector2.ONE*lerpf(80,720,reveal)
		p.draw_texture_rect(EMBLEM,Rect2(at-size/2,size),false,Color(1,1,1,reveal*fade))

func visible_x(x:float,half_width:=0.0) -> bool:
	return x+half_width>=0 and x-half_width<=1280

func wound(hp:int,maximum:int) -> int:
	return maxi(0,hp-roundi(maximum*0.4))

func sweep(p):
	var camera:=0.0
	match p.mode:
		"chapter":camera=p.chapter.camera
		"fortress":camera=p.fortress.camera
		"mists":camera=p.mists.camera
	for foe in p.patrol:
		if foe.z<0 and visible_x(foe.x-camera,77):
			foe.z=0
			foe.fall_height=foe.lift
	match p.mode:
		"canopy":
			var c=p.canopy
			for foe in c.foes:
				var at:=Vector2(foe.x,p.GROUND_Y+foe.y*p.LANE_WIDTH)-Vector2(c.camera)
				if Rect2(0,0,1280,800).has_point(at) and foe.z<0:foe.z=0
			for branch in c.sentries:
				var guard=c.sentries[branch]
				if guard.z<0 and Rect2(-50,0,1380,820).has_point(Vector2(guard.x,c.BOUGHS[branch%c.BOUGHS.size()].position.y)-c.camera):guard.z=0
			for flyer in c.birds:
				var bird:Vector2=flyer.bird_position()-c.camera
				if (flyer.delay_x==0 or flyer.bird_time>=0) and flyer.bird_down<0 and Rect2(0,0,1280,800).has_point(bird):flyer.bird_down=0
		"fortress":
			if p.fortress.encounter and visible_x(p.fortress.BENCH-camera):p.fortress.hp=wound(p.fortress.hp,6*p.boss_scale())
		"ride":
			for i in range(p.skycutters.size()-1,-1,-1):
				var pos:Vector2=p.cutter_position(p.skycutters[i])
				if visible_x(pos.x,77):
					p.wrecks.append(Vector3(pos.x,pos.y,0))
					p.skycutters.remove_at(i)
			for i in range(p.mines.size()-1,-1,-1):
				var x:float=p.mines[i]-p.distance
				if visible_x(x,24):
					p.blasts.append(Vector3(x,p.DECK-26,0))
					p.mines.remove_at(i)
			if p.route==p.ESCORT:
				for guard in p.boarders:
					if guard.z<0 and visible_x(guard.x):guard.z=0
			if p.route==p.ESCORT and p.raider_age>=0 and p.raider_hit<0 and visible_x(p.raider_x+36*sin(p.escort_time*0.64)):p.raider_hit=0
			if p.road_boss!=null:
				var radius := 107.0 if p.road_boss.airborne else 77.0
				if visible_x(p.road_boss.x,radius):
					p.hit_road_boss(roundi(p.road_boss_max()*0.4))
		"chapter":chapter_damage(p,camera)

func chapter_damage(p,camera:float):
	var c=p.chapter
	match p.selected_level:
		8:
			if c.reveal>=0 and c.hp>0 and visible_x(c.apparition_x(c.true_lane())-camera):
				c.hp=wound(c.hp,7*p.boss_scale())
				if c.hp==0:c.escape=0
		9:
			if c.armor>0 and visible_x(c.raider(p).x):c.armor=wound(c.armor,5*p.boss_scale())
		10:
			if c.tug!=null and c.tug_hp>0 and visible_x(c.tug.x-camera,87):
				c.hurt_tug(p,roundi(c.TUG_MAX*p.boss_scale()*0.4))
			elif c.monk!=null and visible_x(c.monk.x-camera):c.hp=wound(c.hp,5*p.boss_scale())
		11:
			if c.armor>0 and c.machine_rect().position.x+0.57*c.MACHINE_SIZE.x<1280:c.armor=wound(c.armor,4*p.boss_scale())
		12:
			if c.phase==c.Phase.TANK:c.down_wing(p)
			if c.on_foot():
				if visible_x(c.slithe.x-camera):c.slithe_hp=wound(c.slithe_hp,4*p.boss_scale())
				if visible_x(c.RAT_X-camera):c.rat_hp=wound(c.rat_hp,4*p.boss_scale())
		13:
			if c.phase==c.Phase.CHAMPIONS and c.hp>0 and visible_x(c.champ.x-camera):
				c.hurt_champ(p,roundi(c.MAX_HP[c.champ_index]*p.boss_scale()*0.4))
			elif c.phase==c.Phase.SHADOWS and visible_x(c.shade_x(c.real_lane())-camera):
				c.true_hits=wound(c.true_hits,3*p.boss_scale())
				if c.true_hits==0:c.finish_shadows(p)
			elif c.phase==c.Phase.DUEL and visible_x(c.foe.x-camera):
				c.strength=wound(c.strength,7*p.boss_scale())
				if c.strength==0:
					c.exile_start=Vector2(c.foe.x,p.GROUND_Y+c.foe.y*p.LANE_WIDTH)
					c.start_seal(p)