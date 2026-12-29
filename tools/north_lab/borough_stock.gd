extends RefCounted
# Keeping a shelf address and its approach together lets us exercise the
# player's actual reach and sight line, including the bottom shelf. Points
# are candidates, not a promise that every surface in a room will be full.
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const LONG={"sewing_case":.134,"cleaning_case":.192,"hunter":.155,"lug":.279,"tool_baseball_bat":.438,"kit":.201,"paring":.106,"cleaver":.167,"folding":.115}
const GROCER=["market","grocer","farm","fruit"]
const FOOD=["bakery","canteen","fish","bar"]
const MEDIC=["pharmacy","aid","medic"]
const TOOLS=["ranger","tackle","hardware"]
const BAY=["quarry","workshop"]
var slots:Dictionary={}
var selected:Dictionary={}
var tags:Dictionary={}
var sockets=0
var w:float
var d:float
var hand:float
var at:Vector3
var role:String
var seed_id:int

static func tables(lot,s):
	var half=lot.dim.x*.5
	var points=[]
	var count=3 if half>=8.4 else 2
	for i in count:
		var z=(float(i)-(count-1)*.5)*(3.77 if count==2 else 3.993)
		var left=-s*(half-2.439)
		if lot.type=="bar":left-=s*(.387 if i==0 else -.464)
		points.append(Vector3(left,.0,z))
	return points

static func tray(kind:String,half:float,deep:float,s:float):
	# A packing station or steel trolley. The doorway and both shopfront
	# handles remain accessible from the central aisle.
	if kind in MEDIC:return Vector3(-s*2.221,.891,deep-1.467)
	if kind in BAY:return Vector3(s*2.876,.917,deep-1.579)
	if kind in ["hotel","post","watch"]:return Vector3(s*(half*.556),.844,deep-1.434)
	if kind in TOOLS:return Vector3(-s*2.354,.854,deep-1.587)
	return Vector3(s*(half*.497),.876,deep-1.452)

func spot(key:String,p:Vector3,face:Vector3,room:float,rise:float,away:float):
	if not key in slots:slots[key]=[]
	slots[key].append([p+U*.004,face*away,room,rise])
	sockets+=1

func rack(o:Vector3):
	# Avoid the decorative stock at the ends. Top and front lip are
	# actual colliders, not a solid AABB covering the entire shelving.
	for level in [1,2,3]:
		for side in [-1.,1.]:
			spot("shelf",o+Vector3(side*.214,.2195+.485*level,.202),Z,.171,.336,1.034)

func survey(lot,sign_:float,counter:Vector3):
	w=lot.dim.x*.5;d=lot.dim.y*.5;hand=sign_;role=lot.type;at=counter
	seed_id=lot.seed
	var s=hand
	var q=tray(role,w,d,s)
	for k in [-1.,0.,1.]:
		spot("counter",at+X*.624*k+Z*(.182 if k else -.066),Z,.48 if not k else .31,1.,1.195)
		if role not in FOOD+GROCER:
			spot("cart",q+X*(.387*k)+Z*.057,-Z,.263 if k else .507,1.,1.053)
	# An empty strip just inside the windows, not on the entrance mat.
	if role not in TOOLS+BAY+MEDIC+["hotel","post","watch"]:
		spot("floor",Vector3(s*1.914,.008,d-.928),-Z,.23,1.24,.783)
	else:
		var side=s if role not in ["post","watch","hotel"]+BAY else -s
		spot("floor",Vector3(side*1.947,.008,d-.864),-Z,.265,1.24,.773)
	if role in FOOD:
		for table in tables(lot,s):
			for offset in [.179,-.188]:
				spot("table",table+Vector3(.246,.85,offset),X*s,.225,.9,1.431 if s<.0 else 1.04)
		for k in [-1.,0.,1.]:
			spot("case",Vector3(s*(w-2.323),1.562,1.654+1.028*k),-X*s,.317,.56,1.09)
	elif role in MEDIC:
		for k in [.479,.706]:
			spot("drawer",Vector3(s*(w-.94),1.108,1.213+k),-X*s,.239,.774,1.206)
	elif role in ["hotel","watch","post"]:
		if role=="hotel":
			for a in [-.873,.056,.985]:
				spot("tea",Vector3(-s*(w-3.782)+s*.262,.537,1.712+a),s*X,.189,1.01,.971)
		if role=="post":rack(Vector3(-s*(w-2.376),.0,-d+1.368))
		if role=="watch":
			for k in [-.151,.166]:spot("table",Vector3(-s*(w-2.4)+.206,.85,.85+k),X*s,.226,1.,1.414 if s<.0 else 1.022)
	elif role in TOOLS+BAY:
		if role in TOOLS:
			rack(Vector3(at.x,.0,-d+.867))
			rack(Vector3(-s*(w*.57),.0,-d+.867))
		else:rack(Vector3(-s*(w-1.954),.0,-d+.973))
		for side in [-1.,0.,1.]:
			var pos=Vector3(s*(w-1.419 if role in BAY else w-1.367),1.117,.722 if role in BAY else .655)
			spot("toolbox",pos+X*.452*side+Z*.166,Z,.535 if not side else .318,1.,.946)
	elif role in GROCER:
		for z0 in [-.75,.347,1.027]:
			var middle=Vector3(-s*(w*.421),.0,-.822+z0)
			for level in [1,2]:
				spot("aisle",middle+X*s*.247+U*(.19+.382*level),X*s,.157,.28,1.023)
		rack(Vector3(.0,.0,-d+.853))
		rack(Vector3(-s*(w*.57),.0,-d+.853))
		for k in [-1.,1.]:spot("scale",Vector3(-s*(w-.986)+s*.162,1.0845,1.545+k*.687),X*s,.248,.7,.918)

func priority(key):
	if key=="sewing_case":
		if role in MEDIC:return ["drawer","counter","cart"]
		if role in TOOLS:return ["toolbox","cart","counter"]
		if role=="hotel":return ["tea","counter","cart"]
		return ["counter","shelf"]
	if key=="cleaning_case":return ["counter","toolbox","cart"]
	if role in FOOD:
		if key in ["paring","cleaver"]:return ["counter","case"]
		if key=="opener":return ["case","counter"]
		if key.begins_with("fruit") and role=="canteen":return ["floor","table"]
		return ["table","case","counter"]
	if role in MEDIC:
		if key=="pills":return ["drawer","counter"]
		if key=="kit" and role!="pharmacy":return ["cart","counter"]
		if key=="pet":return ["cart","drawer"]
	elif role in ["hotel","post","watch"]:
		if key=="tool_baseball_bat":return ["counter"]
		if key=="pet":return ["tea","table","cart"]
		if key=="can_b":return ["shelf","cart"]
		if key=="kit":return ["cart","counter"]
		if key=="can_c":return ["cart","counter"]
	elif role in TOOLS+BAY:
		if key in ["lug","hunter","folding"]:return ["toolbox","counter","cart"]
		if key.begins_with("can"):return ["shelf","cart","counter"]
		if key=="pet":return ["cart","shelf"]
	elif role in GROCER:
		if key in ["opener","paring"]:return ["counter"]
		if key.begins_with("fruit"):return ["scale","aisle","floor"]
		if key in ["can_c","can_b"]:return ["aisle","shelf"]
		if key=="pet" or key=="can_a":return ["shelf","aisle"]
	return ["counter","cart","shelf","floor"]

func arrange(lot,s,counter,keys):
	survey(lot,s,counter)
	for key in keys:
		var options=priority(key)
		var chosen=[]
		var tag=""
		var high=.259 if key=="pet" else .144
		var radius=LONG.get(key,.072)
		for cat in options:
			if not slots.has(cat):continue
			var variants=slots[cat]
			for i in variants.size():
				var trial=variants[(hash(key)+seed_id+i)%variants.size()]
				if radius>trial[2] or high>trial[3]:continue
				var passable=true
				for other in selected:
					var dst=trial[0].distance_to(selected[other][0])
					if dst<radius+LONG.get(other,.083)+.107:passable=false;break
				if not passable:continue
				chosen=trial;tag=cat;break
			if not chosen.is_empty():break
		assert(not chosen.is_empty(),"No usable space for "+role+" "+key)
		if chosen.is_empty():continue
		tags[key]=tag
		selected[key]=chosen
	return self
