@tool
class_name PickableItem extends RigidBody3D
## Objeto agarrable del mundo: lata, botella, mochila, bate...
##
## Esta escena es una PRE-FAB física fija (D-009):
##   raíz RigidBody3D (capa 2, mask 7) + hijo "Malla" (MeshInstance3D) +
##   hijo "Colision" (CollisionShape3D) + "AreaInteraccion" (Area3D, capa 2).
## Al soltar, Player.drop_item() instancia SIEMPRE esta escena; el descriptor
## aporta item_mesh, que puede ser un Mesh suelto o una PackedScene completa
## (instanciada como hijo de "Malla", conservando jerarquía y materiales).
##
## Script con @tool: al asignar el descriptor en el EDITOR se ve el objeto en el
## hijo "Malla", que puede rotarse/posicionarse/escalarse para decorar; la
## colisión convexa se recalcula sola y sigue la transformación de la malla.
##
## Ciclo de vida en el juego:
##   - El Player lo mira (el rayo choca con el Area3D de la capa 2) y aprieta
##     USE: Player._on_grabbed_object mete `item` en el inventario y libera
##     este nodo del mundo.
##   - Al soltarlo (clic derecho > "soltar", o la tecla G), Player.drop_item()
##     instancia esta escena y llama a launch().

## Ficha del tipo de objeto. Quien instancia el objeto (Player al soltar, o el
## editor al ponerlo en el mundo) la asigna ANTES de entrar al árbol: así el
## objeto conserva su contenido y estado (una mochila soltada sigue cargando
## lo que llevaba adentro).
@export var item_descriptor: ItemDescriptor:
	set(valor):
		item_descriptor = valor
		_aplicar_descriptor()

## El objeto REAL (con su contenido y estado). Si quien lo instancia no lo
## asigna, _ready lo crea a partir del descriptor.
var item: ItemInstance

## Instancia de PackedScene montada bajo "Malla" (null si item_mesh es Mesh).
var _escena_instanciada: Node

## Firma visual de la última colisión generada: [transform de Malla, mesh de
## Malla, lista de [transform hasta la raíz, mesh]]. Evita reconstruir el casco
## convexo (operación cara) en cada frame del editor cuando nada cambió.
var _firma_colision: Array = []


func _ready() -> void:
	# El setter pudo correr antes de que existieran los hijos: reaplica acá.
	_aplicar_descriptor()
	if Engine.is_editor_hint():
		return  # en el editor solo interesa el preview del objeto
	if item == null:
		if item_descriptor == null:
			push_warning("PickableItem '%s': sin item_descriptor y sin item; se descarta." % name)
			queue_free()
			return
		item = ItemInstance.new(item_descriptor)
	if item_descriptor != item.descriptor:
		item_descriptor = item.descriptor
	name = item.descriptor.item_name
	await item_descriptor.ensure_icon(self)


func _get_hint() -> String:
	return "Press USE to pickup"


## Lanza el objeto con una velocidad de salida (m/s) constante.
## Es velocidad y no fuerza a propósito: así la salida no depende de la masa
## (una mochila y una lata salen igual) y no hay que calibrar por objeto.
func launch(velocity: Vector3) -> void:
	linear_velocity = velocity


## Solo en el editor: la colisión sigue al hijo "Malla", de modo que decorar
## el objeto a mano (rotarlo, posicionarlo) mantiene el collider donde se ve.
func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		_sincronizar_colision()


## Monta el objeto del descriptor en "Malla": instancia la PackedScene como
## hija o asigna el Mesh directamente. Luego aplica decorar_malla() a todas las
## mallas del subárbol y regenera la colisión convexa.
## Sin descriptor (o sin item_mesh) no hay forma visible: la colisión se borra.
func _aplicar_descriptor() -> void:
	var malla: MeshInstance3D = get_node_or_null(^"Malla") as MeshInstance3D
	if malla == null:
		return  # los hijos aún no existen: _ready lo reintenta
	if _escena_instanciada != null:
		if is_instance_valid(_escena_instanciada):
			malla.remove_child(_escena_instanciada)
			_escena_instanciada.free()
		_escena_instanciada = null
	malla.mesh = null
	if item_descriptor != null:
		
		var recurso: Resource = item_descriptor.item_mesh
		if recurso is PackedScene:
			var instancia: Node = (recurso as PackedScene).instantiate()
			if instancia is Node3D:
				malla.add_child(instancia)
				_escena_instanciada = instancia
				if item_descriptor is FlashlightDescriptor:
					var light : LightComponent = _escena_instanciada.find_child("LightComponent")
					if light:
						
						light.set_enabled(item_descriptor.is_light_on)
						print_debug(light.enabled)
			else:
				push_warning("PickableItem: item_mesh de '%s' no instancia un Node3D." % item_descriptor.item_name)
				instancia.free()
		elif recurso is Mesh:
			malla.mesh = recurso as Mesh
		elif recurso != null:
			push_warning("PickableItem: item_mesh de '%s' no es Mesh ni PackedScene." % item_descriptor.item_name)
		
		_decorar_mallas(malla)
	_sincronizar_colision()


## Aplica el hook de decoración del descriptor a cada MeshInstance3D presente.
func _decorar_mallas(nodo: Node) -> void:
	if item_descriptor != null and nodo is MeshInstance3D:
		item_descriptor.decorar_malla(nodo as MeshInstance3D)
	for hijo in nodo.get_children():
		_decorar_mallas(hijo)


## Colisión convexa derivada de todas las mallas del objeto: la forma REAL
## (un casco convexo con su silueta), no una caja genérica. Las transformaciones
## de "Malla" y de cada malla se HORNEAN en los puntos y "Colision" queda con
## transformación identidad: Godot no soporta escalar cuerpos ni formas de
## colisión (docs oficiales > Troubleshooting physics issues).
func _sincronizar_colision() -> void:
	var malla: MeshInstance3D = get_node_or_null(^"Malla") as MeshInstance3D
	var colision: CollisionShape3D = get_node_or_null(^"Colision") as CollisionShape3D
	if malla == null or colision == null:
		return
	var mallas: Array = []
	_recoger_mallas(malla, Transform3D.IDENTITY, mallas)
	var firma: Array = [malla.transform, malla.mesh, mallas]
	if firma == _firma_colision:
		return  # nada cambió desde la última sincronización
	_firma_colision = firma
	colision.transform = Transform3D.IDENTITY
	var puntos: PackedVector3Array = []
	for entrada in mallas:
		var t: Transform3D = entrada[0]
		var m: Mesh = entrada[1]
		var casco: Shape3D = m.create_convex_shape(false, false)
		if casco is ConvexPolygonShape3D:
			# Hull(A ∪ B) = Hull(Hull(A) ∪ Hull(B)): basta reunir los vértices
			# de cada casco ya transformados al espacio local del RigidBody3D.
			puntos.append_array(t * (casco as ConvexPolygonShape3D).points)
	if puntos.is_empty():
		if colision.shape != null:
			colision.shape = null
		return
	var union: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	union.points = puntos
	colision.shape = union


## Recolecta [transform acumulada hasta la raíz, mesh] de cada MeshInstance3D
## bajo nodo. La transformación de "Malla" se aplica una sola vez al empezar.
func _recoger_mallas(nodo: Node, t_padre: Transform3D, salida: Array) -> void:
	var t: Transform3D = t_padre
	if nodo is Node3D:
		t = t_padre * (nodo as Node3D).transform
	if nodo is MeshInstance3D:
		var malla: MeshInstance3D = nodo as MeshInstance3D
		if malla.mesh != null:
			salida.append([t, malla.mesh])
	for hijo in nodo.get_children():
		_recoger_mallas(hijo, t, salida)
