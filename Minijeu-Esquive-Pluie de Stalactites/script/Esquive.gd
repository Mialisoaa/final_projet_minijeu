extends Control

const DUREE = 45.0            # temps à tenir en secondes
const VIES = 3                # vies au départ
const VITESSE_JOUEUR = 500.0  # pixels par seconde
const VITESSE_CHUTE = 300.0   # vitesse des stalactites
const DELAI = 0.6             # secondes entre deux stalactites

var temps = DUREE
var vies = VIES
var fini = false
var minuteur = 0.0
var stalactites = []  # liste des stalactites à l'écran

@onready var joueur = $Joueur
@onready var label_temps = $Temps
@onready var label_vies = $Vies
@onready var message = $Message

func _process(delta):
	if fini:
		return

	temps -= delta
	label_temps.text = str(ceil(temps))

	# déplacement du joueur
	var sens = Input.get_axis("ui_left", "ui_right")
	joueur.position.x += sens * VITESSE_JOUEUR * delta
	joueur.position.x = clamp(joueur.position.x, 0, 1280 - joueur.size.x)

	# nouvelle stalactite toutes les DELAI secondes
	minuteur += delta
	if minuteur >= DELAI:
		minuteur = 0.0
		creer_stalactite()

	# chute des stalactites
	for s in stalactites.duplicate():
		s.position.y += VITESSE_CHUTE * delta
		if s.get_rect().intersects(joueur.get_rect()):
			retirer(s)
			vies -= 1
			label_vies.text = "Vies : " + str(vies)
		elif s.position.y > 720:
			retirer(s)

	if vies <= 0:
		terminer(false, int(temps))
	elif temps <= 0:
		terminer(true, vies)

func creer_stalactite():
	var s = ColorRect.new()
	s.size = Vector2(30, 60)
	s.color = Color(0.6, 0.8, 1)
	s.position = Vector2(randf_range(0, 1250), -60)
	add_child(s)
	stalactites.append(s)

func retirer(s):
	stalactites.erase(s)
	s.queue_free()

func _input(event):
	if fini and event.is_action_pressed("ui_accept"):  # Entrée
		get_tree().reload_current_scene()  # rejouer

func terminer(reussi, score):
	fini = true
	if reussi:
		message.text = "Gagné, vous obtenez un cristal de liberté! Vies restantes : " + str(score) + " (Entrée pour rejouer)"
	else:
		message.text = "Perdu ! (Entrée pour rejouer)"
