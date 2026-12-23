extends Node2D

const LOGO=preload("res://thundercats/mobile/special-logo.png")
const ENDING=preload("res://thundercats/mobile/epilogue.png")
const MUSIC=preload("res://thundercats/mobile/menu.mp3")
const PLAY=["ride","chapter","canopy","mists","fortress","walk"]
var music:=AudioStreamPlayer.new()
var held:={}
var pad:={}
var margin:=Vector2.ZERO
@onready var game=get_parent()

func _ready():
	add_child(music)
	music.stream=MUSIC
	music.finished.connect(music.play)
	get_viewport().size_changed.connect(resize)
	resize()
	sync()

func resize():
	margin=(get_viewport_rect().size-Vector2(1280,720))*0.5
	game.position=margin
	reset()
	queue_redraw()

func reset():
	held.clear()
	game.browser_axis=0

func sync():
	reset()
	if game.mode in ["intro","select","levels","epilogue"]:
		if not music.playing:music.play()
	else:music.stop()
	queue_redraw()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_node_ready():reset()

func layout():
	var side:=minf(245,margin.x)
	var inset:=26.0
	if OS.has_feature("android"):
		var safe:=DisplayServer.get_display_safe_area()
		var screen:=DisplayServer.screen_get_size()
		if safe.size.x>0:inset+=maxi(safe.position.x,screen.x-safe.end.x)*get_viewport_rect().size.x/screen.x
	var x:=inset+54-side
	pad={"left":Vector2(x,632),"right":Vector2(x+(226 if game.road_controls() else 114),632),"jump":Vector2(1280-x-119,632),"attack":Vector2(1280-x,632),"special":Vector2(1280-x-50,512)}
	if game.road_controls():
		pad["up"]=Vector2(x+113,516)
		pad["down"]=Vector2(x+113,632)

func handle(event):
	if game.mode=="epilogue":
		if (event is InputEventScreenTouch or event is InputEventKey or event is InputEventMouseButton) and event.pressed:
			game.choose_level(0)
		return true
	if game.mode not in PLAY or not (event is InputEventScreenTouch or event is InputEventScreenDrag):return false
	var pos:=to_local(event.position)
	if event is InputEventScreenTouch and event.pressed and Rect2(1154,12,108,56).has_point(pos):
		game.show_selector()
		return true
	var action:=""
	if event is InputEventScreenDrag or event.pressed:
		for key in pad:
			if pos.distance_to(pad[key])<57:
				action=key
				break
	if held.get(event.index,"")!=action:
		held[event.index]=action
		if action!="" and action not in ["left","right"]:game.on_browser_input([action])
		game.browser_axis=int(held.values().has("right"))-int(held.values().has("left"))
	if action=="":held.erase(event.index)
	return true

func _process(_dt):
	if game.mode in PLAY:
		layout()
		queue_redraw()

func _draw():
	var ink:=Color("#100f1d")
	for x in [-margin.x,1280.0]:
		draw_rect(Rect2(x,-margin.y,margin.x,720+2*margin.y),ink)
	for y in [-margin.y,720.0]:
		draw_rect(Rect2(0,y,1280,margin.y),ink)
	if game.mode=="epilogue":
		ending()
		return
	if game.mode not in PLAY:return
	for action in pad:
		var c:Vector2=pad[action]
		var color:=Color("#f6bf71") if action in ["attack","special"] else Color("#bdd1dc")
		if action=="special" and game.special.used:color=Color("#736978")
		draw_circle(c,52,Color("#654254") if held.values().has(action) else Color("#111824e8"))
		draw_arc(c,50,0,TAU,64,color,4,true)
		if action=="special":
			draw_circle(c,42,color)
			draw_texture_rect(LOGO,Rect2(c-Vector2(34,28),Vector2(68,56)),false)
		elif action in ["jump","attack"]:
			var word:="SALTAR" if action=="jump" else "ATACAR"
			draw_string(game.ARCADE,c+Vector2(-48,10),word,HORIZONTAL_ALIGNMENT_CENTER,96,25)
		else:
			var d:Vector2={"up":Vector2.UP,"down":Vector2.DOWN,"left":Vector2.LEFT,"right":Vector2.RIGHT}[action]
			var a:=d.orthogonal()*18
			draw_colored_polygon(PackedVector2Array([c+d*19,c-d*12+a,c-d*12-a]),Color.WHITE)

func ending():
	draw_rect(Rect2(0,0,1280,720),Color("#180f1c"))
	var size:Vector2=ENDING.get_size()*(720.0/ENDING.get_height())
	draw_texture_rect(ENDING,Rect2(Vector2.ZERO,size),false)
	var x:=size.x+42
	draw_string(game.ARCADE,Vector2(x,128),"LA TERCERA TIERRA ES LIBRE",-1,-1,48,Color("#ffcb73"))
	var y:=199.0
	for line in ["La Pirámide Negra se cerró sobre Mumm-Ra. En la aldea de los Berbils, las puertas se abrieron al amanecer.","Los ThunderCats habían perdido su mundo. Hoy, unidos bajo el Ojo de Thundera, salvaron el de todos.","Y si el mal despierta otra vez, la Espada del Augurio volverá a alzarse."]:
		draw_multiline_string(ThemeDB.fallback_font,Vector2(x,y),line,HORIZONTAL_ALIGNMENT_LEFT,1230-x,23)
		y+=114
	draw_string(game.ARCADE,Vector2(x,560),"¡LOS THUNDERCATS NUNCA SE RINDEN!",-1,-1,32,Color("#ffcb73"))
	draw_string(ThemeDB.fallback_font,Vector2(x,650),"Tocá para volver al menú",-1,-1,24)

