extends SubViewport
## Generador automático de íconos de respaldo.
##
## ItemDescriptor.ensure_icon() instancia esta escena liviana (sin el modelo del
## estudio) y llama create_texture() para los objetos que no tienen ícono manual.
## Acepta tanto una MeshInstance3D suelta como la raíz Node3D de una PackedScene:
## calcula el AABB combinado de todas sus mallas, las centra y usa una cámara
## ortográfica con fondo transparente.


func create_texture(raiz: Node3D) -> ImageTexture:
	if DisplayServer.get_name() == "headless" or not is_inside_tree() or not is_instance_valid(raiz):
		if is_instance_valid(raiz):
			raiz.queue_free()
		queue_free()
		return null

	_preparar_vista(raiz)
	var aabb: Variant = _aabb_de_mallas(raiz, Transform3D.IDENTITY)
	if aabb == null:
		raiz.queue_free()
		queue_free()
		return null
	var caja: AABB = aabb as AABB
	var radio: float = caja.get_longest_axis_size() * 0.5
	if radio <= 0.0:
		raiz.queue_free()
		queue_free()
		return null

	add_child(raiz)
	# El centro del AABB está en el espacio local de raiz; basis lo lleva al
	# espacio del SubViewport antes de desplazar la raíz.
	raiz.global_position -= raiz.global_transform.basis * caja.get_center()

	var camara: Camera3D = $Camera3D
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.size = maxf(radio * 2.5, 0.01)
	camara.global_position = Vector3(0.0, 0.0, maxf(radio * 4.0, 1.0))
	camara.far = maxf(radio * 10.0, 100.0)
	camara.look_at(Vector3.ZERO)
	camara.current = true

	render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw

	var imagen: Image = get_texture().get_image()
	var textura: ImageTexture = null
	if imagen != null:
		textura = ImageTexture.create_from_image(imagen)

	if is_instance_valid(raiz):
		raiz.queue_free()
	queue_free()
	return textura


## En el ícono no deben verse luces propias de la escena (una linterna
## sobreexpondría la imagen) ni cámaras que compitan con la del SubViewport.
func _preparar_vista(nodo: Node) -> void:
	if nodo is Light3D:
		(nodo as Light3D).visible = false
	elif nodo is Camera3D:
		(nodo as Camera3D).current = false
	for hijo in nodo.get_children():
		_preparar_vista(hijo)


## AABB combinado de todas las MeshInstance3D del subárbol, en el espacio local
## de raiz. Devuelve null si no hay mallas: no hay nada que encuadrar.
## Transform3D * AABB transforma la caja (incluye rotación y escala); AABB.merge
## da la caja envolvente mínima que contiene ambas.
func _aabb_de_mallas(nodo: Node, t_padre: Transform3D) -> Variant:
	var t: Transform3D = t_padre
	if nodo is Node3D:
		t = t_padre * (nodo as Node3D).transform
	var resultado: AABB = AABB()
	var tiene: bool = false
	if nodo is MeshInstance3D:
		var malla: MeshInstance3D = nodo as MeshInstance3D
		if malla.mesh != null:
			resultado = t * malla.mesh.get_aabb()
			tiene = true
	for hijo in nodo.get_children():
		var caja: Variant = _aabb_de_mallas(hijo, t)
		if caja != null:
			resultado = caja if not tiene else resultado.merge(caja)
			tiene = true
	return resultado if tiene else null
