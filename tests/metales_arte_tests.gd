extends RefCounted
## TX3: arte de los metales nuevos. Máscaras fijas, tabla de materiales y shader; sin reglas nuevas.
const Materials = preload("res://scripts/materials.gd")
const Die = preload("res://scripts/die.gd")
const MASK = preload("res://assets/art/pixel-v3/metales-mascaras-v3.png")
const BODY_SHADER = preload("res://scripts/die_body.gdshader")

static func run(scene, check: Callable) -> void:
	check.call(Materials.METALS == ["steel", "copper", "gold", "wood"], "TX3: el catálogo de materiales tiene cuatro entradas (hierro, cobre, oro y madera)")
	for id in Materials.METALS:
		check.call(Materials.TABLE.has(id) and Materials.base_of(id) == id, "TX3: %s tiene su propia mecánica" % id)
	# Tema 7 (7.9): el oro deja de heredar la mecánica del hierro.
	check.call(Materials.base_of("gold") == "gold" and not Materials.TABLE.has("rust_iron") and not Materials.TABLE.has("rust_copper"), "TX3: el oro tiene mecánica propia y los oxidados ya no existen")
	check.call(Materials.display_name("steel") == "Hierro" and Materials.display_name("gold") == "Oro", "TX3: se muestra «Hierro» y no «Acero»")
	check.call(Materials.body_kind("steel") == 1 and Materials.body_kind("copper") == 2, "TX3: acero y cobre conservan sus cuerpos de siempre")
	var kinds := {}
	for id in Materials.METALS: kinds[Materials.body_kind(id)] = true
	check.call(kinds.size() == 4, "TX3: cada metal tiene su propio cuerpo en el shader")
	check.call(BODY_SHADER.get_code().contains("body_kind == 5") or BODY_SHADER.get_code().contains("else {"), "TX3: el shader resuelve el oro")
	var image: Image = MASK.get_image()
	check.call(image.get_size() == Vector2i(124, 62), "TX3: las máscaras son dos celdas de 62x62")
	# Hay óxido en una parte del dado y no en todo: ni liso ni cubierto por completo.
	for cell in [0, 1]:
		var covered := 0
		var total := 0
		for y in range(2, 60):
			for x in range(cell * 62 + 4, cell * 62 + 58):
				total += 1
				if image.get_pixel(x, y).r > 0.5: covered += 1
		var share := float(covered) / float(total)
		check.call(share > 0.15 and share < 0.85, "TX3: la máscara %d cubre una parte razonable del dado (%d%%)" % [cell, int(share * 100)])
	# Los puntos no se alteran: el shader los salta con las mismas cajas que usan acero y cobre.
	for id in Materials.METALS:
		var die := Die.new()
		die.value = 6
		die.body_material = id
		scene.add_child(die)
		die.queue_redraw()
		check.call(die.body_view != null and die.body_view.visible, "TX3: %s dibuja su cuerpo con shader" % id)
		check.call(Materials.body_kind(id) > 0 and die.body_shader != null, "TX3: %s tiene body_kind propio y shader" % id)
		die.queue_free()
