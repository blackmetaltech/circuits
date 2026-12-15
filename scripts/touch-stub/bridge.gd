class_name CbBridge
extends Node
## STAND-IN for core's CbBridge (scripts/touch-test.sh): no engine and no simulation. The board is ticket 5-1's reference build from
## look2/fixtures; wires and parts can be drawn, removed, undone and redone, so the bench's touch code has a board that answers.
## Nothing here says a circuit works: every reading is the fixture's.
var g = {}
var _cache := {}
var _f := {}
var _bench := {}
var _undo: Array = []
var _redo: Array = []
var _n := 0
var log: Array = []

func _init() -> void:
	for n in ["51_empty", "51_ref_live", "sandbox"]:
		_f[n] = JSON.parse_string(FileAccess.get_file_as_string("res://look2/fixtures/%s.json" % n))
	_reset()

func _reset() -> void:
	_bench = (_f["51_ref_live"].bench as Dictionary).duplicate(true); _undo.clear(); _redo.clear(); _depths()

func _depths() -> void:
	_bench["undoDepth"] = _undo.size(); _bench["redoDepth"] = _redo.size()

func _snap() -> Dictionary: return {"wires": (_bench.wires as Array).duplicate(true), "parts": (_bench.parts as Array).duplicate(true)}
func _put(s: Dictionary) -> void: _bench["wires"] = s.wires; _bench["parts"] = s.parts
func _edit() -> void: _undo.append(_snap()); _redo.clear()

func start() -> bool: return true
func stop() -> void: pass

func act(name: String, args: Array = []) -> Dictionary:
	log.append([name, args])
	match name:
		"openTicket", "newGame": _reset()
		"wire":
			var a: Array = args[0]; var b: Array = args[1]
			if a == b: return {"ok": false, "message": "A wire needs two different holes."}
			_edit(); _n += 1
			var wid := "sw%d" % _n
			(_bench.wires as Array).append({"wid": wid, "fixed": false, "path": [[float(a[0]), float(a[1])], [float(b[0]), float(b[1])]]})
			_depths(); return {"ok": true, "wid": wid, "landed": [], "dangling": [], "message": "Wire drawn."}
		"unwire":
			for w in _bench.wires:
				if str(w.wid) == str(args[0]) and not bool(w.get("fixed", false)):
					_edit(); (_bench.wires as Array).erase(w); _depths(); return {"ok": true, "message": "Wire removed."}
			return {"ok": false, "message": "No such wire."}
		"deletePart":
			for p in _bench.parts:
				if str(p.uid) == str(args[0]) and not bool(p.get("fixed", false)):
					_edit(); (_bench.parts as Array).erase(p); _depths(); return {"ok": true, "message": "Part removed.", "removedWires": []}
			return {"ok": false, "message": "No such part."}
		"undo":
			if _undo.is_empty(): return {"ok": false, "message": "Nothing to undo."}
			_redo.append(_snap()); _put(_undo.pop_back()); _depths(); return {"ok": true, "message": "Undone."}
		"redo":
			if _redo.is_empty(): return {"ok": false, "message": "Nothing to redo."}
			_undo.append(_snap()); _put(_redo.pop_back()); _depths(); return {"ok": true, "message": "Redone."}
		"placePart", "movePart", "rotatePart", "setValue", "replaceSmoked": return {"ok": false, "message": "stand-in: no engine"}
	return {"ok": true, "message": ""}

func q(name: String, _args: Array = []):
	match name:
		"bench": return _bench
		"ticketCard": return _f["51_empty"].card
		"parts": return _f["sandbox"].parts
		"board": return {"parts": _bench.parts}
		"liveFrame": return _f["51_ref_live"].frame
		"scope": return _f["51_ref_live"].scope_q
		"dmm": return _f["51_ref_live"].dmm
		"hasSave": return false
		"wallet": return {"minor": 1234, "text": "$12.34"}
		"shoebox": return _shoebox()
		"tools", "primers": return []
		"wireShort": return {"short": false}
	return {}

## The ticket's parts box, back in the engine's shape, from the fixture's flattened rows (one family per part, its values in order).
func _shoebox() -> Array:
	var fams := {}; var out: Array = []
	for r in _f["51_empty"].get("bin", []):
		var k := str(r.partId)
		if not fams.has(k):
			fams[k] = {"partId": k, "kind": str(r.kind), "name": str(r.label), "footprint": str(r.footprint), "values": [], "variants": [], "max": null, "placed": 0}
			out.append(fams[k])
		var f: Dictionary = fams[k]
		if r.get("value", null) != null and not (f.values as Array).has(r.value): (f.values as Array).append(r.value)
		var seen := false
		for va in f.variants: if str(va.id) == str(r.variant): seen = true
		if not seen: (f.variants as Array).append({"id": str(r.variant), "ratings": {}, "price": int(r.get("price", 0)), "priceText": str(r.get("price_text", ""))})
	for f in out: if (f.values as Array).is_empty(): f.erase("values")
	return out

func _req(d: Dictionary) -> Dictionary:
	if str(d.get("fn", "")) == "q": return {"ok": true, "value": q(str(d.name), d.get("args", []))}
	return {"ok": true}
