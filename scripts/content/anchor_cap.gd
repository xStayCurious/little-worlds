class_name AnchorCap
extends Capability

@export var anchors: Array[AnchorSpec]


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if anchors.is_empty():
		errors.append("AnchorCap.anchors is empty")
	var seen: Dictionary = {}
	for i: int in anchors.size():
		var anchor: AnchorSpec = anchors[i]
		if anchor == null:
			errors.append("AnchorCap.anchors[%d] is null" % i)
			continue
		errors.append_array(ContentUtil.prefixed(anchor.validate(), "anchors[%d]" % i))
		if anchor.id in ContentUtil.RESERVED_SLOTS:
			errors.append("AnchorCap anchor id '%s' is a reserved slot name" % anchor.id)
		if seen.has(anchor.id):
			errors.append("AnchorCap.anchors has duplicate id '%s'" % anchor.id)
		seen[anchor.id] = true
	return errors
