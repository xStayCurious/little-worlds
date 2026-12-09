class_name WearableCap
extends Capability

## One of head top bottom feet face.
@export var slot: StringName
## Attached to individual rig parts, so cutout limbs carry them.
@export var pieces: Array[WearPiece]


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if not slot in ContentUtil.WEAR_SLOTS:
		errors.append("WearableCap.slot '%s' is not one of head top bottom feet face" % slot)
	if pieces.is_empty():
		errors.append("WearableCap.pieces is empty")
	for i: int in pieces.size():
		var piece: WearPiece = pieces[i]
		if piece == null:
			errors.append("WearableCap.pieces[%d] is null" % i)
			continue
		errors.append_array(ContentUtil.prefixed(piece.validate(), "pieces[%d]" % i))
	return errors
