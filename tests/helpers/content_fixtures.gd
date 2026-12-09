class_name ContentFixtures
extends RefCounted
## Builds valid content entirely in code so tests never depend on shipped content or autoloads.


static func texture() -> Texture2D:
	return PlaceholderTexture2D.new()


static func item(id: String, caps: Array[Capability] = []) -> ItemDef:
	var def := ItemDef.new()
	def.id = StringName(id)
	def.texture = texture()
	def.material = &"wood"
	def.capabilities = caps
	return def


static func state(id: String) -> StateSpec:
	var spec := StateSpec.new()
	spec.id = StringName(id)
	return spec


static func stateful() -> StatefulCap:
	var cap := StatefulCap.new()
	cap.states = [state("off"), state("on")] as Array[StateSpec]
	return cap


static func surface() -> SurfaceCap:
	var cap := SurfaceCap.new()
	cap.segments = PackedVector2Array([Vector2(-50, -100), Vector2(50, -100)])
	return cap


static func container(capacity: int = 4) -> ContainerCap:
	var cap := ContainerCap.new()
	cap.capacity = capacity
	return cap


static func anchor(id: String = "seat", pose: StringName = &"sit") -> AnchorSpec:
	var spec := AnchorSpec.new()
	spec.id = StringName(id)
	spec.pose = pose
	return spec


static func anchors() -> AnchorCap:
	var cap := AnchorCap.new()
	cap.anchors = [anchor("seat"), anchor("pillow", &"lie")] as Array[AnchorSpec]
	return cap


static func piece(part: String = "torso", z_rel: int = 1) -> WearPiece:
	var p := WearPiece.new()
	p.rig_part = StringName(part)
	p.texture = texture()
	p.z_rel = z_rel
	return p


static func wearable(slot: String = "top") -> WearableCap:
	var cap := WearableCap.new()
	cap.slot = StringName(slot)
	cap.pieces = [piece("torso"), piece("arm_upper_l", -1)] as Array[WearPiece]
	return cap


static func character(id: String = "test:kid") -> CharacterDef:
	var def := CharacterDef.new()
	def.id = StringName(id)
	def.body_shape = &"child"
	var parts: Dictionary[StringName, Texture2D] = {}
	for part: StringName in ContentUtil.RIG_PARTS:
		parts[part] = texture()
	def.parts = parts
	var palette: Dictionary[StringName, Color] = {&"skin": Color.WHITE, &"hair": Color.BLACK, &"eyes": Color.BLUE}
	def.palette = palette
	var expression := ExpressionSet.new()
	expression.eyes = texture()
	expression.mouth = texture()
	var expressions: Dictionary[StringName, ExpressionSet] = {&"neutral": expression}
	def.expressions = expressions
	return def


static func make_seed(seed_id: String, def_id: String, parent: String = "") -> EntitySeed:
	var entry := EntitySeed.new()
	entry.seed_id = StringName(seed_id)
	entry.def = StringName(def_id)
	if parent != "":
		entry.parent_seed = StringName(parent)
		entry.slot = &"surface"
	return entry


static func room(id: String = "test:room") -> RoomDef:
	var def := RoomDef.new()
	def.id = StringName(id)
	def.size = Vector2(2560, 1440)
	def.background = texture()
	def.floor_y = 1060.0
	return def


static func cue(event: String = "drop") -> FeedbackCueDef:
	var def := FeedbackCueDef.new()
	def.event = StringName(event)
	return def


## A DefSet holding one of everything, including every capability kind.
static func full_set() -> DefSet:
	var set := DefSet.new()
	var kitchen_sink: Array[Capability] = [DraggableCap.new(), surface(), container(), stateful(), anchors(), wearable(), HoldableCap.new()]
	set.items = [item("test:sink", kitchen_sink), item("test:plain")] as Array[ItemDef]
	set.characters = [character()] as Array[CharacterDef]
	var r: RoomDef = room()
	r.seeds = [make_seed("a", "test:sink"), make_seed("b", "test:plain", "a")] as Array[EntitySeed]
	set.rooms = [r] as Array[RoomDef]
	set.cues = [cue()] as Array[FeedbackCueDef]
	return set


static func index(pack_id: String, sets: Array[DefSet]) -> ContentIndex:
	var pack := PackManifest.new()
	pack.id = StringName(pack_id)
	pack.sets = sets
	var idx := ContentIndex.new()
	idx.packs = [pack] as Array[PackManifest]
	return idx
