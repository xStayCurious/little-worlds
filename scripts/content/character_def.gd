class_name CharacterDef
extends EntityDef

## The slice has exactly one.
@export var body_shape: StringName
## Rig part -> greyscale texture.
@export var parts: Dictionary[StringName, Texture2D]
## Rig part -> local joint offset.
@export var joints: Dictionary[StringName, Vector2]
## &"skin" &"hair" &"eyes"
@export var palette: Dictionary[StringName, Color]
@export var expressions: Dictionary[StringName, ExpressionSet]


func validate() -> PackedStringArray:
	var errors: PackedStringArray = super.validate()
	if body_shape == &"":
		errors.append("CharacterDef.body_shape is empty")
	for part: StringName in ContentUtil.RIG_PARTS:
		if not parts.has(part):
			errors.append("CharacterDef.parts is missing rig part '%s'" % part)
		elif parts[part] == null:
			errors.append("CharacterDef.parts['%s'] has no texture" % part)
	for part: StringName in parts:
		if not part in ContentUtil.RIG_PARTS:
			errors.append("CharacterDef.parts has unknown rig part '%s'" % part)
	for part: StringName in joints:
		if not part in ContentUtil.RIG_PARTS:
			errors.append("CharacterDef.joints has unknown rig part '%s'" % part)
	for key: StringName in ContentUtil.PALETTE_KEYS:
		if not palette.has(key):
			errors.append("CharacterDef.palette is missing '%s'" % key)
	if not expressions.has(&"neutral"):
		errors.append("CharacterDef.expressions has no 'neutral' expression")
	for key: StringName in expressions:
		var expression: ExpressionSet = expressions[key]
		if expression == null:
			errors.append("CharacterDef.expressions['%s'] is null" % key)
		else:
			errors.append_array(ContentUtil.prefixed(expression.validate(), "expressions['%s']" % key))
	return errors
