class_name CbKit
## STAND-IN for a core class (scripts/touch-test.sh): only what lets the project compile.
extends RefCounted
const ACC := Color(0.9, 0.6, 0.2)
const TX := Color(0.9, 0.9, 0.9)
const DIM := Color(0.6, 0.6, 0.6)
static func header(_b, _t, _s) -> void: pass
static func panel(_t, _f, _b) -> Array: return [PanelContainer.new(), VBoxContainer.new()]
static func label(_t, _s := 16, _c := TX, _w := false) -> Label: return Label.new()
static func btn(_t, _cb, _k := "", _s := 16) -> Button: return Button.new()
