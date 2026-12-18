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
const DELAI = 0.3             # secondes entre deux stalactites
const SEUIL_TREMBLEMENT := 7.0
const OBJET_RECOMPENSE := "Cristal de liberté"
const AIDE := "Esquive les stalactites !  ← →  ou  Q / D"

var temps = DUREE
var vies = VIES
var minuteur = 0.0
var _phase_tremblement := 0.0
var stalactites = []  # liste des stalactites à l'écran
var frames_stalactites := SpriteFrames.new()
var _actif := false

@onready var joueur = $Joueur
@onready var sprite_joueur = $Joueur/AnimatedSprite2D
@onready var label_temps = $Temps
@onready var label_vies = $Vies
@onready var message = $Message


func _ready() -> void:
	_creer_frames_stalactites()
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
	_actualiser_tremblement(delta)
	if temps < DUREE - 3.0:
		message.text = ""  # l'aide disparaît après 3 secondes

	# déplacement du joueur (flèches ou Q / D ; clampf évite le double compte)
	var sens := clampf(Input.get_axis("ui_left", "ui_right") + Input.get_axis("gauche", "droite"), -1.0, 1.0)
	joueur.position.x += sens * VITESSE_JOUEUR * delta
	joueur.position.x = clamp(joueur.position.x, 0, 1280 - joueur.size.x)
	_animer(sens)

	# nouvelle stalactite toutes les DELAI secondes
	minuteur += delta
	if minuteur >= DELAI:
		minuteur = 0.0
		creer_stalactite()

	# chute des stalactites
	for s in stalactites.duplicate():
		s.position.y += VITESSE_CHUTE * delta
		if _rect_obstacle(s).intersects(joueur.get_global_rect()):
			retirer(s)
			vies -= 1
			label_vies.text = "Vies : " + str(maxi(vies, 0))
		elif s.position.y > 720:
			retirer(s)

	if vies <= 0:
		_finir(false, int(DUREE - maxf(temps, 0.0)))
	elif temps <= 0:
		_finir(true, vies)


func _actualiser_tremblement(delta: float) -> void:
	var progression := clampf((SEUIL_TREMBLEMENT - temps) / SEUIL_TREMBLEMENT, 0.0, 1.0)
	if progression == 0.0:
		position = Vector2.ZERO
		return

	_phase_tremblement += delta * lerpf(8.0, 30.0, progression)
	var amplitude := 10.0 * progression
	position = Vector2(
		sin(_phase_tremblement) * amplitude,
		sin(_phase_tremblement * 1.37) * amplitude,
	)


func _animer(sens: float) -> void:
	var animation := "idle" if sens == 0.0 else ("walk_left" if sens < 0.0 else "walk_right")
	if sprite_joueur.animation != animation:
		sprite_joueur.play(animation)


func _rect_obstacle(stalactite: AnimatedSprite2D) -> Rect2:
	var texture := stalactite.sprite_frames.get_frame_texture(
		stalactite.animation,
		stalactite.frame,
	)
	var taille := texture.get_size() * stalactite.scale
	return Rect2(stalactite.global_position - taille / 2.0, taille)


func _creer_frames_stalactites() -> void:
	var fichiers := [
		"res://img/obstacle/Stalactite.png",
		"res://img/obstacle/Stalactite (2).png",
		"res://img/obstacle/Stalactite (3).png",
		"res://img/obstacle/Stalactite (4).png",
	]
	for i in range(fichiers.size()):
		var nom := "stalactite_%d" % (i + 1)
		frames_stalactites.add_animation(nom)
		frames_stalactites.set_animation_loop(nom, false)
		frames_stalactites.set_animation_speed(nom, 1.0)
		frames_stalactites.add_frame(nom, load(fichiers[i]))


func creer_stalactite() -> void:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames_stalactites
	s.scale = Vector2(0.1, 0.1)
	s.position = Vector2(randf_range(50, 1230), -120)
	var numero := randi_range(1, 4)
	s.play("stalactite_%d" % numero)
	add_child(s)
	stalactites.append(s)


func retirer(s) -> void:
	stalactites.erase(s)
	s.queue_free()


func _finir(reussi: bool, points: int) -> void:
	_actif = false
	position = Vector2.ZERO
	message.text = "Gagné !" if reussi else "Perdu !"
	if reussi:
		GameState.ajouter_objet(OBJET_RECOMPENSE)
		if dialogue_reussite != "":
			await Dialogue.jouer(dialogue_reussite)
			if not is_inside_tree():
				return
	terminer(reussi, points)  # classe Minijeu : enregistrement, écran de fin, retour au lieu
