extends RefCounted
# Both gestures use the same skeleton and contacts as held items. Local X
# faces the back of a left hand. Turn the knuckles to the brow and the
# palm to the mouth. Keep the cheek clear as the thumb folds in.
const COUGH=[Vector3.ZERO,Vector3(60,37,26),Vector3(15,19,17),
	Vector3(19,27,11),Vector3(21,35,15),Vector3(26,37,16),Vector3(34,41,21)]
const BROW=[Vector3.ZERO,Vector3(39,23,18),Vector3(17,17,11),
	Vector3(10,14,9),Vector3(14,20,10),Vector3(18,24,13),Vector3(22,29,14)]
static func contact(solver,sk,along,frame,sweeping):
	var thumb=frame*Vector3(.07,-.98,.079) if sweeping else frame*Vector3(.19,.98,-.018)
	var palm=solver.PistolFit.aim_axes(thumb,along)
	var ref=solver.PistolFit.rest_frame(sk,1)
	return palm*ref.transposed()*sk.get_bone_global_rest(sk.find_bone("hand_l")).basis
