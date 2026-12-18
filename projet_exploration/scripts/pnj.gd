class_name Pnj
extends Interactif
## Personnage non joueur. Une pression sur E lance son dialogue.
##
## dialogue_id    : dialogue joué par défaut (identifiant dans dialogues.json)
## dialogue_apres : dialogue joué quand le drapeau « drapeau_apres » est posé
##                  (par exemple après la réussite d'un minijeu)
## lance_minijeu  : à la fin de son dialogue, ce PNJ lance le minijeu du lieu
##                  (à utiliser avec « defi_apres_pnj » coché sur le lieu)

@export var nom_affiche := "PNJ"
@export var dialogue_id := ""
@export var dialogue_apres := ""
@export var drapeau_apres := ""
@export var couleur := Color("E4572E")
@export var lance_minijeu := false
@export var texture_defaite: Texture2D
@export var drapeau_apparition := ""


func _ready() -> void:
	if drapeau_apparition != "":
		visible = GameState.a_drapeau(drapeau_apparition)
		monitoring = visible
		monitorable = visible
	else:
		visible = true
		monitoring = true
		monitorable = true

	if drapeau_apres != "" and GameState.a_drapeau(drapeau_apres):
		var sprite := get_node_or_null("Sprite2D")
		if sprite is Sprite2D and texture_defaite != null:
			sprite.texture = texture_defaite


func interagir() -> void:
	if drapeau_apparition != "" and not GameState.a_drapeau(drapeau_apparition):
		return

	var id := dialogue_id
	var defi_reussi := dialogue_apres != "" and GameState.a_drapeau(drapeau_apres)
	if defi_reussi:
		id = dialogue_apres
	if id != "":
		await Dialogue.jouer(id)
	# Le dialogue d'introduction est fini : place au défi.
	if lance_minijeu and not defi_reussi:
		var lieu := get_parent() as Lieu
		if lieu != null:
			lieu.ouvrir_defi()
			lieu.lancer_minijeu()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 22, couleur)
	draw_arc(Vector2.ZERO, 22, 0, TAU, 32, Color("222E76"), 3.0)
	draw_circle(Vector2(-7, -5), 3, Color("222E76"))
	draw_circle(Vector2(7, -5), 3, Color("222E76"))
	_dessiner_texte(nom_affiche, Vector2(0, -34))
	_dessiner_invite()
