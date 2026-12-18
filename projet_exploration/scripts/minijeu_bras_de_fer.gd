extends Minijeu
## Bras de fer : martèle Entrée / Espace / E pour remplir la jauge avant la fin du temps.
##
## Jeu « clicker » branché sur la classe Minijeu du projet d'exploration.
## Réussi si la jauge est pleine avant la fin du temps (score = secondes restantes).
## Raté si le temps est écoulé (score = niveau de la jauge) : retour au lieu,
## le joueur peut relancer le défi depuis la borne.
## À la victoire, le dialogue « dialogue_reussite » (dialogues.json) est joué
## avant l'écran de fin.

## Dialogues joués selon le résultat (laisser vide pour n'en jouer aucun).
@export var dialogue_reussite := "pont_reussite"
@export var dialogue_echec := "pont_echec"

const DUREE = 45.0   # temps max en secondes
const GAIN = 2.0     # points gagnés par appui
const PERTE = 9.0    # points perdus par seconde
const Y_BAS = 400.0   # position du cube quand la jauge est vide
const Y_HAUT = 120.0  # position du cube quand la jauge est pleine

var temps = DUREE
var _actif := false

@onready var cube = $Cube
@onready var jauge = $Jauge
@onready var label_temps = $Temps
@onready var message = $Message


func _ready() -> void:
	jauge.min_value = 0
	jauge.max_value = 100
	jauge.value = 20
	_placer_cube()
	label_temps.text = str(ceili(temps))
	# Attend la fin du fondu d'ouverture avant de lancer le chrono.
	await get_tree().process_frame
	while Transition.occupe and is_inside_tree():
		await get_tree().process_frame
	if is_inside_tree():
		_actif = true


func _process(delta: float) -> void:
	_placer_cube()
	if not _actif:
		return

	temps -= delta
	jauge.value -= PERTE * delta  # la jauge redescend seule
	label_temps.text = str(maxi(ceili(temps), 0))

	if jauge.value <= 0:
		_finir(false, 0)
	elif temps <= 0:
		_finir(false, int(jauge.value))


func _input(event: InputEvent) -> void:
	if not _actif:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interagir"):
		jauge.value += GAIN
		# La victoire se vérifie ici, tout de suite : sinon la jauge pleine
		# redescend un peu dans _process avant d'être testée et ne gagne jamais.
		if jauge.value >= jauge.max_value:
			_finir(true, int(temps))


# Le cube monte avec la jauge.
func _placer_cube() -> void:
	cube.position.y = lerp(Y_BAS, Y_HAUT, jauge.value / jauge.max_value)


func _finir(reussi: bool, points: int) -> void:
	_actif = false
	message.text = "Gagné !" if reussi else "Perdu !"

	var dialogue := dialogue_reussite if reussi else dialogue_echec
	if dialogue != "":
		# Une image d'attente : la touche qui vient de finir le jeu ne doit pas
		# aussi faire avancer la première réplique.
		await get_tree().process_frame
		await Dialogue.jouer(dialogue)
		if not is_inside_tree():
			return
	terminer(reussi, points)  # classe Minijeu : enregistrement, écran de fin, retour au lieu
