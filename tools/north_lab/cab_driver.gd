extends "res://field_guide.gd"
# Sitting, hands at the throttle and the brake. The face and cap can
# turn as a single piece when checking the clear side of the platform.
const COAT="4b5b5c"
const TRIM="9eaa99"
const WOOL="444d4f"
const HIDE="47392e"
func build(species):
	var flesh="c89e81" if species=="Dmitri" else "bd8970"
	var hair="4e3c30" if species=="Dmitri" else "5f5147"
	var o=Vector3(-.405,1.382,-2.446)
	joint("Uniform",o)
	loft([
		[-2.636,1.835,.0,.0,COAT,INK,o.x],
		[-2.598,1.791,.181,.262,COAT,INK,o.x],
		[-2.471,1.76,.254,.337,COAT,INK,o.x],
		[-2.344,1.713,.209,.316,COAT,INK,o.x],
		[-2.31,1.734,.0,.0,COAT,INK,o.x]
	],9)
	stem(o+Y*.641,o+Y*.844,.079,.073,flesh,8)
	stem(o+Y*.625,o+Y*.725,.145,.12,"c6bda0",9)
	stem(o+Y*.624,o+Y*.672,.148,.135,"877962",9)
	stem(o+Y*.65-Z*.107,o+Y*.232-Z*.164,.017,.011,"313539")
	for s in [-1.,1.]:
		var shoulder=o+Vector3(s*.18,.591,.0)
		var elbow=o+Vector3(s*.323,.336,-.163)
		var wrist=o+Vector3(s*.225,.575,-.46)
		var hand=wrist+Vector3(-s*.014,.034,-.074)
		oval(shoulder,Vector3(.093,.091,.113),COAT)
		stem(shoulder,elbow,.098,.077,COAT,8)
		stem(shoulder.lerp(elbow,.339),shoulder.lerp(elbow,.447),.099,.096,TRIM)
		oval(elbow,Vector3.ONE*.08,COAT,null,7,3)
		stem(elbow,wrist,.083,.056,WOOL,8)
		stem(wrist.lerp(elbow,.205),wrist,.067,.063,INK)
		oval(hand,Vector3(.058,.054,.089),HIDE,null,7,4)
		stem(hand,hand-Y*.18+Z*.031,.018,.011,BLACK)
		oval(o+X*.109*s+Y*.478-Z*.128,Vector3(.073,.049,.026),WOOL)
	var h=o+Vector3(.0,.855,-.032)
	joint("Look",o+Y*.765)
	oval(h+Y*.043,Vector3(.105,.13,.121),flesh,"a2775e",10,7)
	oval(h-Y*.018-Z*.039,Vector3(.087,.082,.088),flesh,"a97960",8,5)
	oval(h+Vector3(.0,.06,.048),Vector3(.113,.124,.096),hair)
	oval(h-Z*.129,Vector3(.018,.031,.022),flesh,"9b7158",6,3)
	for s in [-1.,1.]:
		oval(h+X*s*.103+Y*.011,Vector3(.021,.039,.023),flesh,null,6,3)
		var eye_at=h+Vector3(.044*s,.038,-.108)
		stem(eye_at-X*.014,eye_at+X*.014,.007,.007,"2e2826",4)
		stem(eye_at+Vector3(-s*.022,.014,-.003),eye_at+Vector3(s*.024,.022,.011),.008,.007,hair,4)
		if species=="Dmitri":stem(h+Vector3(.0,-.022,-.126),h+Vector3(.047*s,-.032,-.111),.009,.012,hair)
	stem(h+Vector3(-.027,-.044,-.115),h+Vector3(.027,-.044,-.115),.004,.005,"6a483b")
	oval(h+Y*.135,Vector3(.123,.08,.147),WOOL,BLACK,10,6)
	stem(h+Y*.087,h+Y*.119,.12,.129,INK,10)
	oval(h+Y*.085-Z*.119,Vector3(.109,.015,.094),INK,BLACK,10,4)
	oval(h+Y*.131-Z*.147,Vector3(.029,.02,.008),"b0a384",null,6,3)
