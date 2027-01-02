extends Node
# Música, ambiente y efectos. Los archivos los compone sonido/generar.cjs.

enum { ALL, EFFECTS, SILENT }
const CHOICE := "user://sonido.txt"
const NAMES := ["todo","sin música","apagado"]
const LOOPS := ["plaza","camino","peligro","campo","mar","grillos","lluvia"]
# Volumen de cada pista y de cada efecto.
const LEVELS := {"plaza":0.5,"camino":0.42,"peligro":0.45,"campo":0.14,"mar":0.3,"grillos":0.13,"lluvia":0.3,
	"paso1":0.16,"paso2":0.16,"tajo":0.28,"golpe":0.6,"critico":0.75,"muerte":0.4,"dano":0.4,"moneda":0.3,"boton":0.22,
	"nivel":0.75,"logro":0.75,"pieza":0.5,"derrota":0.7,"obra":0.55}
const VOICES := 8
# Segundos que debe durar un cambio de zona para cambiar la música.
const PATIENCE := 2.5
const STRIDE := 1.5
const SEA_REACH := 16.0

var world
var mode := ALL
var streams := {}
var loops := {}
var gains := {}
var voices: Array[AudioStreamPlayer] = []
var turn := 0
var theme := ""
var candidate := ""
var waiting := 0.0
var walked := 0.0
var left_foot := false
var here := Vector2.ZERO
# Partida vigilada y sus últimos valores: al cargar otra no debe sonar nada.
var source = null
var gold := 0
var level := 0
var built := 0
# Último efecto pedido, para las pruebas.
var last := ""

func setup(scene) -> void:
	world = scene
	var file := FileAccess.open(CHOICE,FileAccess.READ)
	if file:
		mode = clampi(int(file.get_as_text()),ALL,SILENT)
	for title in LEVELS:
		streams[title] = load("res://sonido/%s.wav" % title)
	for title in LOOPS:
		var player := AudioStreamPlayer.new()
		player.stream = streams[title]
		add_child(player)
		loops[title] = player
		gains[title] = 0.0
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)

func choose() -> void:
	mode = (mode+1)%NAMES.size()
	var file := FileAccess.open(CHOICE,FileAccess.WRITE)
	if file:
		file.store_string(str(mode))
	if mode==SILENT:
		for voice in voices:
			voice.stop()
	world.refresh()

func play(title: String, pitch := 1.0) -> void:
	last = title
	if mode==SILENT:
		return
	var voice := voices[turn]
	turn = (turn+1)%VOICES
	voice.stream = streams[title]
	voice.volume_db = linear_to_db(LEVELS[title])
	voice.pitch_scale = pitch*randf_range(0.96,1.04) if title in ["paso1","paso2","tajo","golpe","muerte","dano"] else pitch
	voice.play()

# Música que corresponde al sitio.
func place() -> String:
	var game = world.game
	if world.sailing>0:
		return "camino"
	if world.combat.hunted:
		return "peligro"
	if game.town()>=0 or game.city.holds(game.pos):
		return "plaza"
	return "peligro" if world.combat.wilderness(game.pos) else "camino"

func target(title: String) -> float:
	if mode==SILENT:
		return 0.0
	if title=="campo":
		# Los pájaros callan de noche y con lluvia.
		return (0.35 if theme=="peligro" else 1.0)*world.climate.light*(1.0-0.8*world.climate.rain)
	if title=="grillos":
		return (1.0-world.climate.light)*(1.0-world.climate.rain)*(0.0 if world.sailing>0 else 1.0)
	if title=="lluvia":
		return world.climate.rain
	if title=="mar":
		return 1.0 if world.sailing>0 else clampf(1.0-world.Trade.inland(world.game.pos)/SEA_REACH,0,1)
	return 1.0 if mode==ALL and title==theme else 0.0

func _process(delta: float) -> void:
	var wanted := place()
	waiting = waiting+delta if wanted==candidate else 0.0
	candidate = wanted
	# Que te persigan cambia la música al momento.
	if theme.is_empty() or waiting>PATIENCE or world.combat.hunted:
		theme = wanted
	for title in LOOPS:
		var goal := target(title)
		var player: AudioStreamPlayer = loops[title]
		gains[title] = move_toward(gains[title],goal,delta*(4.0 if mode==SILENT else 0.7))
		if gains[title]>0.001:
			player.volume_db = linear_to_db(gains[title]*LEVELS[title])
			if not player.playing:
				player.play()
		elif player.playing:
			player.stop()
	step()
	watch()

func step() -> void:
	var moved: float = here.distance_to(world.game.pos)
	here = world.game.pos
	# Un salto grande es un viaje o un rescate, no un paso.
	if moved>2 or moved<0.0001:
		return
	walked += moved
	if walked>=STRIDE:
		walked = 0
		left_foot = not left_foot
		play("paso1" if left_foot else "paso2")

# Monedas, subida de nivel y obras: se notan en la partida, venga de donde venga el cambio.
func watch() -> void:
	var game = world.game
	var works: int = game.home.level+int(game.home.owned())+int(game.city.founded())
	for value in game.city.levels:
		works += value
	if source==game.home:
		if game.rpg.level>level:
			play("nivel")
		elif works>built:
			play("obra")
		elif game.gold>gold:
			play("moneda")
		elif game.gold<gold:
			play("moneda",0.8)
	source = game.home
	gold = game.gold
	level = game.rpg.level
	built = works
