extends Control

const DUREE = 45.0   # temps max en secondes
const GAIN = 5.0     # points gagnés par appui
const PERTE = 8.0    # points perdus par seconde
const Y_BAS = 400.0   # position du cube quand la jauge est vide
const Y_HAUT = 120.0  # position du cube quand la jauge est pleine

var temps = DUREE
var fini = false

@onready var cube = $Cube
@onready var jauge = $Jauge
@onready var label_temps = $Temps
@onready var message = $Message

func _ready():
	jauge.min_value = 0
	jauge.max_value = 100
	jauge.value = 20

func _process(delta):
	# le cube monte avec la jauge
	cube.position.y = lerp(Y_BAS, Y_HAUT, jauge.value / jauge.max_value)

	if fini:
		return

	temps -= delta
	jauge.value -= PERTE * delta  # la jauge redescend seule
	label_temps.text = str(ceil(temps))

	if jauge.value >= jauge.max_value:
		terminer(true, int(temps))
	elif temps <= 0:
		terminer(false, int(jauge.value))

func _input(event):
	if event.is_action_pressed("ui_accept"):  # touche Entrée
		if fini:
			get_tree().reload_current_scene()  # rejouer
		else:
			jauge.value += GAIN

func terminer(reussi, score):
	fini = true
	if reussi:
		message.text = "Gagné ! Score : " + str(score) + " (Entrée pour rejouer)"
	else:
		message.text = "Perdu ! (Entrée pour rejouer)"
