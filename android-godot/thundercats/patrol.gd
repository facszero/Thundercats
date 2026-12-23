extends Node2D

const CANOPY = preload("res://thundercats/canopy.gd")
var canopy: RefCounted
const FORTRESS = preload("res://thundercats/fortress.gd")
var fortress: RefCounted
const MISTS = preload("res://thundercats/mists.gd")
var mists: RefCounted
const CHAINS = preload("res://thundercats/chains.gd")
const MONGOR = preload("res://thundercats/mongor.gd")
const TOWER = preload("res://thundercats/tower.gd")
const LIGHT_BRIDGE = preload("res://thundercats/light_bridge.gd")
const DESERT = preload("res://thundercats/desert.gd")
const PYRAMID = preload("res://thundercats/pyramid.gd")
const CRYPT = preload("res://thundercats/crypt.gd")
var chapter: RefCounted
const CASTLE_ROUTE := 3
const CASTLE = preload("res://thundercats/plundarr.gd")
var castle: RefCounted
const CASTLE_AUDIO = preload("res://thundercats/plundarr_audio.gd")
var castle_audio := CASTLE_AUDIO.new()
var creak := AudioStreamPlayer.new()

func play_creak():
	if not creak.playing: creak.play()
const HEROES = ["Lion-O", "Cheetara", "Panthro", "Tygra"]
const ROUTES = ["Salida del Cubil", "Paso de los Mutantes"]
const ENEMY_MOTION = preload("res://thundercats/enemy-motion.webp")
const FIELDS = preload("res://thundercats/fields.webp")
const WAGON_BODY = preload("res://thundercats/wagon-body.webp")
const WHEEL = preload("res://thundercats/wagon-wheel.webp")
const FIELD_ROAD = preload("res://thundercats/field-road.webp")
const VILLAGERS = preload("res://thundercats/berbil-villagers.webp")
const BERBIL = preload("res://thundercats/berbil-yellow.webp")
const THIRD_EARTH_MAP = preload("res://thundercats/third-earth-map.png")
const ESCORT := 2 # Keep the existing combat route indices for their assets and waves.
var deck_index := 0
var escort_time := 0.0
var raider_age := -1.0
var raider_hit := -1.0
var raider_x := 0.0
var arrival := 0.0
var rescue_hint := 0.0
const DROP_TIME := 0.82
var water_time := 0.0
var dismount := 0.0
var departure_x := 334.0
var departure_altitude := 0.0
var air_jump := true
var fallen: Array[Vector4] = [] # Starting foot position, elapsed time, sprite row.
var recoil_at := Vector2.ZERO
const VILLAGE = preload("res://thundercats/berbil-gate.webp")
const CHIEFS = ["Monkian","Jackalman"]
const WAVES = [
	[1050,1830,2590,3290,4010,4780],
	[1000,1540,2250,2820,3440,4020,4530,5000]
]
var boss_hp := 0
var boss_time := 0.0
var boss_flash := 0.0
const ATLAS = preload("res://thundercats/heroes.webp")
const LEAPS = preload("res://thundercats/leaps.webp")
const WALK_CYCLE = preload("res://thundercats/walk-cycle.webp")
const WALK_FRAME_DISTANCE = 30.0
const TANK = preload("res://thundercats/thundertank-illustrated.webp")
const TERRAIN = preload("res://thundercats/terrain.webp")
const TITLE = preload("res://thundercats/title.webp")
const LINEUP = preload("res://thundercats/lineup.webp")
const CUBIL = preload("res://thundercats/cubil.webp")
const POSES = preload("res://thundercats/poses.png")
const WEAPONS = preload("res://thundercats/weapon-strikes.webp")
# Wind-up and extension for each weapon, with the horizontal pivot between the boots.
const WEAPON_FRAMES = [
	[Rect2(74,0,391,369), Rect2(590,0,780,369)],
	[Rect2(49,369,391,389), Rect2(549,397,818,361)],
	[Rect2(20,758,440,374), Rect2(493,758,888,374)]
]
const WEAPON_PIVOTS = [Vector2(184,200),Vector2(188,236),Vector2(209,245)]
const STRIKE_REACH = [164.0,236.0,239.0,259.0]
const SKYCUTTER = preload("res://thundercats/monkian-skycutter.webp")
const CUTTER_HIT = preload("res://thundercats/skycutters-hit.webp")
const VERGE = [preload("res://thundercats/verge-rock.webp"), preload("res://thundercats/verge-grass.webp"), preload("res://thundercats/verge-bush.webp")]
const RIDGE = [0,-3,1,-1,-6,-2,0,-4,0]
const WRECK_TIME = 0.64
const HEIGHT = 160.0 # Standing height of Garbin in Gordian.
const DECK = 431.0
const ROOF_FEET := DECK+10.0
func road_length() -> float:
	return 16200.0 if route==0 else (9600.0 if route==CASTLE_ROUTE else 5400.0)

func road_boss_max() -> int:
	return 5 if route==0 else (8 if route==CASTLE_ROUTE else 6)*boss_scale()

func road_waves() -> Array:
	var waves:Array=[[1,2,0],[2,0,1],[0,2,1],[1,0,2],[2,1,0]] if route==1 else PATROL_WAVES
	return waves+waves+waves if hard else waves
const LEDGE = preload("res://thundercats/ledge.webp")
const LANE_WIDTH := 33.0
const PATROL_WAVES = [[1,2],[0,1],[2,0]]
var lane := 0
var lane_depth := 0.0
var lane_travel := 0.0
var chief_lane := 0
var patrol_wave := 0
var patrol_delay := 0.7
class RoadFoe:
	var x: float
	var y: float # Lane coordinate; fractional while moving between lanes.
	var z := -1.0 # Time since defeat.
	var heading := -1
	var punch := -1.0
	var cooldown := 0.0
	var spacing := 0.0
	var reserves:=0
	var walking:=false
	var stride:=0.0
	func step_from(previous:Vector2):
		var distance:=Vector2(x-previous.x,(y-previous.y)*106).length()
		walking=distance>0.001
		stride=fmod(stride+distance,480.0)
	var airborne: bool
	var passes := 0
	var flight := 0.0
	var target_x := 640.0
	var start_x: float
	var lift := 0.0
	var fall_height := 0.0
	var contact := false
	func _init(entry_x: float, entry_lane: float, flies: bool):
		x = entry_x
		start_x = x
		y = entry_lane
		airborne = flies
		if flies: lift = 300

var patrol: Array[RoadFoe] = []
var road_boss: RoadFoe

const GROUND_Y = 618.0
const STEPS = [Rect2(300,526,218,92), Rect2(602,435,208,183), Rect2(902,345,320,273)]
const LEVEL_NAMES = [
	"1 · Salida del Cubil",
	"2 · Campos de la Prosperidad",
	"3 · Paso de los Mutantes",
	"4 · Reino de las Copas",
	"5 · Camino a Plun-Darr",
	"6 · Fortaleza de Plun-Darr",
	"7 · Bosque de las Nieblas",
	"8 · Valle de las Cadenas",
	"9 · Ruinas de Mongor",
	"10 · Torre de los Augurios",
	"11 · Puente de la Luz",
	"12 · Arenas Hundidas",
	"13 · Cerco de la Pirámide",
	"14 · La cámara de Mumm-Ra"
]
var selected_level := 0
var test_mode := false
var hard:=false
var difficulty_buttons:Array[Button]=[]
var raiders_left:=1

func copies() -> int:
	return 3 if hard else 1

func boss_scale() -> int:
	return 2 if hard and selected_level!=0 else 1

func choose_difficulty(value:bool):
	hard=value
	for i in difficulty_buttons.size():
		var b:=difficulty_buttons[i]
		var active:=i==int(hard)
		b.set_pressed_no_signal(active)
		b.add_theme_color_override("font_pressed_color",Color("#fff2cf"))
		b.add_theme_color_override("font_color",Color("#ddd6c9"))
		for state in ["normal","hover","hover_pressed","pressed","focus"]:
			var panel:=StyleBoxFlat.new()
			panel.bg_color=Color("#92202b" if hard else "#116355") if active else Color("#171323")
			panel.border_color=Color("#ffcc72") if active or state=="focus" else Color("#796264")
			panel.set_border_width_all(3 if active or state=="focus" else 1)
			if state=="focus":panel.bg_color=Color.TRANSPARENT
			panel.skew=Vector2(-0.12,0)
			b.add_theme_stylebox_override(state,panel)
	queue_redraw()
var walker := Vector2.ZERO
var grounded := true
var facing := 1.0
var stride := 0.0
var walking := false
var hero := 0
var route := 0
var mode := "intro"
var distance := 0.0
var altitude := 0.0
var vertical_speed := 0.0
var rider_x := 300.0
const MAX_LIVES := 5
var hits := 0:
	set(value):
		if value>hits: castle_audio.impact(true)
		hits=value

func lives_text() -> String:
	return "Vidas %d/%d" % [maxi(0,MAX_LIVES-hits),MAX_LIVES]

var skycutters: Array[float] = []
var mines: Array[float] = []
var fingers := {}
var swing := 0.0
var recovery := 0.0
var blasts: Array[Vector3] = [] # Screen x, y and elapsed seconds.
var wrecks: Array[Vector3] = []
var special := preload("res://thundercats/special.gd").new()
var special_button: Button
var controls := Control.new()
var left: Button
var right: Button
var browser_pad: JavaScriptObject
var browser_input: JavaScriptObject
var touch_overlay := false
var browser_axis := 0.0

var engine_box:=StyleBoxFlat.new()
var mobile

func _ready():
	engine_box.bg_color=Color("#a56b38")
	engine_box.border_color=Color("#523728")
	engine_box.set_border_width_all(3)
	engine_box.set_corner_radius_all(10)
	add_child(controls)
	add_child(castle_audio)
	add_child(creak)
	creak.stream = preload("res://thundercats/rope-creak.wav")
	creak.volume_db = -10
	if OS.has_feature("android") or "--mobile" in OS.get_cmdline_user_args():
		mobile=preload("res://thundercats/mobile/pad.gd").new()
		add_child(mobile)
		touch_overlay=true
	if OS.has_feature("web"):
		browser_pad = JavaScriptBridge.get_interface("thunderPad")
		if browser_pad:
			test_mode = browser_pad.testMode == true
			browser_input = JavaScriptBridge.create_callback(on_browser_input)
			touch_overlay = browser_pad.connectGame(browser_input)
			browser_pad.setMode(mode)
	await RenderingServer.frame_post_draw
	await get_tree().create_timer(3.0).timeout
	if mode == "intro":
		show_selector()

func driver() -> int:
	return 0 if hero == 2 else 2

func clear_controls():
	special.clock=-1
	special.origin=Vector2.INF
	special_button=null
	castle_audio.set_driving(false)
	fingers.clear()
	if mobile:mobile.sync()
	browser_axis = 0
	if browser_pad: browser_pad.setMode(mode)
	for child in controls.get_children():
		controls.remove_child(child)
		child.queue_free()
	if mode in ["ride","walk","canopy","fortress","mists","chapter"]:
		var menu := button("Menú",Vector2(1154,12),Vector2(108,56),show_selector)
		menu.modulate=Color.TRANSPARENT
		menu.focus_mode = Control.FOCUS_NONE
		special_button=button("Especial",Vector2(773,633),Vector2(140,68),activate_special)
		special_button.visible=not touch_overlay
		special_button.disabled=special.used
		if browser_pad:browser_pad.setSpecial(not special.used)

func button(title: String, pos: Vector2, extent: Vector2, action: Callable) -> Button:
	var b := Button.new()
	var arrows := {"◀":Vector2.LEFT,"▶":Vector2.RIGHT,"▲":Vector2.UP,"▼":Vector2.DOWN}
	if arrows.has(title):
		b.set_meta("arrow",title)
		b.draw.connect(draw_arrow.bind(b,arrows[title]))
	else:
		b.text = title
	if mode=="chapter_done":
		b.add_theme_font_override("font",ARCADE)
		b.add_theme_color_override("font_color",Color("#fff1c4"))
		for state in ["normal","hover","pressed","focus"]:
			var style:=StyleBoxFlat.new()
			style.bg_color=Color("#972736") if state!="normal" else Color("#301e32")
			style.set_border_width_all(2)
			style.border_color=Color("#e9a547")
			style.skew=Vector2(-0.12,0)
			b.add_theme_stylebox_override(state,style)
	b.position = pos
	b.size = extent
	b.add_theme_font_size_override("font_size", 23)
	if action.is_valid(): b.pressed.connect(action)
	controls.add_child(b)
	if touch_overlay and mode in ["ride","walk","canopy","fortress","mists","chapter"] and title in ["◀","▶","Atacar","Saltar"]:
		b.hide()
	return b

func on_browser_input(args: Array):
	if mode=="epilogue" and str(args[0])=="return":
		choose_level(0)
		return
	if mode not in ["ride","walk","canopy","fortress","mists","chapter"]: return
	match str(args[0]):
		"special": activate_special()
		"axis": browser_axis = clampf(float(args[1]),-1,1)
		"jump": jump()
		"up": change_lane(-1)
		"down": change_lane(1)
		"attack": attack()

func show_selector():
	if not test_mode: selected_level = 0
	mode = "select"
	clear_controls()
	if test_mode:
		button("Cambiar nivel",Vector2(918,394),Vector2(282,62),show_levels)
	for i in HEROES.size():
		var action := start_selected_level.bind(i)
		var b := button(HEROES[i], Vector2(80+i*288,622), Vector2(256,62), action)
		if i == 0: b.grab_focus()
	difficulty_buttons.clear()
	for i in 2:
		var pick:=button("FÁCIL" if i==0 else "DIFÍCIL",Vector2(490+i*160,298),Vector2(148,60),choose_difficulty.bind(i==1))
		pick.toggle_mode=true
		pick.add_theme_font_override("font",ARCADE)
		difficulty_buttons.append(pick)
	choose_difficulty(hard)
	queue_redraw()

func show_levels():
	if not test_mode: return
	mode = "levels"
	clear_controls()
	for i in LEVEL_NAMES.size():
		var b := button(LEVEL_NAMES[i],Vector2(157+490*floori(i/7.0),120+63*(i%7)),Vector2(474,54),choose_level.bind(i))
		if i==selected_level: b.grab_focus()
	button("Volver",Vector2(480,573),Vector2(320,60),show_selector)
	queue_redraw()

func choose_level(index: int):
	selected_level = index
	show_selector()

func start_selected_level(index: int):
	match selected_level:
		0: start_run(index,0)
		1: start_run(index,ESCORT)
		2: start_run(index,1)
		3:
			hero = index
			start_canopy()
		4: start_run(index,CASTLE_ROUTE)
		5: start_fortress(index)
		6: start_mists(index)
		7,8,9,10,11,12,13: start_chapter(index,selected_level)

func reset_road():
	special.reset()
	taunts.clear()
	fight_clock=0
	lane = 0
	lane_depth = 0
	lane_travel = 0
	chief_lane = 0
	patrol_wave = 0
	patrol_delay = 0.7
	patrol.clear()
	road_boss = null

func road_controls() -> bool:
	return (mode=="chapter" and selected_level not in [9,11] and (selected_level not in [10,12] or chapter.on_foot())) or mode in ["fortress","mists"] or (mode=="canopy" and canopy.road_open) or mode=="walk" or (mode=="ride" and route!=ESCORT and dismount>=DROP_TIME)

func change_lane(direction: int):
	if special.clock>=0:return
	if mode=="walk" and walker.x>=STEPS[0].position.x: return
	if road_controls():
		var target := clampi(lane+direction,0,2)
		if mode=="chapter" and selected_level==7 and not chapter.can_change(self): return
		if mode=="chapter" and selected_level==10 and not chapter.can_change(self,target): return
		if mode=="mists" and target!=lane and not mists.can_enter_lane(self,target): return
		if mode=="fortress" and target!=lane and not fortress.can_change_lane(rider_x,target*LANE_WIDTH): return
		lane = target

func enable_lane_buttons():
	if browser_pad: browser_pad.setLanes(true)
	if touch_overlay: return
	for i in 2:
		var dir := i*2-1
		var b := button("▲" if dir<0 else "▼",Vector2(222+i*87,633),Vector2(80,68),Callable())
		b.focus_mode = Control.FOCUS_NONE
		b.button_down.connect(change_lane.bind(dir))

func start_walk(index: int):
	reset_road()
	air_jump = true
	hero = index
	mode = "walk"
	route = 0
	distance = 0
	walker = Vector2(128,GROUND_Y)
	vertical_speed = 0
	grounded = true
	facing = 1
	stride = 0
	walking = false
	clear_controls()
	left = button("◀", Vector2(30,633), Vector2(85,68), Callable())
	right = button("▶", Vector2(128,633), Vector2(85,68), Callable())
	var leap := button("Saltar",Vector2(1070,633),Vector2(180,68),Callable())
	leap.button_down.connect(jump)
	enable_lane_buttons()
	queue_redraw()

func start_run(index: int, stage: int):
	reset_road()
	air_jump = true
	dismount = 0
	departure_altitude = 0
	facing = 1
	fallen.clear()
	walking = false
	stride = 0
	hero = index
	route = stage
	mode = "ride"
	distance = 0
	hits = 0
	deck_index = 0
	boarders.clear()
	boarding_count=0
	next_boarder=1.3/copies()
	escort_time = 0
	raider_age = -1
	raiders_left=copies()
	raider_hit = -1
	arrival = 0
	rescue_hint = 0
	boss_hp = road_boss_max()
	if stage==CASTLE_ROUTE: castle = CASTLE.new()
	boss_time = 0
	boss_flash = 0
	altitude = 0
	vertical_speed = 0
	swing = 0
	recovery = 0
	rider_x = 174 if stage==ESCORT else 334
	mines.clear()
	blasts.clear()
	wrecks.clear()
	skycutters.clear()
	var markers: Array = [] if route==ESCORT else (CASTLE.MARKERS if route==CASTLE_ROUTE else WAVES[route])
	var extended := markers.duplicate()
	for offset in ([5400,10800] if route==0 else ([4500] if route==CASTLE_ROUTE else [])):
		for point in markers:
			if point+offset<road_length()-150: extended.append(point+offset)
	markers = extended
	for i in markers.size():
		var marker := float(markers[i])
		if i%2==(1 if route==CASTLE_ROUTE else route):
			skycutters.append(marker)
			if hard:
				skycutters.append(marker-185)
				skycutters.append(marker+185)
		else:
			mines.append(marker)
	clear_controls()
	castle_audio.set_driving(true)
	left = button("◀", Vector2(30,633), Vector2(85,68), Callable())
	right = button("▶", Vector2(128,633), Vector2(85,68), Callable())
	var jump_button := button("Saltar", Vector2(926,633), Vector2(146,68), Callable())
	var attack_button := button("Atacar", Vector2(1090,633), Vector2(160,68), Callable())
	jump_button.button_down.connect(jump)
	attack_button.button_down.connect(attack)
	for b in controls.get_children(): b.focus_mode = Control.FOCUS_NONE
	queue_redraw()

func start_canopy():
	reset_road()
	mode = "canopy"
	canopy = CANOPY.new()
	canopy.begin(self)
	setup_foot_controls()

func start_fortress(index: int):
	reset_road()
	selected_level = 5
	hero = index
	mode = "fortress"
	dismount = 0
	fortress = FORTRESS.new()
	fortress.hp*=boss_scale()
	reset_foot_hero()
	setup_foot_controls()

func finish_fortress(won: bool):
	if won:
		campaign_map(6)
		return
	mode = "fortress_done"
	clear_controls()
	button("Entrar al Bosque de las Nieblas" if won else "Reintentar",Vector2(420,375),Vector2(440,66),start_mists.bind(hero) if won else start_fortress.bind(hero)).grab_focus()
	button("Elegir héroe",Vector2(420,457),Vector2(440,66),show_selector)

func reset_foot_hero():
	rider_x = 128
	hits = 0
	grounded = true
	air_jump = true
	vertical_speed = 0
	altitude = 0
	facing = 1
	walking = false
	stride = 0
	swing = 0
	recovery = 0

func advance_foot_pose(dt: float,axis: float,before: float) -> bool:
	if axis!=0: facing = signf(axis)
	if not grounded:
		vertical_speed += 1660*dt
		altitude = maxf(0,altitude-vertical_speed*dt)
		if altitude==0:
			grounded = true
			air_jump = true
			vertical_speed = 0
	walking = grounded and (absf(rider_x-before)+lane_travel)>0.01
	if walking: stride = fposmod(stride+absf(rider_x-before)+lane_travel,4*WALK_FRAME_DISTANCE)
	swing = maxf(0,swing-dt)
	recovery = maxf(0,recovery-dt)
	return swing>0 and (hero==0 or swing<=0.22)

func enlist(guard:RoadFoe):
	guard.reserves=copies()-1
	patrol.append(guard)

func update_foot_guards(dt: float,striking: bool) -> bool:
	var received_hit := false
	for i in range(patrol.size()-1,-1,-1):
		var foe = patrol[i]
		if foe.z>=0:
			foe.z += dt
			if foe.z>0.75:
				if foe.reserves>0:
					var side:=1 if foe.x>=rider_x else -1
					var reinforcement:=RoadFoe.new(rider_x+side*(610+i*105),(lane+i+foe.reserves)%3,false)
					reinforcement.spacing=foe.spacing
					reinforcement.reserves=foe.reserves-1
					patrol[i]=reinforcement
				else:patrol.remove_at(i)
			continue
		var contact: bool = chase(foe,dt,false)
		var gap: float = (foe.x-rider_x)*facing
		if striking and same_depth(foe) and altitude<84 and gap>=-20 and gap<STRIKE_REACH[hero]:
			foe.z = 0
			castle_audio.impact()
		elif contact: received_hit = true
	return received_hit

func start_mists(index: int):
	reset_road()
	selected_level = 6
	hero = index
	mode = "mists"
	dismount = 0
	mists = MISTS.new()
	reset_foot_hero()
	setup_foot_controls()

func finish_mists(won: bool):
	if won:
		campaign_map(7)
		return
	mode = "mists_done"
	clear_controls()
	button("Entrar al Valle de las Cadenas" if won else "Reintentar",Vector2(420,375),Vector2(440,66),start_chapter.bind(hero,7) if won else start_mists.bind(hero)).grab_focus()
	button("Elegir héroe",Vector2(420,457),Vector2(440,66),show_selector)

func start_chapter(index: int,level: int):
	reset_road()
	selected_level = level
	hero = index
	mode = "chapter"
	dismount = 0
	match level:
		7: chapter = CHAINS.new()
		8: chapter = MONGOR.new()
		9: chapter = TOWER.new()
		10: chapter = LIGHT_BRIDGE.new()
		11: chapter = DESERT.new()
		12: chapter = PYRAMID.new()
		13: chapter = CRYPT.new()
	match level:
		8: chapter.hp*=boss_scale()
		9,11: chapter.armor*=boss_scale()
		10:
			chapter.hp*=boss_scale()
			chapter.tug_hp*=boss_scale()
		12:
			chapter.slithe_hp*=boss_scale()
			chapter.rat_hp*=boss_scale()
			chapter.prepare_dives(copies())
		13: chapter.strength*=boss_scale()
	reset_foot_hero()
	if level in [9,10,11,12]:
		rider_x = 332
		distance = 0
	setup_foot_controls()

func finish_chapter(won: bool):
	if won and selected_level==13 and (browser_pad or mobile):
		mode="epilogue"
		clear_controls()
		return
	if won and selected_level<13:
		campaign_map(selected_level+1)
		return
	mode = "chapter_done"
	clear_controls()
	var label := "Reintentar"
	var action := start_chapter.bind(hero,selected_level)
	if won:
		label = {7:"Entrar a las ruinas de Mongor",8:"Perseguir el convoy",9:"Ir al Puente de la Luz",10:"Entrar al desierto",11:"Asaltar la Pirámide Negra",12:"Entrar a la cámara",13:"Volver al Cubil"}.get(selected_level,"Elegir nivel")
		action = start_chapter.bind(hero,selected_level+1) if selected_level<13 else choose_level.bind(0)
	button(label,Vector2(420,375),Vector2(440,66),action).grab_focus()
	button("Elegir héroe",Vector2(420,457),Vector2(440,66),show_selector)

func setup_foot_controls():
	clear_controls()
	left = button("◀",Vector2(30,633),Vector2(85,68),Callable())
	right = button("▶",Vector2(128,633),Vector2(85,68),Callable())
	if road_controls(): enable_lane_buttons()
	elif browser_pad: browser_pad.setLanes(false)
	button("Saltar",Vector2(926,633),Vector2(146,68),Callable()).button_down.connect(jump)
	button("Atacar",Vector2(1090,633),Vector2(160,68),Callable()).button_down.connect(attack)
	for b in controls.get_children(): b.focus_mode = Control.FOCUS_NONE
	queue_redraw()

func sealing() -> bool:
	return mode=="chapter" and selected_level==13 and chapter.phase==chapter.Phase.SEAL

func activate_special():
	if sealing():return
	if special.start():
		if special_button:special_button.disabled=true
		if browser_pad:browser_pad.setSpecial(false)
		queue_redraw()

func jump():
	if sealing():return
	if special.clock>=0:return
	if mode in ["walk","canopy","fortress","mists","chapter"] and (grounded or air_jump):
		vertical_speed = -720 if grounded else minf(-620,vertical_speed-130)
		if not grounded: air_jump = false
		grounded = false
	elif mode == "ride" and (distance < road_length() or dismount >= DROP_TIME):
		if altitude <= 0 and vertical_speed <= 0:
			vertical_speed = 780.0
		elif air_jump:
			air_jump = false
			vertical_speed = maxf(720,vertical_speed+150)

func attack():
	if sealing():return
	if special.clock>=0:return
	if recovery<=0 and (mode in ["canopy","fortress","mists","chapter"] or (mode=="ride" and (distance<road_length() or dismount>=DROP_TIME))):
		swing = 0.23 if hero == 0 else 0.34
		castle_audio.swing(hero)
		recovery = 0.48

func _input(event):
	if mobile and mobile.handle(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_E and special_button:
		activate_special()
		return
	if mode not in ["ride","walk","canopy","fortress","mists","chapter"]: return
	if event is InputEventScreenTouch:
		if not event.pressed:
			fingers.erase(event.index)
		else:
			for b in controls.get_children():
				if b.visible and b.get_global_rect().has_point(event.position):
					if b == left: fingers[event.index] = -1
					elif b == right: fingers[event.index] = 1
					elif b.get_meta("arrow","") == "▲": change_lane(-1)
					elif b.get_meta("arrow","") == "▼": change_lane(1)
					elif b.text == "Saltar": jump()
					elif b.text == "Atacar": attack()
					elif b.text == "Menú": show_selector()
					break
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE, KEY_Z: jump()
			KEY_UP:
				if road_controls(): change_lane(-1)
				else: jump()
			KEY_DOWN: change_lane(1)
			KEY_X, KEY_J: attack()
			KEY_ESCAPE: show_selector()
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_UP: change_lane(-1)
			JOY_BUTTON_DPAD_DOWN: change_lane(1)
			JOY_BUTTON_A: jump()
			JOY_BUTTON_X: attack()

func finish_run(success: bool):
	if success:
		campaign_map({0:1,ESCORT:2,1:3,CASTLE_ROUTE:5}[route])
		return
	mode = "lost"
	clear_controls()
	button("Repetir recorrido",Vector2(420,375),Vector2(440,66),start_run.bind(hero,route)).grab_focus()
	button("Menú",Vector2(420,457),Vector2(440,66),show_selector)

const MAP_POINTS := [Vector2(448,502),Vector2(493,575),Vector2(620,525),Vector2(734,663),Vector2(772,512),Vector2(795,489),Vector2(964,514),Vector2(1073,425),Vector2(1100,497),Vector2(861,655),Vector2(578,801),Vector2(385,758),Vector2(185,860),Vector2(185,860)]

func campaign_map(next_level: int):
	selected_level = next_level
	mode = "campaign_map"
	clear_controls()
	button("Continuar con "+HEROES[hero],Vector2(914,373),Vector2(347,68),start_selected_level.bind(hero)).grab_focus()
	queue_redraw()

func draw_campaign_map():
	draw_rect(Rect2(0,0,1280,720),Color("#161720"))
	var area := Rect2(12,24,884,663)
	draw_texture_rect(THIRD_EARTH_MAP,area,false)
	var center: Vector2 = area.position+MAP_POINTS[selected_level]/Vector2(1448,1086)*area.size
	for i in 22:
		var spot := center+Vector2.from_angle(i*TAU/22)*23
		draw_circle(spot,3.7,Color("#321016"),true,-1,true)
		draw_circle(spot,2.6,Color("#ff4038"),true,-1,true)
	caption(Vector2(923,269),"Próximo destino",26)
	var label: String = LEVEL_NAMES[selected_level].get_slice(" · ",1)
	draw_string(ThemeDB.fallback_font,Vector2(923,320),label,HORIZONTAL_ALIGNMENT_LEFT,-1,22)

func _physics_process(dt):
	if mode not in ["ride","walk","canopy","fortress","mists","chapter"]: return
	if special.clock>=0:
		special.advance(self,dt)
		return
	fight_clock+=dt
	if sealing():
		chapter.advance(self,dt,0)
		return
	var last_depth := lane_depth
	lane_depth = move_toward(lane_depth,lane*LANE_WIDTH,245*dt)
	lane_travel = absf(lane_depth-last_depth)
	water_time = fmod(water_time + dt, 60.0)
	var axis := browser_axis + Input.get_axis("ui_left","ui_right") + float(right.button_pressed) - float(left.button_pressed)
	for direction in fingers.values(): axis += float(direction)
	if mode=="chapter":
		var moving := selected_level in [9,11]
		if selected_level==10: moving=chapter.phase in [chapter.Phase.APPROACH,chapter.Phase.CROSS]
		if selected_level==12: moving=chapter.phase==chapter.Phase.TANK
		castle_audio.set_driving(moving)
		chapter.advance(self,dt,clampf(axis,-1,1))
		return
	if mode=="mists":
		mists.advance(self,dt,clampf(axis,-1,1))
		return
	if mode=="fortress":
		fortress.advance(self,dt,clampf(axis,-1,1))
		return
	if mode=="canopy":
		canopy.advance(self,dt,clampf(axis,-1,1))
		return
	if mode == "walk":
		update_walk(dt,clampf(axis,-1,1))
		return
	if route == ESCORT:
		update_escort(dt,clampf(axis,-1,1))
		queue_redraw()
		return
	if route!=CASTLE_ROUTE and dismount>0: castle_audio.depart(dismount*2)
	if route==CASTLE_ROUTE and distance>=road_length():
		castle.departure_time = minf(3,castle.departure_time+dt)
		castle_audio.depart(castle.departure_time)
	if distance < road_length():
		var previous_x := rider_x
		rider_x = clampf(rider_x + clampf(axis,-1,1)*190*dt, 210, 375)
		var step := rider_x - previous_x
		walking = altitude <= 0 and absf(step) > 0.001
		if walking: stride = fposmod(stride + step, 4 * WALK_FRAME_DISTANCE)
		distance = minf(road_length(),distance+(225.0 if route==CASTLE_ROUTE else 240.0+route*55)*dt)
		departure_x = rider_x
	elif dismount < DROP_TIME:
		walking = false
		if dismount == 0:
			departure_altitude = altitude
			altitude = 0
			vertical_speed = 0
			swing = 0
		dismount = minf(DROP_TIME,dismount+dt)
		if dismount>=DROP_TIME: enable_lane_buttons()
		rider_x = lerpf(departure_x,maxf(76,departure_x-156),smoothstep(0,DROP_TIME,dismount))
	else:
		var old_x := rider_x
		rider_x = clampf(rider_x+clampf(axis,-1,1)*300*dt,72,1050)
		walking = altitude<=0 and (absf(rider_x-old_x)+lane_travel)>0.01
		if axis != 0: facing = signf(axis)
		stride = fmod(stride+absf(rider_x-old_x)+lane_travel,4*WALK_FRAME_DISTANCE)
	var ceiling := fighter_floor()-165
	altitude = clampf(altitude+vertical_speed*dt,0,ceiling)
	if altitude >= ceiling: vertical_speed = minf(0,vertical_speed)
	vertical_speed = vertical_speed-1800*dt if altitude>0 else 0
	if altitude<=0: air_jump = true
	for i in range(fallen.size()-1,-1,-1):
		fallen[i].z += dt
		if fallen[i].z>=1.1: fallen.remove_at(i)
	swing = maxf(0,swing-dt)
	recovery = maxf(0,recovery-dt)
	var striking := swing > 0 and (hero == 0 or swing <= 0.22)
	for i in range(wrecks.size()-1,-1,-1):
		wrecks[i] += Vector3(-90*dt,50*wrecks[i].z*dt,dt)
		if wrecks[i].z >= WRECK_TIME:
			wrecks.remove_at(i)
	for i in range(blasts.size()-1,-1,-1):
		blasts[i] += Vector3(-80*dt,0,dt)
		if blasts[i].z >= 0.42:
			blasts.remove_at(i)
	for i in range(mines.size()-1,-1,-1):
		var gap := mines[i]-distance-rider_x
		if altitude < 90 and striking and gap >= -18 and gap < (132.0 if hero==0 else STRIKE_REACH[hero]):
			castle_audio.impact()
			blasts.append(Vector3(mines[i]-distance,DECK-26,0))
			mines.remove_at(i)
		elif altitude < 54 and absf(gap)<36:
			mines.remove_at(i)
			hits += 1
		elif gap < -120:
			mines.remove_at(i)
	for i in range(skycutters.size()-1,-1,-1):
		var center := cutter_position(skycutters[i])
		var player_offset := center - Vector2(rider_x,DECK-altitude)
		var can_strike: bool = player_offset.x >= -16 and player_offset.x < STRIKE_REACH[hero] and absf(player_offset.y+75)<68
		if striking and can_strike:
			castle_audio.impact()
			fallen.append(Vector4(center.x,center.y+48,0,(0 if route==0 else 2)))
			skycutters.remove_at(i)
		elif absf(player_offset.x)<55 and player_offset.y > -HEIGHT-16 and player_offset.y < 18:
			hits += 1
			skycutters.remove_at(i)
		elif center.x < -120:
			skycutters.remove_at(i)
	if hits>=MAX_LIVES:
		finish_run(false)
	elif distance >= road_length() and dismount>=DROP_TIME:
		if route==CASTLE_ROUTE and boss_hp>0:
			castle.fight(self,dt,striking)
		if mode!="ride": return
		if patrol_active(): update_patrol(dt,striking)
		elif route==CASTLE_ROUTE: castle.assault(self,dt,striking)
		else: update_chief(dt,striking)
	queue_redraw()

func patrol_active() -> bool:
	return patrol_wave<road_waves().size() or not patrol.is_empty()

func in_lane(index: int) -> bool:
	return absf(lane_depth-index*LANE_WIDTH)<=LANE_WIDTH*0.47

func same_depth(foe: RoadFoe) -> bool:
	return absf(lane_depth-foe.y*LANE_WIDTH)<LANE_WIDTH*0.47

func chase(foe: RoadFoe, dt: float, boss: bool) -> bool:
	foe.walking=false
	var previous:=Vector2(foe.x,foe.y)
	var gap := rider_x-foe.x
	foe.cooldown = maxf(0,foe.cooldown-dt)
	if foe.punch>=0:
		var before := foe.punch
		foe.punch += dt
		if foe.punch>=0.54:
			foe.punch = -1
			foe.cooldown = 0.68 if boss else 0.92
		return before<0.32 and foe.punch>=0.32 and same_depth(foe) and gap*foe.heading>=-12 and absf(gap)<96 and altitude<80
	if absf(gap)>8: foe.heading = 1 if gap>0 else -1
	if absf(gap)<600:
		foe.y = move_toward(foe.y,float(lane),dt*(1.9 if boss else 1.4))
	var reach := 66.0 if boss else 54.0+foe.spacing
	if absf(gap)>reach:
		foe.x = move_toward(foe.x,rider_x-foe.heading*reach,dt*(260 if boss else 216))
	foe.step_from(previous)
	if same_depth(foe) and absf(gap)<reach+12 and foe.cooldown<=0:
		foe.punch = 0
	return false

func fly_pass(foe: RoadFoe, dt: float) -> bool:
	# Aim once per pass. A lane change after the dive begins can evade it.
	if foe.flight==0:
		foe.target_x = clampf(rider_x,150,1050)
		foe.contact = false
	foe.flight += dt
	var progress := clampf((foe.flight-0.38)/2.8,0,1)
	var end_x := 64.0 if foe.heading<0 else 1216.0
	if foe.flight<0.38:
		foe.y = move_toward(foe.y,float(lane),dt*7)
	if progress<0.5:
		foe.x = lerpf(foe.start_x,foe.target_x,smoothstep(0,0.5,progress))
	else:
		foe.x = lerpf(foe.target_x,end_x,smoothstep(0.5,1,progress))
	var descent := smoothstep(0.05,0.47,progress)*(1-smoothstep(0.56,0.96,progress))
	foe.lift = lerpf(300,16,descent)
	if progress>=1:
		foe.passes += 1
		foe.heading *= -1
		foe.flight = 0
		foe.start_x = end_x
	var contact_now := not foe.contact and same_depth(foe) and absf(foe.x-rider_x)<48 and absf(foe.lift-altitude)<78
	if contact_now: foe.contact = true
	return contact_now

func update_patrol(dt: float, striking: bool):
	if patrol.is_empty():
		patrol_delay -= dt
		if patrol_delay<=0 and patrol_wave<road_waves().size():
			for i in road_waves()[patrol_wave].size():
				var foe := RoadFoe.new(1320+i*160,road_waves()[patrol_wave][i],route==1 and i==2 and (patrol_wave%5)%2==0)
				foe.cooldown = i*(1.25 if foe.airborne else 0.35)
				foe.spacing = i*25
				patrol.append(foe)
			patrol_wave += 1
			patrol_delay = 0.65
		return
	for i in range(patrol.size()-1,-1,-1):
		var foe := patrol[i]
		if foe.z>=0:
			foe.z += dt
			foe.lift = foe.fall_height*(1-smoothstep(0,0.38,foe.z))
			if foe.z>=0.88: patrol.remove_at(i)
			continue
		if foe.airborne and foe.passes>=3:
			foe.x += foe.heading*dt*265
			foe.lift += dt*135
			if foe.x< -100 or foe.x>1380: patrol.remove_at(i)
			continue
		if foe.airborne and foe.cooldown>0:
			foe.cooldown -= dt
			continue
		var hit := fly_pass(foe,dt) if foe.airborne else chase(foe,dt,false)
		if foe.airborne and foe.passes==3: foe.heading *= -1
		var gap := (foe.x-rider_x)*facing
		if striking and same_depth(foe) and absf(foe.lift-altitude)<84 and gap>=-20 and gap<STRIKE_REACH[hero]:
			castle_audio.impact()
			foe.z = 0
			foe.fall_height = foe.lift
		elif hit:
			castle_audio.impact()
			hits += 1
			if hits>=MAX_LIVES:
				finish_run(false)
				return

func cutter_position(marker: float) -> Vector2:
	var x := 320.0 + (marker-distance-320.0)*1.24
	if route == 0:
		var leap := smoothstep(420,695,x)
		var feet := lerpf(DECK+8,GROUND_Y,leap)-80*sin(PI*leap)
		return Vector2(x,feet-48)
	var dive := 1.0-smoothstep(480,900,x)
	return Vector2(x,lerpf(205,DECK-67,dive)+sin(x/100)*7)

func fighter_floor() -> float:
	var phase := dismount/DROP_TIME
	var lift := maxf(0,155-departure_altitude*0.65)
	return lerpf(ROOF_FEET-departure_altitude,GROUND_Y,phase)-lift*4*phase*(1-phase)

func tank_offset() -> float:
	return 280*dismount+1650*dismount*dismount

func chief_position() -> Vector2:
	if road_boss==null: return Vector2(1450,240)
	var feet := Vector2(road_boss.x,GROUND_Y+road_boss.y*LANE_WIDTH-road_boss.lift)
	return feet-Vector2(0,78 if route==0 else 68)

func update_chief(dt: float, striking: bool):
	boss_flash = maxf(0,boss_flash-dt)
	if boss_hp==0:
		if boss_flash<=0: finish_run(true)
		return
	if road_boss==null: road_boss = RoadFoe.new(819 if route==CASTLE_ROUTE else 1370,chief_lane,route==0)
	boss_time += dt
	var hit := false
	var was_attacking := road_boss.punch>=0
	if road_boss.airborne: hit = fly_pass(road_boss,dt)
	elif boss_flash<=0.28: hit = chase(road_boss,dt,true)
	if not was_attacking and road_boss.punch>=0: castle_audio.slithe_swing()
	chief_lane = roundi(road_boss.y)
	var pos := chief_position()
	var delta := pos-Vector2(rider_x,GROUND_Y+lane_depth-altitude-70)
	if boss_flash<=0 and same_depth(road_boss) and striking and delta.x*facing>=-15 and delta.x*facing<STRIKE_REACH[hero] and absf(delta.y)<86:
		castle_audio.impact()
		hit_road_boss(1)
	elif hit:
		hits += 1
		if hits>=MAX_LIVES: finish_run(false)

func hit_road_boss(damage: int):
	if boss_hp<=0: return
	var pos := chief_position()
	boss_hp = maxi(0,boss_hp-damage)
	boss_flash = 1.1 if route==1 and boss_hp==0 else 0.64
	recoil_at = pos+Vector2(0,68)
	if route==0 and boss_hp==0: wrecks.append(Vector3(pos.x,pos.y,0))
	elif route==1 and boss_hp==0: fallen.append(Vector4(pos.x,recoil_at.y,0,1))
	elif route==0: blasts.append(Vector3(pos.x,pos.y,0))
	else:
		road_boss.x = clampf(road_boss.x-road_boss.heading*48,40,1240)
		road_boss.punch = -1
		road_boss.cooldown = 0.6

func caption(at: Vector2, words: String, font_size: int):
	draw_string(ThemeDB.fallback_font,at+Vector2(2,3),words,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color("#141420"))
	draw_string(ThemeDB.fallback_font,at,words,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color("#fff1d3"))

const ARCADE=preload("res://thundercats/Anton.ttf")
var stage_status:=""
func plate(x,y,w,h,color):
	var bevel:=minf(10,w*0.42)
	draw_colored_polygon(PackedVector2Array([Vector2(x+bevel,y),Vector2(x+w,y),Vector2(x+w-bevel,y+h),Vector2(x,y+h)]),Color(color))

func label(x,y,words,n,col,limit:=400):
	while n>13 and ARCADE.get_string_size(words,0,-1,n).x>limit:n-=1
	draw_string_outline(ARCADE,Vector2(x,y),words,0,-1,n,4,Color("#110e1c"))
	draw_string(ARCADE,Vector2(x,y),words,0,-1,n,Color(col))

func energy(x:float,w:float,title:String,value:int,total:int,player:=false):
	plate(x,14,w,50,"#e9a547")
	plate(x+2,16,w-4,46,"#301e32")
	label(x+16,38,title.to_upper(),21,"#fff1c4",w-76)
	label(x+w-54,37,"%d / %d"%[value,total],17,"#fff1c4")
	var cell:=(w-30)/total
	for i in total:
		var left:=x+10+cell*i
		plate(left,44,cell-1,13,"#463340" if i>=value else "#1ebead" if player else "#ee4129")
		if i<value:plate(left+5,45,cell-7,4,"#91ffde" if player else "#ffac42")

func status_bar():
	draw_rect(Rect2(0,0,1280,76),Color("#151425"))
	energy(20,246,HEROES[hero],maxi(0,MAX_LIVES-hits),MAX_LIVES,true)
	plate(334,11,419,53,"#9f4a26")
	plate(335,9,417,52,"#281f33")
	label(354,47,str(selected_level+1),31,"#ffb638")
	label(410,46,LEVEL_NAMES[selected_level].get_slice(" · ",1).to_upper(),27,"#fff4ce",325)
	if stage_status!="":
		plate(862,14,246,50,"#301e32")
		label(881,46,stage_status.to_upper(),22,"#ffe2a4",211)
	if mode not in ["ride","canopy","fortress","mists","chapter","walk"]:return
	plate(1154,17,108,42,"#a22928")
	label(1181,47,"MENÚ",22,"#ffedb9")

func _draw():
	stage_status=""
	special.origin=Vector2.INF if special.clock<0 else special.origin
	draw_scene()
	if sealing():
		if special.clock>=0:special.paint(self)
		return
	if mode in ["ride","canopy","fortress","mists","chapter","walk","chapter_done","mists_done","canopy_done","fortress_done","lost","won"]:status_bar()
	draw_boss_status()
	if special.clock>=0:special.paint(self)

func draw_scene():
	if mode=="epilogue":return
	if mode=="campaign_map":
		draw_campaign_map()
		return
	if mode in ["chapter","chapter_done"]:
		chapter.paint(self)
		return
	if mode in ["mists","mists_done"]:
		mists.paint(self)
		return
	if mode in ["fortress","fortress_done"]:
		fortress.paint(self)
		return
	if mode in ["canopy","canopy_done"]:
		canopy.paint(self)
		return
	if mode == "intro":
		draw_texture_rect(TITLE,Rect2(0,0,1280,720),false)
		draw_rect(Rect2(1004,654,258,52),Color(0.04,0.03,0.05,0.80))
		caption(Vector2(1016,675),"Versión "+str(ProjectSettings.get_setting("application/config/version")),16)
		caption(Vector2(1016,696),"Creado por Fernando Cañete",16)
		return
	if mode=="levels":
		draw_texture_rect(LINEUP,Rect2(0,0,1280,720),false)
		draw_rect(Rect2(120,45,1040,610),Color(0.035,0.03,0.05,0.91))
		caption(Vector2(350,109),"Elegí el nivel de inicio",34)
		return
	if mode == "select":
		draw_texture_rect(LINEUP,Rect2(0,0,1280,720),false)
		draw_rect(Rect2(0,392,1280,328),Color(0.025,0.025,0.04,0.72))
		plate(300,287,680,82,"#181320ed")
		label(330,340,"DIFICULTAD",26,"#ffda8c")
		if hard:
			label(816,324,"COMUNES X3",19,"#fff1ce")
			label(816,347,"VIDA JEFES X2",19,"#fff1ce")
		else:label(822,337,"CLÁSICO",20,"#fff1ce")
		caption(Vector2(80,439),"Elegí tu héroe   /   "+LEVEL_NAMES[selected_level],32)
		for i in HEROES.size():
			draw_texture_rect_region(ATLAS,Rect2(80+i*288,458,256,158),Rect2(i*256,0,256,158))
		return
	if mode in ["walk","walk_done"]:
		draw_walk()
		return
	if route==ESCORT:
		draw_escort()
		return
	var bob := sin(distance/19)*0.65
	if route==CASTLE_ROUTE:
		castle.environment(self)
	elif route==1:
		draw_fields(distance)
		if distance > road_length()-500:
			draw_gate(water_time,road_length()-distance)
		if distance < 1550:
			var lead := 0.72*distance
			draw_wagon(Vector2(492+lead,435),distance*2)
			draw_wagon(Vector2(820+lead,435),distance*2)
			draw_berbil(Vector2(1044+lead,450),false,water_time)
	else:
		var width := maxf(1500,620.0*CUBIL.get_width()/CUBIL.get_height())
		var height := width*CUBIL.get_height()/CUBIL.get_width()
		var bounds := Rect2(-(width-1280)*clampf(distance/road_length(),0,1),(620-height)*0.5,width,height)
		draw_texture_rect(CUBIL,bounds,false)
		draw_waterfall(bounds)
		draw_terrain()
	draw_vehicle(tank_offset(),bob)
	if dismount<DROP_TIME:
		draw_rider(Vector2(rider_x,fighter_floor()-altitude+(bob if distance<road_length() else 0.0)),1.0,true)
	else:
		draw_road_combat()
	for marker in skycutters:
		var center := cutter_position(marker)
		if center.x >= -110 and center.x <= 1390:
			var frame := int(absf(center.x)/34)%2
			if center.x<rider_x+170 and center.x>rider_x-28: frame = 2
			draw_enemy(center+Vector2(0,48),(0 if route==0 else 2),frame)
	for body in fallen:
		var age := body.z
		var feet := Vector2(body.x+65*minf(age,0.5),lerpf(body.y,maxf(body.y,GROUND_Y),smoothstep(0,0.52,age)))
		draw_enemy(feet,int(body.w),3 if age<0.45 else 4,1-smoothstep(0.74,1.1,age))
	for mark in mines:
		var p := Vector2(mark-distance,DECK-26)
		if p.x < -35 or p.x > 1315: continue
		draw_mine(p)
	for blast in blasts:
		draw_blast(Vector2(blast.x,blast.y),blast.z/0.42)
	for wreck in wrecks:
		var phase := wreck.z/WRECK_TIME
		var frame := mini(3,int(phase*4))
		var size := Vector2(202,176)*(1.0+0.22*phase)
		var region := Rect2(Vector2(frame%2,0 if frame<2 else 1)*384,Vector2(384,384))
		var tint := Color(1,1,1,1-smoothstep(0.78,1.0,phase))
		draw_texture_rect_region(CUTTER_HIT,Rect2(Vector2(wreck.x,wreck.y)-size*0.5,size),region,tint)
	draw_rect(Rect2(0,0,1280,76),Color(0.05,0.06,0.12,0.9))
	var level_name: String = LEVEL_NAMES[4] if route==CASTLE_ROUTE else LEVEL_NAMES[0 if route==0 else 2]
	caption(Vector2(30,46),"Nivel "+level_name+"   /   "+HEROES[hero],27)
	var objective := "Abrí paso entre los chacales de hueso." if route==0 else "Protegé la entrada al poblado Berbil."
	if distance>=road_length():
		objective = "Golpeá a Monkian cuando baje el Skycutter." if route==0 else "Esquivá el golpe de Jackalman y contraatacá."
	if distance>=road_length() and patrol_active():
		objective = "Cambiá de carril para esquivar o enfrentar la patrulla."
	if route==CASTLE_ROUTE:
		if distance<road_length(): objective = "Seguí la máquina mutante hasta la calzada de Plun-Darr."
		elif patrol_active(): objective = "Despejá la calzada: los guardias te siguen entre los tres carriles."
		elif castle.gears>0: objective = "Rompé el torno en el carril de arriba y esquivá la descarga marcada."
		elif boss_hp>0: objective = "El torno está roto. Vencé a Slithe para abrir las puertas."
		else: objective = "¡Las puertas de Plun-Darr se abren!"
	var progress := "%d%%" % int(100*distance/road_length())
	if distance>=road_length():
		progress = "Slithe %d/%d" % [boss_hp,road_boss_max()] if route==CASTLE_ROUTE else "%s  %d/%d" % [CHIEFS[route],boss_hp,road_boss_max()]
	if distance>=road_length() and patrol_active(): progress = "Patrulla %d/%d" % [maxi(1,patrol_wave),road_waves().size()]
	stage_status=progress
	caption(Vector2(1030,52),lives_text(),22)
	if mode=="won" and route in [0,1]:
		draw_route_map(0 if route==0 else 2)
		return
	if mode in ["won","lost"]:
		draw_rect(Rect2(290,230,700,320),Color("#231d30"))
		var victory := "¡Monkian se retira!" if route==0 else "¡Los Berbils están a salvo!"
		if route==CASTLE_ROUTE: victory = "¡Plun-Darr está abierto!"
		caption(Vector2(342 if route==CASTLE_ROUTE else 405,328),victory if mode=="won" else "Se agotaron las vidas",34)

func draw_road_combat():
	# Draw actors from the far edge toward the camera, independently of jump height.
	for index in 3:
		for foe in patrol:
			if roundi(foe.y)!=index: continue
			var feet := Vector2(foe.x,GROUND_Y+foe.y*LANE_WIDTH-foe.lift)
			var frame := int(water_time*6)%2 if foe.airborne else int(absf(foe.x)/24)%2
			if foe.airborne and foe.lift<125 or foe.punch>=0.22: frame = 2
			if foe.z>=0: frame = 3 if foe.z<0.42 else 4
			draw_enemy(feet,2 if foe.airborne else 0,frame,1-smoothstep(0.58,0.88,foe.z),foe.heading)
		if road_boss!=null and chief_lane==index and boss_hp>0: draw_road_chief()
		if index==roundi(lane_depth/LANE_WIDTH):
			var feet := Vector2(rider_x,GROUND_Y+lane_depth)
			draw_set_transform(feet,0,Vector2(1,0.18))
			draw_circle(Vector2.ZERO,35,Color(0.13,0.09,0.12,0.44))
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
			draw_rider(feet-Vector2(0,altitude),facing)

func draw_road_chief():
	if route==CASTLE_ROUTE:
		castle.draw_slithe(self)
		return
	var pos := chief_position()
	if route==0:
		draw_set_transform(pos,0,Vector2(-road_boss.heading,1))
		draw_texture_rect(SKYCUTTER,Rect2(-107,-55,214,110),false)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	elif boss_flash>0.28:
		draw_enemy(recoil_at,1,3,1,road_boss.heading)
	else:
		var frame := int(road_boss.stride/30)%2 if road_boss.walking else 0
		if road_boss.punch>=0.22: frame = 2
		draw_enemy(pos+Vector2(0,68),1,frame,1,road_boss.heading)

func draw_vehicle(offset: float, bob: float, moving := true, sink := 0.0):
	if offset < 1280:
		draw_set_transform(Vector2(310+offset,624),0,Vector2(1,0.055))
		draw_circle(Vector2.ZERO,147,Color("#241f25"))
		draw_set_transform(Vector2(offset,sink),0,Vector2.ONE)
		if moving: draw_dust()
		draw_texture_rect_region(POSES,Rect2(426,DECK-11+bob,80,60),Rect2(640 if driver()==0 else 20,85,610,446))
		draw_texture_rect(TANK,Rect2(150,DECK+bob,480,201-bob),false)
		var travel := distance
		if mode=="ride":
			travel = escort_time*245 if route==ESCORT else distance+tank_offset()
		elif mode=="chapter" and selected_level==10:
			travel = chapter.tank
		elif mode=="chapter" and selected_level==12:
			travel += offset
		draw_tracks(Vector2(150+offset,DECK+bob+sink),201-bob,travel)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func draw_rider(foot: Vector2, direction: float, mounted := false):
	if special.clock>=0:return
	special.origin=foot
	special.mounted=mounted
	special.facing=direction
	draw_rider_pose(foot,direction)

func draw_rider_pose(foot: Vector2, direction: float):
	draw_set_transform(foot,0,Vector2(direction,1))
	foot = Vector2.ZERO
	if altitude<=0 and walking and swing<=0:
		draw_texture_rect_region(WALK_CYCLE,Rect2(-82,-159,164,160),Rect2(int(stride/WALK_FRAME_DISTANCE)*192,hero*192,192,192))
	elif hero != 0 and swing > 0:
		var phase := 0 if swing > 0.22 else 1
		var region: Rect2 = WEAPON_FRAMES[hero-1][phase]
		var pivot: Vector2 = WEAPON_PIVOTS[hero-1]
		var size := region.size*0.41
		draw_texture_rect_region(WEAPONS,Rect2(foot-Vector2(pivot[phase]*0.41,size.y),size),region)
	elif altitude > 0 or (dismount>0 and dismount<DROP_TIME):
		var cell := Vector2(hero%2,0 if hero<2 else 1)*256
		draw_texture_rect_region(LEAPS,Rect2(foot-Vector2(68,157),Vector2(138,138)),Rect2(cell,Vector2(256,256)))
		if swing>0: draw_arc(foot+Vector2(28,-76),82,-1.35,0.65,20,Color("#ffe57b"),7,true)
	elif hero==0 and swing>0:
		if swing>0.14:
			draw_texture_rect_region(POSES,Rect2(foot-Vector2(65,186),Vector2(132,186)),Rect2(26,626,441,622))
		else:
			draw_texture_rect_region(POSES,Rect2(foot-Vector2(91,142),Vector2(232,142)),Rect2(470,751,784,478))
	else:
		draw_texture_rect_region(ATLAS,Rect2(foot-Vector2(82,HEIGHT),Vector2(164,HEIGHT)),Rect2(hero*256,170,256,250))
		if swing>0: draw_arc(foot+Vector2(27,-68),86,-1.3,0.72,20,Color("#ffe57b"),7,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

const WALK_BOSSES=preload("res://thundercats/boss-walk.png")
# Per-frame anchors refer to the full sheet before texture import scaling.
const WALK_ANCHORS=[
	[Vector2(218,327),Vector2(547,327),Vector2(928,327),Vector2(1280,327)],
	[Vector2(204,675),Vector2(549,675),Vector2(920,675),Vector2(1272,675)],
	[Vector2(178,1047),Vector2(545,1047),Vector2(876,1047),Vector2(1246,1047)]]
func walk_boss(feet:Vector2,row:int,distance_px:float,heading:int,height:float,tint:=Color.WHITE):
	var frame:=floori(distance_px/30)%4
	var anchor:Vector2=WALK_ANCHORS[row][frame]
	var corner:=Vector2(frame*362,[58,382,727][row])
	var size:=Vector2(362,[283,310,337][row])
	if row==2 and frame==0:size.x+=10
	if row==2 and frame==1:
		corner.x+=10
		size.x-=10
	var zoom:float=height/[246.0,270.0,295.0][row]
	var scale_uv:=WALK_BOSSES.get_size()/Vector2(1448,1086)
	draw_set_transform(feet,0,Vector2(-heading,1))
	draw_texture_rect_region(WALK_BOSSES,Rect2((corner-anchor)*zoom,size*zoom),Rect2(corner*scale_uv,size*scale_uv),tint)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func draw_enemy(feet: Vector2, row: int, frame: int, opacity := 1.0, heading := -1):
	var size := Vector2(208,156) if row==1 else Vector2(154,116)
	draw_set_transform(feet,0,Vector2(-heading,1))
	draw_texture_rect_region(ENEMY_MOTION,Rect2(-Vector2(size.x/2,size.y),size),Rect2(frame*256,row*192,256,192),Color(1,1,1,opacity))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func update_walk(dt: float, axis: float):
	var next_x := clampf(walker.x+axis*355*dt,32,1248)
	vertical_speed += 1550*dt
	var next_y := walker.y+vertical_speed*dt
	var floor_y := GROUND_Y
	for step: Rect2 in STEPS:
		if walker.y > step.position.y+0.01:
			if walker.x <= step.position.x and next_x > step.position.x:
				next_x = step.position.x
			if walker.x >= step.end.x and next_x < step.end.x:
				next_x = step.end.x
		elif next_x > step.position.x and next_x < step.end.x:
			floor_y = minf(floor_y,step.position.y)
	if axis != 0:
		facing = signf(axis)
	grounded = next_y >= floor_y
	if grounded: air_jump = true
	var travel := absf(next_x-walker.x)+lane_travel
	walking = grounded and travel > 0.001
	stride = fmod(stride+travel,4*WALK_FRAME_DISTANCE) if walking else 0.0
	if grounded:
		next_y = floor_y
		vertical_speed = 0
	walker = Vector2(next_x,next_y)
	if grounded and walker.x >= 1120 and walker.y == STEPS[-1].position.y:
		mode = "walk_done"
		clear_controls()
		var again := button("Repetir prueba",Vector2(420,370),Vector2(440,64),start_walk.bind(hero))
		again.grab_focus()
		button("Elegir héroe",Vector2(420,454),Vector2(440,64),show_selector)
	queue_redraw()

# Work in the original painting's coordinates so the current stays on the cliff during the pan.
func draw_waterfall(bounds: Rect2):
	draw_set_transform(bounds.position, 0, bounds.size / Vector2(1536,652))
	for i in range(56):
		var lane := fmod(i * 0.618034, 1.0)
		var t := fmod(i * 0.382 + water_time * (0.5 + (i % 4) / 12.0), 1.0)
		var y := lerpf(163,472,t)
		var x := lerpf(193,213,t) + (lane - 0.5) * lerpf(18,48,t)
		var alpha := sin(PI*t) * (0.06 + 0.07 * lane)
		draw_line(Vector2(x,y),Vector2(x+0.55,y+5+9*lane),Color(0.98,0.98,1,alpha),1.4,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func draw_walk():
	draw_texture_rect(CUBIL,Rect2(0,0,1280,620),false)
	draw_waterfall(Rect2(0,0,1280,620))
	for step: Rect2 in STEPS:
		# Align the painted top surface with the landing height.
		var depth := step.size.y+16
		draw_texture_rect(LEDGE,Rect2(step.position-Vector2(4,depth*0.13),Vector2(step.size.x+8,depth*1.16)),false)
	draw_terrain()
	var mast := Vector2(1135,STEPS[-1].position.y)
	draw_line(mast,mast-Vector2(0,72),Color("#443749"),5,true)
	draw_colored_polygon(PackedVector2Array([mast+Vector2(2,-72),mast+Vector2(44,-62),mast+Vector2(2,-48)]),Color("#d84632"))
	var trail_depth := lane_depth*(1-smoothstep(STEPS[0].position.x-96,STEPS[0].position.x,walker.x))
	draw_set_transform(walker+Vector2(0,trail_depth),0,Vector2(facing,1))
	if grounded:
		if walking and mode == "walk":
			var frame := int(stride/WALK_FRAME_DISTANCE)
			draw_texture_rect_region(WALK_CYCLE,Rect2(-67,-132,134,134),Rect2(frame*192,hero*192,192,192))
		else:
			draw_texture_rect_region(ATLAS,Rect2(-66,-130,132,130),Rect2(hero*256,170,256,250))
	else:
		var cell := Vector2(hero%2,0 if hero<2 else 1)*256
		draw_texture_rect_region(LEAPS,Rect2(-57,-124,114,114),Rect2(cell,Vector2(256,256)))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	draw_rect(Rect2(0,0,1280,76),Color(0.05,0.06,0.12,0.90))
	caption(Vector2(30,46),"Sendero del Cubil   /   "+HEROES[hero],26)
	if mode == "walk_done":
		draw_rect(Rect2(300,250,680,300),Color("#231d30"))
		caption(Vector2(453,326),"¡Llegaste al mirador!",34)

func draw_terrain():
	var offset := fmod(distance,768.0)
	for tile in range(3):
		var start_x := tile*768.0-offset
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		for i in RIDGE.size():
			points.append(Vector2(start_x+i*96,618+RIDGE[i]))
			uvs.append(Vector2(i/8.0,route*0.5+0.01))
		points.append(Vector2(start_x+768,721))
		points.append(Vector2(start_x,721))
		uvs.append(Vector2(1,route*0.5+0.49))
		uvs.append(Vector2(0,route*0.5+0.49))
		draw_polygon(points,PackedColorArray([Color.WHITE]),uvs,TERRAIN)
	var first := floori(distance/96)-1
	for i in range(first,first+16):
		var variation := posmod(hash(Vector2i(i,route)),10007)
		var start := i*96.0
		var plant := 2 if variation%4==0 else 1
		draw_verge(plant,start+27+variation%46,32+variation%36)
		draw_verge(0,start+variation%19,38+variation%54)
		draw_verge(1,start+56+variation%25,19+variation%23)
		draw_verge(0,start+70+variation%24,14+variation%27)

func draw_verge(kind: int, world_x: float, width: float):
	var sprite: Texture2D = VERGE[kind]
	var height := width*sprite.get_height()/sprite.get_width()
	var section := posmod(floori(world_x/96),8)
	var edge_y := 618+lerpf(RIDGE[section],RIDGE[section+1],fposmod(world_x,96)/96)
	var tint := Color.WHITE if route==0 else Color("#b78c8d")
	draw_texture_rect(sprite,Rect2(world_x-distance-width/2,edge_y-height+3,width,height),false,tint)

func draw_dust():
	for i in range(18):
		var age := fposmod((distance+tank_offset())/170+i/18.0,1.0)
		var lift := 15+16*sin(i*2.4)
		var pos := Vector2(197-age*173,620-age*lift-age*age*25)
		draw_circle(pos,5+age*16,Color(0.87,0.71,0.51,0.62*(1-age)),true,-1,true)

func draw_blast(center: Vector2, age: float):
	for i in range(9):
		var dir := Vector2.from_angle(i*TAU/9)
		var pos := center+dir*(8+age*(35+i%3*9))
		draw_circle(pos,maxf(1,15*(1-age)),Color(1,0.39,0.10,1-age))
		draw_line(pos,pos+dir*(10+6*age),Color(1,0.84,0.37,1-age),3,true)
	draw_circle(center,22*(1-age),Color(1,0.91,0.60,1-age))

var boarders := []
var next_boarder := 1.3
var boarding_count := 0

func advance_boarders(dt: float):
	next_boarder -= dt
	if next_boarder<=0 and boarders.size()<3*copies() and raider_hit<0:
		var deck := boarding_count%3
		var edge := deck_range(deck)
		var guard := RoadFoe.new(edge.y-16,deck,false)
		guard.cooldown=1.1
		boarders.append(guard)
		boarding_count+=1
		next_boarder=3.8/copies()
	for i in range(boarders.size()-1,-1,-1):
		var guard: RoadFoe=boarders[i]
		if guard.z>=0:
			guard.z+=dt
			if guard.z>=0.8: boarders.remove_at(i)
			continue
		var deck:=int(guard.y)
		var edge:=deck_range(deck)
		var target:=clampf(rider_x,edge.x+16,edge.y-16)
		guard.x=clampf(move_toward(guard.x,target,72*dt),edge.x+16,edge.y-16)
		guard.heading=1 if rider_x>guard.x else -1
		guard.cooldown=maxf(0,guard.cooldown-dt)
		var gap:=(guard.x-rider_x)*facing
		if deck!=deck_index or altitude>90: continue
		if swing>0 and gap>=-22 and gap<STRIKE_REACH[hero]:
			guard.z=0
			castle_audio.impact()
		elif absf(gap)<43 and guard.cooldown<=0 and boss_flash<=0:
			hits+=1
			boss_flash=1.4
			guard.cooldown=1.6
			if hits>=MAX_LIVES: finish_run(false)

func wagon_left(index: int) -> float:
	return (466.0 if index==1 else 817.0) + 360*(1-smoothstep(0,2.5,escort_time)) + 9*sin(escort_time*0.8+index)

func deck_range(index: int) -> Vector2:
	if index==0: return Vector2(50,215)
	var x := wagon_left(index)
	return Vector2(x+9,x+287)

func update_escort(dt: float, axis: float):
	var old_edge := deck_range(deck_index).x
	escort_time += dt
	distance = fmod(distance + dt*245, 4608)
	swing = maxf(0,swing-dt)
	recovery = maxf(0,recovery-dt)
	rescue_hint = maxf(0,rescue_hint-dt)
	var airborne := altitude>0 or vertical_speed!=0
	var edges := deck_range(deck_index)
	if not airborne: rider_x += edges.x-old_edge
	var previous := rider_x
	rider_x = clampf(rider_x+axis*390*dt,32,1248)
	if axis!=0: facing = signf(axis)
	if airborne:
		altitude += vertical_speed*dt
		vertical_speed -= 1800*dt
		if altitude>=278:
			altitude = 278
			vertical_speed = minf(vertical_speed,0)
		if altitude<=0:
			var landed := false
			for i in 3:
				var span := deck_range(i)
				if rider_x>=span.x and rider_x<=span.y:
					deck_index = i
					landed = true
					break
			if not landed:
				rider_x = deck_range(deck_index).y-12
				rescue_hint = 1.4
			altitude = 0
			vertical_speed = 0
			air_jump = true
	else:
		rider_x = clampf(rider_x,edges.x,edges.y)
	walking = not airborne and absf(rider_x-previous)>0.001
	if walking: stride = fposmod(stride+absf(rider_x-previous),4*WALK_FRAME_DISTANCE)
	advance_boarders(dt)
	if mode!="ride": return
	if raider_age<0: boss_flash=maxf(0,boss_flash-dt)
	if deck_index==2 and raider_age<0:
		raider_age = 0
		raider_x = wagon_left(2)+256
	if raider_age>=0 and raider_hit<0:
		raider_age += dt
		if raider_age>1:
			raider_x = move_toward(raider_x,clampf(rider_x,wagon_left(2)+22,wagon_left(2)+258),62*dt)
			var gap := (raider_x-rider_x)*facing
			if swing>0 and (hero==0 or swing<=0.22) and altitude<92 and gap>=-22 and gap<STRIKE_REACH[hero]:
				castle_audio.impact()
				raider_hit = 0
			elif absf(raider_x-rider_x)<36 and altitude<64 and boss_flash<=0:
				hits += 1
				boss_flash = 1.5
				if hits>=MAX_LIVES: finish_run(false)
		boss_flash = maxf(0,boss_flash-dt)
	elif raider_hit>=0:
		raider_hit += dt
		if raiders_left>1:
			if raider_hit>=0.86:
				raiders_left-=1
				raider_hit=-1
				raider_age=0
				raider_x=wagon_left(2)+256
			return
		arrival = minf(1,arrival+dt/4)
		if arrival>=1: finish_run(true)

func draw_berbil(feet: Vector2, afraid: bool, age: float):
	var frame := (2 if afraid else 0)+int(age*(8 if afraid else 4))%2
	draw_texture_rect_region(BERBIL,Rect2(feet-Vector2(33,94),Vector2(66,94)),Rect2(frame*96,0,96,144))

func draw_route_map(leg: int):
	var panel := Rect2(14,48,832,624)
	draw_rect(Rect2(0,0,1280,720),Color("#181923"))
	draw_texture_rect(THIRD_EARTH_MAP,panel,false)
	var places := [Vector2(449,516),Vector2(490,567),Vector2(612,548),Vector2(698,648),Vector2(794,491)]
	var names := ["Cubil Felino","Campos de la Prosperidad","Poblado Berbil","Reino de las Copas","Castillo Plun-Darr"]
	var scale_xy := panel.size/Vector2(1448,1086)
	for i in range(leg+1):
		var from: Vector2 = panel.position+places[i]*scale_xy
		var to: Vector2 = panel.position+places[i+1]*scale_xy
		draw_line(from,to,Color("#4b3024"),5,true)
		draw_line(from,to,Color("#ffc955"),2.5,true)
		draw_circle(from,4,Color("#fff0b0"))
		if i==leg:
			draw_circle(to,8,Color("#573329"))
			draw_circle(to,5,Color("#ffe486"))
	caption(Vector2(879,210),"Ruta por la Tercera Tierra",24)
	caption(Vector2(879,269),names[leg],26)
	caption(Vector2(879,313),"→  "+names[leg+1],26)

# Mirror alternate tiles so terrain edges meet as the camera follows the convoy.
func draw_field_layer(texture: Texture2D, travel: float, top: float, size: Vector2):
	var first := floori(travel/size.x)
	var offset := fposmod(travel,size.x)
	for i in 3:
		var x := i*size.x-offset
		var flipped := (first+i)%2!=0
		draw_set_transform(Vector2(x+(size.x if flipped else 0.0),top),0,Vector2(-1 if flipped else 1,1))
		draw_texture_rect(texture,Rect2(Vector2.ZERO,size),false)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func draw_fields(travel: float):
	draw_field_layer(FIELDS,travel*0.11,0,Vector2(1520,720))
	draw_field_layer(FIELD_ROAD,travel,572,Vector2(1110,148))
	# The mill sits at the same world coordinate as its backing tile.
	var drift := fposmod(travel*0.11,3040)
	for mill_x in [227.0,2813.0]:
		var x := fposmod(float(mill_x)-drift+16,3040)-16
		if x>1294: continue
		var axle := Vector2(x,429)
		draw_arc(axle,11,0,TAU,20,Color("#593e2d"),3,true)
		for spoke in 4:
			var tip := Vector2.from_angle(water_time*0.75+spoke*PI/4)*10
			draw_line(axle-tip,axle+tip,Color("#a47a4d"),2,true)

func draw_gate(age: float, remaining := 0.0):
	draw_texture_rect(VILLAGE,Rect2(810+remaining,324,415,270),false)
	for row in 2:
		var phase := age*0.72+row*2.4
		var direction := 1 if cos(phase)>0 else -1
		var feet := Vector2(897+remaining+row*167+sin(phase)*32,596+row*4)
		draw_set_transform(feet,0,Vector2(direction,1))
		var frame := int(age*5+row)%2
		draw_texture_rect_region(VILLAGERS,Rect2(-37,-103,74,105),Rect2(frame*128,row*192,128,192))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func draw_wagon(pos: Vector2, wheel_travel: float):
	var scale_factor := Vector2(296.0/512,182.0/208)
	var bounce := sin(wheel_travel/22)*1.5
	draw_texture_rect(WAGON_BODY,Rect2(pos+Vector2(0,bounce),Vector2(296,182)),false)
	for hub in [115,399]:
		var center := pos+Vector2(hub,153)*scale_factor
		var basis := Transform2D(0,Vector2.ONE*scale_factor.y,0,center)
		draw_set_transform_matrix(basis*Transform2D(wheel_travel/(51*scale_factor.y),Vector2.ZERO))
		draw_texture_rect(WHEEL,Rect2(-51,-51,102,102),false)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func draw_escort():
	var parked_camera := raider_hit>=0.9
	var travel := escort_time*245
	var camera_travel := travel-maxf(0,raider_hit-0.9)*245
	draw_fields(camera_travel)
	var convoy_x := 36*sin(escort_time*0.64)
	if parked_camera:
		# Cut to the gate and hold the camera while the wagons roll up to it.
		convoy_x = lerpf(-665,-22,smoothstep(0.9,3.93,raider_hit))
		draw_gate(water_time)
	draw_vehicle(-160+convoy_x,sin(distance/19)*1.35)
	var hitch_a:=Vector2(wagon_left(1)+convoy_x+281,556)
	var hitch_b:=Vector2(wagon_left(2)+convoy_x+14,556)
	draw_line(hitch_a,hitch_b,Color("#3b2822"),13,true)
	draw_line(hitch_a,hitch_b,Color("#b48955"),5,true)
	for hub in [hitch_a,hitch_b]: draw_circle(hub,8,Color("#d9ad62"))
	for i in [1,2]:
		draw_wagon(Vector2(wagon_left(i)+convoy_x,435),camera_travel+convoy_x)
	var motor:=Vector2(wagon_left(2)+convoy_x+254,505)
	draw_style_box(engine_box,Rect2(motor,Vector2(51,32)))
	draw_rect(Rect2(motor+Vector2(30,-17),Vector2(9,19)),Color("#694326"))
	draw_rect(Rect2(motor+Vector2(27,-19),Vector2(15,5)),Color("#e0ae63"))
	draw_circle(motor+Vector2(12,19),10,Color("#492e23"))
	draw_arc(motor+Vector2(12,19),8,travel/22,travel/22+4.8,9,Color("#efc782"),3,true)
	for i in 3:
		var age:=fmod(escort_time*1.4+i/3.0,1)
		draw_circle(motor+Vector2(35-age*20,-23-age*29),3+age*5,Color(0.85,0.80,0.69,(1-age)*0.5))
	for guard in boarders:
		var pose:=2 if guard.cooldown>1.15 else int(escort_time*6)%2
		if guard.z>=0: pose=3 if guard.z<0.33 else 4
		draw_enemy(Vector2(guard.x+convoy_x,441 if guard.y==0 else 451),1,pose,1-smoothstep(0.5,0.8,guard.z),guard.heading)
	var afraid := raider_age>=0 and raider_hit<0
	var berbil_x := wagon_left(2)+132+minf(1,maxf(0,raider_age)/1.8)*142
	draw_berbil(Vector2(berbil_x+convoy_x,450),afraid,escort_time)
	if raider_age>=0 and raider_hit<1:
		var feet := Vector2(raider_x+convoy_x,450+120*(1-smoothstep(0,1,raider_age)))
		var frame := int(raider_age*8)%2
		if absf(raider_x-rider_x)<64: frame = 2
		if raider_hit>=0:
			feet += Vector2(54*raider_hit,174*smoothstep(0,0.64,raider_hit))
			frame = 3 if raider_hit<0.45 else 4
		draw_enemy(feet,0,frame,1-smoothstep(0.68,1,raider_hit))
	draw_rider(Vector2(rider_x+convoy_x,(441 if deck_index==0 else 451)-altitude),facing,true)
	draw_rect(Rect2(0,0,1280,76),Color(0.05,0.06,0.12,0.90))
	caption(Vector2(30,46),"Nivel 2   ·   Campos de la Prosperidad   /   "+HEROES[hero],27)
	var hint := "Desde el borde del tanque, saltá hacia la derecha al carro vacío."
	if deck_index==1: hint = "Saltá al carro del Berbil."
	if raider_age>=0: hint = "¡Un chacal trepa al carro! Defendé al Berbil."
	if raider_hit>=0: hint = "¡El camino está libre! Acompañá al Berbil hasta el portón."
	if rescue_hint>0: hint = "Estás a salvo. Probá de nuevo desde el borde."
	caption(Vector2(1030,50),lives_text(),22)
	if mode=="won": draw_route_map(1)
	elif mode=="lost":
		draw_rect(Rect2(290,230,700,320),Color("#231d30"))
		caption(Vector2(388,328),"Se agotaron las vidas",31)

var speech_artist=preload("res://thundercats/chapter.gd").new()
var taunts: Dictionary={}
var fight_clock:=0.0

func boss_meter(key: String,health: int,maximum: int,head: Vector2,line: String,slot:=0,dual:=false):
	if mode!="ride":maximum*=boss_scale()
	if dual:
		energy(775+slot*183,181,key,health,maximum)
	else:energy(862,246,key,health,maximum)
	if health<=0 or line.is_empty() or head.x<30 or head.x>1250: return
	if not taunts.has(key):
		if dual and slot==1 and fight_clock-float(taunts.get("Slithe",-10))<2.9: return
		taunts[key]=fight_clock
	if fight_clock-float(taunts[key])<2.8: speech_artist.speech(self,head,line)

func draw_boss_status():
	if mode=="ride" and road_boss!=null and route!=ESCORT:
		var line: String={0:"¡Desde aquí arriba sos un blanco fácil!",1:"¡Ni un paso más, felino!",CASTLE_ROUTE:"¡Plun-Darr es mío!"}[route]
		boss_meter("Slithe" if route==CASTLE_ROUTE else CHIEFS[route],boss_hp,road_boss_max(),chief_position()-Vector2(0,75),line)
	elif mode=="fortress" and fortress.encounter:
		boss_meter("Vultureman",fortress.hp,6,Vector2(fortress.BENCH-fortress.camera,fortress.WORKSHOP_DECK.position.y-136),"¡Probá mi último invento!")
	elif mode=="chapter":
		var c=chapter
		match selected_level:
			8:
				if c.reveal>=0: boss_meter("Pumm-Ra",c.hp,7,Vector2.ZERO,"")
			9:
				if c.time>=c.APPROACH: boss_meter("Jackalman",c.armor,5,c.raider(self)-Vector2(0,128),"¡De este convoy no te bajás!")
			10:
				if c.tug!=null and c.tug_hp>0:
					boss_meter("Tug Mug",c.tug_hp,c.TUG_MAX,c.tug_feet(self)-Vector2(0,169),"¡Te voy a aplastar, felino!")
				elif c.monk!=null and c.hp>0: boss_meter("Monkian",c.hp,5,Vector2(c.monk.x-c.camera,GROUND_Y+c.monk.y*LANE_WIDTH-144),"¡Vas a tener que pasar por mí!")
			11:
				if c.encounter: boss_meter("Ratar-O",c.armor,4,c.machine_rect().position+c.MACHINE_SIZE*Vector2(0.56,0.23),"¡Las arenas se van a tragar tu tanque!")
			12:
				if c.on_foot() and c.slithe!=null:
					boss_meter("Slithe",c.slithe_hp,4,Vector2(c.slithe.x-c.camera,GROUND_Y+c.slithe.y*LANE_WIDTH-155),"¡Cerrales el paso!",0,true)
					boss_meter("Ratar-O",c.rat_hp,4,Vector2(c.RAT_X-c.camera,GROUND_Y+c.rat_lane*LANE_WIDTH-167),"¡De esta puerta no pasan!",1,true)
			13:
				if c.phase==c.Phase.CHAMPIONS and c.champ!=null:
					boss_meter(c.NAMES[c.champ_index],c.hp,c.MAX_HP[c.champ_index],Vector2(c.champ.x-c.camera,GROUND_Y+c.champ.y*LANE_WIDTH-170),c.LINES[c.champ_index])
				if c.phase==c.Phase.SHADOWS: boss_meter("Sombras",c.true_hits,3,Vector2.ZERO,"")
				if c.phase==c.Phase.DUEL: boss_meter("Mumm-Ra",c.strength,7,Vector2(c.foe.x-c.camera,GROUND_Y+c.foe.y*LANE_WIDTH-182),"¡Hasta la luz se inclina ante Mumm-Ra!")

const MACHINERY = preload("res://thundercats/mutant-machinery.png")
const MINE_CELL := Rect2(44,39,540,540)
const WINCH_CELLS := [Rect2(607,809,636,403),Rect2(3,652,594,505),Rect2(603,53,616,508)]

func draw_mine(center: Vector2):
	draw_set_transform(center,-distance/90,Vector2.ONE)
	draw_texture_rect_region(MACHINERY,Rect2(-28,-28,56,56),MINE_CELL)
	var pulse := 0.5+0.5*sin(water_time*9)
	draw_circle(Vector2.ZERO,7.0+pulse*3,Color(1,0.08,0.02,pulse*0.33),true,-1,true)
	draw_circle(Vector2.ZERO,1.5+pulse*1.8,Color(1,0.94,0.64,0.28+pulse*0.7),true,-1,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

# Coordinates follow the original 1152 x 488 painting, clockwise from the rear idler.
const TRACK_POINTS := [
	Vector2(14,425),Vector2(131,199),Vector2(158,166),Vector2(193,151),
	Vector2(231,148),Vector2(271,161),Vector2(643,319),Vector2(668,340),
	Vector2(677,362),Vector2(673,394),Vector2(652,427),Vector2(612,454),
	Vector2(566,472),Vector2(45,478),Vector2(26,470),Vector2(13,451),Vector2(14,425)
]
const HUBS := [Vector2(59,440),Vector2(150,436),Vector2(230,433),Vector2(310,431),
	Vector2(392,429),Vector2(471,427),Vector2(550,426),Vector2(618,377)]
var tread_path := Curve2D.new()
var transport_path := Curve2D.new()
const TRANSPORT_HUBS := [Vector2(88,187),Vector2(138,200),Vector2(184,200),
	Vector2(230,200),Vector2(273,200),Vector2(311,187)]

func draw_transport_tracks(bounds: Rect2,travel: float):
	if bounds.position.x>=1280 or bounds.end.x<=0: return
	if transport_path.point_count==0:
		for side in 2:
			var hub: Vector2 = TRANSPORT_HUBS[-1] if side==0 else TRANSPORT_HUBS[0]
			for i in 13:
				var angle := (side-0.5)*PI+i*PI/12
				transport_path.add_point(hub+Vector2.from_angle(angle)*33)
		transport_path.add_point(transport_path.get_point_position(0))
	var scale_xy := bounds.size/CASTLE.TRANSPORT.get_size()
	var basis := Transform2D(0,scale_xy,0,bounds.position)
	var advance := travel/scale_xy.x
	draw_belt(transport_path,basis,advance,44,true)
	draw_set_transform_matrix(basis)
	for hub in TRANSPORT_HUBS:
		var radius := 21.0 if hub.y<190 else 12.0
		var angle := advance/radius
		draw_arc(hub,radius,angle,angle+1.3,10,Color("#ffc067"),2,true)
		for i in 3:
			var pin: Vector2 = hub+Vector2.from_angle(angle+i*TAU/3)*(radius-3)
			draw_circle(pin,1.6,Color("#ffce79"),true,-1,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)


func draw_tracks(origin: Vector2,body_height: float,travel: float):
	if tread_path.point_count==0:
		for point in TRACK_POINTS: tread_path.add_point(point)
	var scale_xy := Vector2(480.0/1152.0,body_height/488.0)
	var basis := Transform2D(0,scale_xy,0,origin)
	var advance := travel/scale_xy.x
	draw_belt(tread_path,basis,advance,39,false)
	draw_set_transform_matrix(basis)
	for hub in HUBS:
		var angle := advance/36.0
		draw_arc(hub,26,angle,angle+0.98,9,Color("#827481"),3,true)
		draw_circle(hub+Vector2.from_angle(angle)*17,3,Color("#b0a4a4"),true,-1,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func draw_belt(path: Curve2D,basis: Transform2D,advance: float,count: int,mutant: bool,shoe_half:=0.0):
	var length := path.get_baked_length()
	var pitch := length/count
	var phase := floorf(fposmod(advance,pitch)*8/pitch)/8.0
	for i in count:
		var along := (i+phase)*pitch
		var at := path.sample_baked(along)
		var ahead := path.sample_baked(fposmod(along+10,length))
		var behind := path.sample_baked(fposmod(along-10,length))
		var angle := (ahead-behind).angle()
		draw_set_transform_matrix(basis*Transform2D(angle,at))
		var half := shoe_half if shoe_half>0 else 4.6 if mutant else (14.0 if at.y<350 and at.x>128 else 8.0)
		draw_rect(Rect2(-pitch/2,-half,pitch+1,2*half),Color("#100e19"))
		draw_rect(Rect2(-pitch/2+2,-half+2,pitch-4,2*half-4),Color("#573c50") if mutant else Color("#393441"))
		draw_line(Vector2(-pitch/2+3,-half+2),Vector2(pitch/2-5,-half+2),Color("#a4737b") if mutant else Color("#948691"),1.2 if mutant else 2,true)
		draw_line(Vector2(-pitch/2+3,-half+2),Vector2(-pitch/2+3,half-2),Color("#655965"),2,true)

func draw_arrow(b: Button,direction: Vector2):
	var center := b.size/2
	var tip := center+direction*15
	var base := center-direction*12
	var side := direction.orthogonal()*14
	b.draw_colored_polygon(PackedVector2Array([tip,base+side,base-side]),Color.WHITE)

const VALLEY_GEAR = preload("res://thundercats/valley-gear.png")

func draw_rocket(center: Vector2):
	var source := Rect2(195,990,870,260)
	draw_texture_rect_region(VALLEY_GEAR,Rect2(center-Vector2(29,11),Vector2(76,22)),source)
