class_name Lieu
extends Node2D
## Scène de base d'un lieu : un écran fixe de 1280 x 720.
## Chaque lieu du jeu est une scène qui utilise ce script.
##
## Le script gère :
##   - les murs autour de l'écran ;
##   - le placement du joueur sur le bon repère à l'arrivée ;
##   - le dialogue d'arrivée (joué une seule fois) ;
##   - le lancement automatique du minijeu à la première arrivée
##     (sauf si « defi_apres_pnj » : alors c'est un PNJ qui le lance) ;
##   - une petite barre d'information (titre du lieu et objets).
##
## Repères attendus dans la scène (noeuds nommés) :
##   Joueur  : instance de joueur.tscn
##   Depart  : Marker2D, position par défaut du joueur
##   Borne   : (facultatif) Interactif pour relancer le minijeu

@export var nom_lieu := "lieu"
@export var titre := "Lieu"
@export var couleur_fond := Color("F3EFE6")
@export var dialogue_arrivee := ""
@export_file("*.tscn") var minijeu_scene := ""
@export var minijeu_nom := ""
## Si vrai : le minijeu ne démarre pas tout seul à l'arrivée. Le joueur doit
## d'abord parler à un PNJ dont « lance_minijeu » est coché ; c'est la fin de
## son dialogue qui lance le défi. La borne reste verrouillée avant cela.
@export var defi_apres_pnj := false
@export var taille_ecran := Vector2(1280, 720)

var _label_hud: Label
var _timer_clignotement: Timer


func _ready() -> void:
	RenderingServer.set_default_clear_color(couleur_fond)
	_creer_murs()
	_creer_hud()
	_placer_joueur()
	if has_node("Borne"):
		get_node("Borne").active.connect(lancer_minijeu)
	_demarrer_clignotement()
	GameState.objet_ajoute.connect(_on_objet_ajoute)
	_sequence_arrivee()


func _sequence_arrivee() -> void:
	# Attend la fin du fondu d'ouverture avant de commencer.
	await get_tree().process_frame
	while Transition.occupe:
		await get_tree().process_frame
	if dialogue_arrivee != "" and not GameState.a_drapeau("vu_" + nom_lieu):
		GameState.poser_drapeau("vu_" + nom_lieu)
		await Dialogue.jouer(dialogue_arrivee)
	if minijeu_scene != "" and not defi_apres_pnj and not GameState.minijeu_tente(minijeu_nom):
		lancer_minijeu()


## Drapeau posé quand le joueur a parlé au PNJ qui ouvre le défi.
func drapeau_defi_ouvert() -> String:
	return "defi_ouvert_" + nom_lieu


## Appelée par le PNJ : le défi est désormais accessible (borne comprise).
func ouvrir_defi() -> void:
	GameState.poser_drapeau(drapeau_defi_ouvert())


## Lance le minijeu du lieu (appelée à l'arrivée, par la borne ou par un PNJ).
func lancer_minijeu() -> void:
	if minijeu_scene == "" or Dialogue.actif or Transition.occupe:
		return
	if GameState.minijeu_reussi(minijeu_nom):
		Dialogue.dire("", "Ce défi est déjà réussi.")
		return
	if defi_apres_pnj and not GameState.a_drapeau(drapeau_defi_ouvert()):
		Dialogue.dire("", "Va d'abord parler au personnage du lieu.")
		return
	GameState.minijeu_en_cours = minijeu_nom
	GameState.lieu_retour = scene_file_path
	Transition.aller_vers(minijeu_scene)


func _demarrer_clignotement() -> void:
	if not has_node("LieuClignote"):
		return
	_timer_clignotement = Timer.new()
	_timer_clignotement.wait_time = 0.5
	_timer_clignotement.one_shot = false
	_timer_clignotement.autostart = true
	add_child(_timer_clignotement)
	_timer_clignotement.timeout.connect(_clignoter)


func _clignoter() -> void:
	var lieu := get_node_or_null("LieuClignote")
	if lieu != null:
		lieu.visible = not lieu.visible


func _placer_joueur() -> void:
	var joueur := get_node_or_null("Joueur")
	if joueur == null:
		push_warning("Aucun noeud « Joueur » dans ce lieu.")
		return
	var repere := GameState.point_arrivee
	if repere != "" and has_node(repere):
		joueur.position = get_node(repere).position
	elif has_node("Depart"):
		joueur.position = get_node("Depart").position
	GameState.point_arrivee = ""


func _creer_murs() -> void:
	var murs := StaticBody2D.new()
	murs.name = "Murs"
	add_child(murs)
	var e := 60.0
	var l := taille_ecran.x
	var h := taille_ecran.y
	var definitions := [
		[Vector2(l / 2.0, -e / 2.0), Vector2(l, e)],
		[Vector2(l / 2.0, h + e / 2.0), Vector2(l, e)],
		[Vector2(-e / 2.0, h / 2.0), Vector2(e, h)],
		[Vector2(l + e / 2.0, h / 2.0), Vector2(e, h)],
	]
	for d in definitions:
		var forme := CollisionShape2D.new()
		var rectangle := RectangleShape2D.new()
		rectangle.size = d[1]
		forme.shape = rectangle
		forme.position = d[0]
		murs.add_child(forme)


func _creer_hud() -> void:
	var couche := CanvasLayer.new()
	couche.layer = 10
	add_child(couche)
	_label_hud = Label.new()
	_label_hud.position = Vector2(24, 16)
	_label_hud.add_theme_font_size_override("font_size", 22)
	_label_hud.add_theme_color_override("font_color", Color("222E76"))
	couche.add_child(_label_hud)
	_maj_hud()


func _maj_hud() -> void:
	var objets := ", ".join(PackedStringArray(GameState.inventaire))
	var texte := titre
	if objets != "":
		texte += "   |   Objets : " + objets
	_label_hud.text = texte


func _on_objet_ajoute(_nom: String) -> void:
	_maj_hud()
