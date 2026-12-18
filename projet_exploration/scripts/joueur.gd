class_name Joueur
extends CharacterBody2D
## Personnage contrôlé par le joueur (vue de dessus).
## Déplacement : flèches ou ZQSD. Interaction : E, Espace ou Entrée.
## Remplacez le dessin (_draw) par un AnimatedSprite2D pour habiller le personnage.

@export var vitesse := 240.0
@export var couleur := Color("76B729")
## Masque de marche (facultatif) : sprite dont les zones noires sont interdites.
## Utilisé sur la carte ; dans les lieux, laisser vide = le joueur marche librement.
@export var walk_mask: Sprite2D
var mask_image: Image
var mask_size: Vector2

func _ready() -> void:
	add_to_group("joueur")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	if walk_mask != null and walk_mask.texture != null:
		mask_image = walk_mask.texture.get_image()
		mask_size = Vector2(mask_image.get_width(), mask_image.get_height())

	var zone: Area2D = $ZoneInteraction
	zone.area_entered.connect(_on_zone_area_entered)
	zone.area_exited.connect(_on_zone_area_exited)

func _physics_process(delta: float) -> void:
	if Dialogue.actif or Transition.occupe:
		velocity = Vector2.ZERO
	else:
		var direction = Input.get_vector("gauche", "droite", "haut", "bas")

		velocity = direction * vitesse

		# Vérification horizontale
		if not est_autorise(global_position + Vector2(velocity.x * delta, 0)):
			velocity.x = 0

		# Vérification verticale
		if not est_autorise(global_position + Vector2(0, velocity.y * delta)):
			velocity.y = 0

	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if Dialogue.actif or Transition.occupe:
		return
	if event.is_action_pressed("interagir"):
		var zone: Area2D = $ZoneInteraction
		for cible in zone.get_overlapping_areas():
			if cible.has_method("interagir"):
				get_viewport().set_input_as_handled()
				cible.interagir()
				return


func _on_zone_area_entered(cible: Area2D) -> void:
	if cible.has_method("set_proche"):
		cible.set_proche(true)


func _on_zone_area_exited(cible: Area2D) -> void:
	if cible.has_method("set_proche"):
		cible.set_proche(false)


func _draw() -> void:
	draw_circle(Vector2.ZERO, 18, couleur)
	draw_arc(Vector2.ZERO, 18, 0, TAU, 32, Color("222E76"), 3.0)
	draw_circle(Vector2(-6, -4), 3, Color("222E76"))
	draw_circle(Vector2(6, -4), 3, Color("222E76"))

func est_autorise(position_joueur: Vector2) -> bool:
	# Pas de masque (lieux) : on peut aller partout.
	if walk_mask == null or mask_image == null:
		return true

	var local_pos = walk_mask.to_local(position_joueur)

	if walk_mask.centered:
		local_pos += mask_size / 2.0

	var pixel = Vector2i(
		floori(local_pos.x),
		floori(local_pos.y)
	)

	if pixel.x < 0 or pixel.y < 0:
		return false

	if pixel.x >= mask_size.x or pixel.y >= mask_size.y:
		return false

	var couleur_pixel = mask_image.get_pixel(pixel.x, pixel.y)

	return maxf(couleur_pixel.r, maxf(couleur_pixel.g, couleur_pixel.b)) > 0.15
