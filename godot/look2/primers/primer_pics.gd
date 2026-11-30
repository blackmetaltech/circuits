class_name PrimerPics
extends PrimerR
## One painter that has every picture of the concept cards: a `p_<picture id>` method for each of chapters 1 to 6 and 9 (the chain
## PrimerPaint > PrimerC1 > ... > PrimerC6 > PrimerR). `draw_pic` finds the method by the picture id the engine sends; an id with no method draws a
## loud placeholder and logs an error, so a missing picture fails a test instead of showing blank paper.

func has_pic(id: String) -> bool: return has_method("p_" + id)

func draw_pic(id: String, r: Rect2) -> void:
	if has_pic(id): call("p_" + id, r)
	else:
		push_error("primer picture '%s' has no drawer" % id)
		c.draw_rect(r, Color(0.9, 0.3, 0.2, 0.25), true)
		txt(r.get_center(), "missing picture: " + id, Color(0.7, 0.1, 0.05), 18, 0, true)
