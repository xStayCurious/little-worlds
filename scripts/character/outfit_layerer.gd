class_name OutfitLayerer
extends RefCounted
## STUB. T11 takes over this file: it will turn a character's worn items (WearableCap pieces, each tied to a rig
## part with a z_rel) into Sprite2D children of that part, using `CharacterRig.socket()` for hats and held items.
## T10 only fixes the contract: the rig exposes `parts` and `sockets`, and clothing never changes the rig structure.


static func apply(_rig: CharacterRig, _worn: Array[EntityState]) -> void:
	pass
