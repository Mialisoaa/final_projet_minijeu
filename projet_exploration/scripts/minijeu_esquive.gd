extends Minijeu
## Pluie de stalactites : tiens 45 secondes sans perdre toutes tes vies.
## Déplacement : flèches gauche / droite (ou Q / D).
##
## Jeu d'esquive branché sur la classe Minijeu du projet d'exploration.
## Réussi si le temps est écoulé avant la dernière vie (score = vies restantes).
## Raté si les 3 vies sont perdues (score = secondes tenues) : retour au lieu,
## le joueur peut relancer le défi depuis la borne.

## Dialogue joué quand le joueur gagne, avant l'écran de fin
## (identifiant dans dialogues.json ; laisser vide pour n'en jouer aucun).
@export var dialogue_reussite := "ville_de_glace_reussite"

const DUREE = 30.0            # temps à tenir en secondes
const VIES = 3                # vies au départ
const VITESSE_JOUEUR = 350.0  # pixels par seconde
const VITESSE_CHUTE = 750.0   # vitesse des stalactites
const DELAI = 0.5             # secondes entre deux stalactites
const OBJET_RECOMPENSE := "Cristal de liberté"
const AIDE := "Esquive les stalactites !  ← →  ou  Q / D"

var temps = DUREE
var vies = VIES
var minuteur = 0.0
var stalactites = []  # liste des stalactites à l'écran
var _actif := false

@onready var joueur = $Joueur
@onready var label_temps = $Temps
@onready var label_vies = $Vies
@onready var message = $Message


func _ready() -> void:
	label_temps.text = str(ceili(temps))
	label_vies.text = "Vies : " + str(vies)
	message.text = AIDE
	# Attend la fin du fondu d'ouverture avant de lancer le chrono.
	await get_tree().process_frame
	while Transition.occupe and is_inside_tree():
		await get_tree().process_frame
	if is_inside_tree():
		_actif = true


func _process(delta: float) -> void:
	if not _actif:
		return

	temps -= delta
	label_temps.text = str(maxi(ceili(temps), 0))
	if temps < DUREE - 3.0:
		message.text = ""  # l'aide disparaît après 3 secondes

	# déplacement du joueur (flèches ou Q / D ; clampf évite le double compte)
	var sens := clampf(Input.get_axis("ui_left", "ui_right") + Input.get_axis("gauche", "droite"), -1.0, 1.0)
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
			label_vies.text = "Vies : " + str(maxi(vies, 0))
		elif s.position.y > 720:
			retirer(s)

	if vies <= 0:
		_finir(false, int(DUREE - maxf(temps, 0.0)))
	elif temps <= 0:
		_finir(true, vies)


func creer_stalactite() -> void:
	var s = ColorRect.new()
	s.size = Vector2(30, 60)
	s.color = Color(0.6, 0.8, 1)
	s.position = Vector2(randf_range(0, 1250), -60)
	add_child(s)
	stalactites.append(s)


func retirer(s) -> void:
	stalactites.erase(s)
	s.queue_free()


func _finir(reussi: bool, points: int) -> void:
	_actif = false
	message.text = "Gagné !" if reussi else "Perdu !"
	if reussi:
		GameState.ajouter_objet(OBJET_RECOMPENSE)
		if dialogue_reussite != "":
			await Dialogue.jouer(dialogue_reussite)
			if not is_inside_tree():
				return
	terminer(reussi, points)  # classe Minijeu : enregistrement, écran de fin, retour au lieu
