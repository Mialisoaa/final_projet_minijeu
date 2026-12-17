extends Minijeu
## Les baies d'Orso : 10 bons tris en 60 s. Gauche = bonne, droite = piquante.
##
## Jeu de tri de la forêt, branché sur la classe Minijeu du projet d'exploration.
## Les dialogues (foret_arrivee, foret_echec, foret_reussite) sont dans
## res://dialogues/dialogues.json et affichés par l'autoload Dialogue.
## Les images facultatives se placent dans res://assets/foret/ :
##   fond, orso, aina, lumi, baie_bonne, baie_piquante, panier_gauche, panier_droite (.png)

const OBJECTIF := 10
const DUREE := 60.0
const DOSSIER := "res://assets/foret/"
const OBJET_RECOMPENSE := "Plume de lumière"
const CENTRE := Vector2(640, 360)

enum Etat { DIALOGUE, JEU, FINI }

var etat := Etat.DIALOGUE
var score := 0
var temps := DUREE
var baie_bonne := true
var images := {}

var hud: Label
var info: Label


func _ready() -> void:
	for nom in ["fond", "orso", "aina", "lumi", "baie_bonne", "baie_piquante", "panier_gauche", "panier_droite"]:
		var chemin: String = DOSSIER + nom + ".png"
		if ResourceLoader.exists(chemin):
			images[nom] = load(chemin)
	_creer_interface()
	# Attend la fin du fondu d'ouverture, puis joue le dialogue d'introduction.
	await get_tree().process_frame
	while Transition.occupe and is_inside_tree():
		await get_tree().process_frame
	await _dialogue("foret_arrivee")
	if is_inside_tree():
		_demarrer()


func _creer_interface() -> void:
	hud = _label(Vector2(0, 20), Vector2(1280, 40), 30)
	info = _label(Vector2(0, 80), Vector2(1280, 40), 26)


## Joue un dialogue de dialogues.json pendant que le jeu est en pause.
func _dialogue(cle: String) -> void:
	etat = Etat.DIALOGUE
	hud.text = ""
	info.text = ""
	await Dialogue.jouer(cle)


func _label(pos: Vector2, taille: Vector2, police: int, parent: Node = self) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = taille
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", police)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l


func _demarrer() -> void:
	etat = Etat.JEU
	score = 0
	temps = DUREE
	info.text = "← Bonnes (rondes, bleues)          Piquantes (à pics, rouges) →"
	_nouvelle_baie()
	_maj_hud()


func _nouvelle_baie() -> void:
	baie_bonne = randf() < 0.5
	queue_redraw()


func _trier(a_gauche: bool) -> void:
	if a_gauche == baie_bonne:
		score += 1
		info.text = "Bien joué !"
	else:
		score = maxi(score - 1, 0)  # évite de gagner en martelant une seule touche
		info.text = "Atchoum ! (-1)"
	_maj_hud()
	if score >= OBJECTIF:
		_gagner()
	else:
		_nouvelle_baie()


func _gagner() -> void:
	await _dialogue("foret_reussite")
	if is_inside_tree():
		_conclure()


func _echec() -> void:
	await _dialogue("foret_echec")
	if is_inside_tree():
		_demarrer()


## Fin de la partie réussie : donne la récompense puis passe la main à la
## classe Minijeu (enregistrement du résultat, écran de fin, retour au lieu).
func _conclure() -> void:
	etat = Etat.FINI
	GameState.ajouter_objet(OBJET_RECOMPENSE)
	info.text = "Passage ouvert ! Tu as obtenu : " + OBJET_RECOMPENSE
	terminer(true, score)


func _maj_hud() -> void:
	hud.text = "Baies : %d / %d     Temps : %d s" % [score, OBJECTIF, ceili(temps)]


func _process(delta: float) -> void:
	if etat != Etat.JEU:
		return
	temps -= delta
	_maj_hud()
	if temps <= 0.0:
		_echec()


func _unhandled_input(event: InputEvent) -> void:
	if etat != Etat.JEU:
		return
	var souris := event as InputEventMouseButton
	var clic := souris != null and souris.pressed and souris.button_index == MOUSE_BUTTON_LEFT
	if event.is_action_pressed("ui_left") or event.is_action_pressed("gauche") \
			or (clic and souris.position.x < CENTRE.x):
		_trier(true)
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("droite") or clic:
		_trier(false)


# --- Dessin : PNG s'il existe, sinon forme provisoire ---
func _draw() -> void:
	if not _image("fond", Rect2(0, 0, 1280, 720)):
		draw_rect(Rect2(0, 0, 1280, 720), Color("1f4d36"))
		draw_rect(Rect2(0, 540, 1280, 180), Color("3b2f1e"))
		for x in [60, 250, 1030, 1220]:
			draw_rect(Rect2(x - 20, 300, 40, 260), Color("5a3d22"))
			draw_circle(Vector2(x, 260), 100, Color("2f7d4a"))
		for i in 30:
			draw_circle(Vector2((i * 197) % 1280, 120 + (i * 83) % 400), 3, Color("f2d36b"))
	if not _image("orso", Rect2(540, 120, 200, 200)):
		draw_circle(Vector2(640, 220), 80, Color("8a6a45"))
		for dx in [-30, 30]:
			draw_circle(Vector2(640 + dx, 200), 24, Color.WHITE)
			draw_circle(Vector2(640 + dx, 200), 10, Color.BLACK)
		draw_colored_polygon(PackedVector2Array([Vector2(625, 225), Vector2(655, 225), Vector2(640, 250)]), Color("e8a13a"))
	if not _image("aina", Rect2(330, 360, 140, 180)):
		draw_circle(Vector2(400, 400), 35, Color("c98d63"))
		draw_rect(Rect2(370, 435, 60, 100), Color("d9534f"))
	if not _image("lumi", Rect2(820, 250, 80, 80)):
		draw_circle(Vector2(860, 290), 30, Color(1, 0.9, 0.3, 0.35))
		draw_circle(Vector2(860, 290), 12, Color("fff06a"))
	if not _image("panier_gauche", Rect2(80, 420, 200, 140)):
		draw_rect(Rect2(100, 450, 160, 100), Color("3f6fd1"))
	if not _image("panier_droite", Rect2(1000, 420, 200, 140)):
		draw_rect(Rect2(1020, 450, 160, 100), Color("c0392b"))
	if etat != Etat.JEU:
		return
	var p := CENTRE + Vector2(0, 90)
	if baie_bonne:
		if not _image("baie_bonne", Rect2(p - Vector2(60, 60), Vector2(120, 120))):
			draw_circle(p, 50, Color("4a7dff"))
			draw_circle(p - Vector2(15, 15), 12, Color("bcd0ff"))
	elif not _image("baie_piquante", Rect2(p - Vector2(60, 60), Vector2(120, 120))):
		var points := PackedVector2Array()
		for i in 20:
			points.append(p + Vector2.from_angle(i * TAU / 20.0) * (65.0 if i % 2 == 0 else 38.0))
		draw_colored_polygon(points, Color("e6402e"))


func _image(nom: String, zone: Rect2) -> bool:
	if not images.has(nom):
		return false
	draw_texture_rect(images[nom], zone, false)
	return true
