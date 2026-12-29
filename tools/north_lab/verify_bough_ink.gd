extends "res://verify_weave.gd"
# Offline bough masks and bark pigments. No changes to source GLBs or art.
func study():
	return "res://verify_bough_ink.gdshader"

func sheets():
	return {"needles":[0,0.,640],"silverleaf":[1,0.,640],"thicket":[2,0.,448],"furrow":[3,1.9,384],"silver":[4,1.6,384]}
