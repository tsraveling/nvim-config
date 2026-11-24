const PREFAB = preload("path_to_res")

static func spawn(tx: String, parent: Node) -> ActionButton:
	var ob: ActionButton = PREFAB.instantiate()
	parent.add_child(ob)
	ob.text = tx
	return ob

