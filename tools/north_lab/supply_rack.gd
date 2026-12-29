extends "res://side_shell.gd"
# Parts have to suit the pickup, inspection and reloading views. On a loose
# magazine reveal the follower through the opening. Ammo belongs to the
# inventory state, so an empty magazine must never show a fresh cartridge.
const LONG_FEEDS={
	# depth, curve, side span, across, finish, seam, motif
	"a_mag":[160.,2.,91.,49.,"515856","373f43","heavy"],
	"b_mag":[180.,1.5,116.,60.,"373c40","555a5d","heavy"],
	"m_akm":[175.,62.,68.,28.,"373c3e","464b4c","stamp"],
	"m_ak74":[175.,38.,66.,28.,"8b4228","633427","bakelite"],
	"m_101":[175.,35.,66.,28.,"383b39","2a302e","mould"],
	"m_aug":[175.,17.,66.,29.,"675841","39382d","waffle"],
	"m_nato":[172.,14.,65.,28.,"545b61","43484e","stamp"],
	"m_fam":[159.,3.5,65.,28.,"454846","303334","stamp"],
	"m_n39":[141.,37.,63.,28.,"353a41","464c51","stamp"],
	"m_cz":[60.,2.,68.,28.,"404348","242528","flat"],
	"m_czh":[61.,2.,70.,28.,"3b4145","5b6064","flat"],
	"m_scout":[64.,2.,65.,28.,"383c3e","262729","mould"],
	"m_ssg":[62.,2.,66.,28.,"33383f","232327","flat"],
	"m_sv":[98.,1.,69.,29.,"444b3f","353c30","mould"],
	"m_scar":[139.,6.,71.,29.,"80735c","574f43","mould"],
	"m_fal":[140.,4.,72.,28.,"393c3e","53585a","flat"],
	"m_m14":[140.,3.,72.,28.,"3e484a","53595a","stamp"],
	"m_svd":[96.,3.,70.,29.,"363b3d","454b4d","waffle"],
	"m_ump":[163.,.6,37.,27.,"35393a","26292b","mould"],
	"m_scorp":[137.,43.,35.,26.,"34373a","222629","thin"],
	"m_sport":[119.,2.,32.,25.,"34383a","474c4e","thin"],
	"m_mp":[173.,38.,37.,26.,"43494b","2c3236","thin"],
	"m_uzi":[154.,-13.,35.,26.,"363a3c","474a46","thin"],
	"m_rak":[150.,-13.,36.,26.,"40464b","52595d","thin"]
}

func magazine(k,mounted):
	if k in CLIP_STYLES:
		pistol_clip(k,55.,not mounted)
	elif k in ["m_drum","m_vaiga"]:
		coiled_case(k)
	elif k=="m_bizon":
		spiral_case()
	elif k in ["m_link","m_belt"]:
		band_case(k)
	else:
		box_case(k,mounted)

func strip_at(root,sweep,h,progress,across):
	var dy=2.*sweep*progress
	var normal=Vector2(h,-dy).normalized()
	return Vector2(root+sweep*progress*progress,-12.+progress*h)+normal*across

func raised_seam(root,arc,h,w,x,from,to,u,r,d,col,cell):
	var a=[]
	var b=[]
	var n=7 if absf(arc)>8. else 3
	for j in n:
		var pos=lerpf(from,to,float(j)/(n-1))
		var half=r*(.63 if j==0 or j==n-1 else 1.)
		a.append(strip_at(root,arc,h,pos,w*u+half))
		b.push_front(strip_at(root,arc,h,pos,w*u-half))
	for s in [-1.,1.]:
		cheek(a+b,d,col,cell,s*x,minf(.68,d*.45))

func box_case(k,mounted):
	var cfg=LONG_FEEDS[k]
	var h=cfg[0]
	var sweep=cfg[1]
	var w=cfg[2]
	var across=cfg[3]
	var base=cfg[4]
	var relief=cfg[5]
	var style=cfg[6]
	var polymer=style in ["mould","bakelite","waffle"] and k!="m_svd"
	var cell=HIDE if polymer else METAL
	var root=429.
	if mounted and family=="bull":root=172.
	if mounted and key=="ns_scorpion":root=377.
	if k in ["m_uzi","m_rak"]:root=301.
	elif k in ["m_cz","m_czh","m_sport","m_scout","m_ssg","m_sv"]:root=416.
	elif style=="heavy":root=431.
	var outer=[]
	var inner=[]
	var n=12 if absf(sweep)>6. else 5
	var x=across*.5
	for j in n+1:
		var p=float(j)/n
		var half=w*.5-(1.26 if j==0 else .0)
		outer.append(strip_at(root,sweep,h,p,half))
		inner.push_front(strip_at(root,sweep,h,p,-half))
	cheek(outer+inner,across,base,cell,0.,2.14 if not polymer else 3.57)
	var low=strip_at(root,sweep,h,1.,0.)
	var tilt=Basis(X,-atan2(2.*sweep,h))
	var after=stamp
	stamp=stamp*Transform3D(tilt,Vector3(0.,low.x,low.y))
	var lip=7.84 if polymer or style=="heavy" else 4.71
	rail(-w*.5-2.,w*.5+1.62,-1.,across+3.76,lip,1.32,GRIP if polymer else relief,cell)
	rail(-w*.5-1.,w*.5+1.,1.+lip*.41,across+1.41,2.06,.61,base,cell)
	shaft(Vector3(0.,-w*.21,lip*.31),Vector3(0.,-w*.21,2.8+lip*.41),2.83,OX,METAL,9)
	stamp=after
	if not mounted:
		rail(root-w*.44,root+w*.432,-12.38,across-6.,1.47,.51,VOID)
		rail(root-w*.32,root+w*.409,-12.84,across-10.,1.84,.63,"686a61",HIDE)
		shaft(Vector3(2.,root-w*.368,-13.42),Vector3(2.,root+w*.19,-13.42),3.01,SLATE,METAL,9)
		for s in [-1.,1.]:
			rail(root-w*.448,root+w*.387,-12.86,3.27,4.11,.94,relief,METAL,s*(x-2.08))
			rail(root-w*.449,root+w*.083,-15.41,5.26,1.81,.51,SLATE,METAL,s*(x-3.43))
	var down=clampf(24./h,.14,.32)
	if style in ["stamp","heavy","waffle","mould"]:
		var count=3 if style=="heavy" or k=="m_sv" else 4 if style!="waffle" else 5
		if k in ["m_akm","m_ump"]:count=3
		var panel=style in ["waffle","mould"]
		for i in count:
			var u=lerpf(-.346,.346,float(i)/(count-1))
			var r=1.26 if panel else 4.61 if style=="heavy" else 2.97
			raised_seam(root,sweep,h,w,x+.35,down,.93,u,r,2.38,relief,cell)
			if style=="stamp":
				raised_seam(root,sweep,h,w,x+1.41,down+.027,.91,u,r*.46,.52,base,cell)
		if panel:
			var steps=5 if style=="waffle" else 2
			for j in steps:
				var t=lerpf(down+.021,.91,float(j)/(steps-1))
				var pos=strip_at(root,sweep,h,t,.0)
				for s in [-1.,1.]:
					block(Vector3(s*(x+.41),pos.x,pos.y),Vector3(2.51,w*.797,2.86),relief,cell,Basis(X,-atan2(sweep*2.*t,h)))
	elif style=="bakelite":
		for u in [-.374,.374]:raised_seam(root,sweep,h,w,x+.12,.22,.941,u,3.67,2.39,relief,HIDE)
		raised_seam(root,sweep,h,w,x+.14,.85,.956,.0,7.07,2.15,relief,HIDE)
	elif style=="thin":
		raised_seam(root,sweep,h,w,x+.07,.145,.946,.27,1.86,1.67,relief,cell)
		for j in (6 if h>126. else 4):
			var t=.237+j*.115
			var p=strip_at(root,sweep,h,t,-w*.204)
			for s in [-1.,1.]:
				var q=Vector3(x*s,p.x,p.y)
				shaft(q-X*s*.24,q+X*s*.46,1.91,VOID,METAL,7,1.46)
	else:
		raised_seam(root,sweep,h,w,x+.18,.07,.99,-.409,2.36,1.57,relief,cell)
		raised_seam(root,sweep,h,w,x+.18,.65,.94,.29,1.42,1.57,relief,cell)
	for s in [-1.,1.]:
		rail(root-w*.452,root-w*.17,.81,1.42,3.94,.62,VOID,METAL,s*x)
		type_line("serie"+str(Book.size_of(k)),Vector3((x+.16)*s,root+2.,-5.24),s,w*.538,3.76,base)

func coiled_case(k):
	var disk=k=="m_vaiga"
	var col="3a3d3f" if disk else "414647"
	var center=Vector3(0.,426.,83.)
	var spokes=7 if disk else 12
	rail(391.,461.,6.,38.,57.,3.,SLATE)
	rail(388.,463.,7.,42.,7.,2.,GRIP)
	for s in [-1.,1.]:
		var out=X*s
		turned(center,out,[[-.12,73.4],[40.,74.81,col],[43.,76.29,SLATE],[47.,76.23,OX],
			[48.,75.3,STEEL,.15],[48.,73.,SLATE],[45.5,72.6,OX],[45.5,68.,col],
			[47.,66.6,STEEL],[48.,65.,SLATE],[48.,61.,col],[46.4,58.6,GRIP],[46.4,21.,col],
			[48.3,18.64,SLATE],[48.3,11.21,col],[51.,10.84,GRIP],[52.17,9.63,SLATE],[52.17,.0,OX]],32)
		for j in spokes:
			var dir=Y.rotated(X,TAU*j/spokes)
			var turn=Basis(X,TAU*j/spokes)
			block(center+dir*40.2+out*46.98,Vector3(3.12,36.53,5.12 if disk else 3.6),SLATE if j%2==0 else col,METAL,turn)
		if disk:
			for j in 5:
				var p=center+Y.rotated(X,(j+.5)*TAU/5.)*69.+out*45.5
				shaft(p-out*.63,p+out*1.08,1.73,VOID,METAL,8)
		elif s>0:
			rail(403.,449.,83.,4.31,7.,1.,SLATE,METAL,53.)
		else:
			coin(center+out*52.,out,4.92,STEEL,GRIP,-.21)

func spiral_case():
	var q=Vector3(0.,0.,17.)
	turned(q,Y,[[389.,.0],[389.,28.,OX],[392.,33.,SLATE],[404.,33.,OX],[405.,32.,STEEL],
		[418.,31.8,OX],[421.,30.9,GRIP],[656.,30.8,"383c3c"],[659.,32.7,SLATE],[665.,32.88,OX],
		[667.,33.74,SLATE],[678.,33.74,GRIP],[681.,30.8,SLATE],[681.,28.,OX],[679.,27.4,GRIP],
		[679.,10.,GRIP],[683.,9.52,OX],[683.,.0,SLATE]],24)
	for i in 7:
		var y=426.+i*34.5
		turned(q,Y,[[y-1.,30.64],[y,32.64,SLATE],[y+3.28,32.64,"3e4241"],[y+4.8,30.68,SLATE]],24)
	for j in 12:
		var vec=Basis(Y,j*TAU/12.)
		block(q+vec*Vector3(31.14,538.,0.),Vector3(1.52,231.,4.3),OX,METAL,vec)
	for y in [402.,664.]:rail(y-8.,y+8.,-11.,24.,26.,2.41,OX)

func band_case(k):
	var rigid=k=="m_link"
	var tint="545e4a" if rigid else "726d4e"
	var mark_col="3a4638" if rigid else "57533d"
	var cell=METAL if rigid else WEB
	rail(347.,509.,62.,98.,136.,5.,tint,cell)
	rail(344.,512.,3.,103.,17.,2.,mark_col,cell)
	rail(343.,513.,11.,104.,4.54,1.07,SLATE if rigid else tint)
	rail(345.,511.,126.,101.,9.,2.,mark_col,cell)
	for s in [-1.,1.]:
		for y in ([377.,423.,469.] if rigid else [374.,468.]):
			if rigid:
				rail(y-3.,y+3.,69.,3.76,82.,1.3,"626b52",cell,s*49.5)
				rail(y-2.,y+2.,69.,1.6,76.,.67,tint,cell,s*51.)
			else:
				rail(y-11.,y+11.,69.,4.8,116.,.91,mark_col,WEB,s*49.3)
				for dy in [-8.,8.]:rail(y+dy-1.,y+dy+1.,68.,1.04,108.,.21,"8c866a",WEB,s*51.96)
				for z in [33.,41.]:rail(y-12.,y+12.,z,3.8,2.81,.78,STEEL,METAL,s*52.)
				for dy in [-11.,11.]:rail(y+dy-1.63,y+dy+1.63,37.,3.86,11.,.63,SLATE,METAL,s*52.)
		if rigid:
			for z in [17.,119.]:rail(354.,502.,z,3.23,4.54,.71,mark_col,cell,s*49.)
			for y in [363.,494.]:coin(Vector3(s*51.,y,7.),X*s,2.41,STEEL,OX)
			mark(Vector3(s*49.3,449.,46.),s,34.4,6.7,21,tint)
		else:
			rail(391.,451.,78.,1.84,27.,.33,"857d5e",WEB,s*49.73)
			mark(Vector3(s*50.84,421.,78.),s,48.7,7.3,21,"857d5e")
	rail(501.,517.,28.,31.,32.,2.73,SLATE)
	rail(504.,519.,29.,17.,24.,1.42,GRIP)

const LOTS=preload("res://print_lots.gd").CARDS
func decal_lot(slot,origin,right,down,normal,label,limit=657.):
	var u=16.+672.*(slot%3)
	var v=512.*(slot/3)
	var p=origin-(right+down)*.5
	var bottom=502. if label else 325.
	quad(p,p+right,p+right+down,p+down,normal,WHITE,18,(u+16.)/2048.,
		(v+(351. if label else 15.))/3072.,(u+limit)/2048.,(v+bottom)/3072.)

func pack_lot(k):
	var cfg=LOTS[k]
	var slot=LOTS.keys().find(k)
	var ink=cfg[2]
	var paper=cfg[3]
	var band=cfg[4]
	var w=cfg[6]
	var d=cfg[7]
	var h=cfg[8]
	var rim=paper if cfg[5] in [1,2] else ink
	var fold=2.31
	casing([[.77,0.,w-1.,h-1.,1.4],[1.35,0.,w,h,1.76],[d-2.51,0.,w,h,1.67],
		[d-1.71,0.,w-1.08,h-1.08,1.7]],rim,MUSLIN)
	rail(.0,.94,.0,w-1.,h-1.42,2.36,ink,MUSLIN)
	rail(d-1.82,d-1.14,.0,w-2.14,h-1.21,2.,GRIP,MUSLIN)
	rail(d-1.21,d,.0,w-.8,h-.6,1.56,paper,MUSLIN)
	for s in [-1.,1.]:
		var flap=ink if s<0 else band
		decal_lot(slot,Vector3(.0,d*.5-.57,(h*.5+.15)*s),Y*(d-6.1),X*s*(w-5.12),Z*s,false)
		decal_lot(slot,Vector3((w*.5+.144)*s,d*.48,.0),Y*(-s)*(d-9.),Z*(h*.58),X*s,true)
		for edge in [-1.,1.]:
			var corner=Vector3((w*.5-.67)*s,2.11,(h*.5-.69)*edge)
			bar(corner,corner+Y*(d-4.64),.43,paper,MUSLIN)
		rail(1.3,d-2.76,h*.395,1.01,2.42,.36,band,MUSLIN,s*(w*.5-.19))
		rail(1.41,d-2.66,-h*.395,1.04,2.38,.41,flap,MUSLIN,s*(w*.5-.22))
		var at=Vector3(.0,(d+.18 if s>0 else -.19),.0)
		decal_lot(slot,at,X*s*(w*.682),Z*(h*.524),Y*s,true,298.)
		for side in [-1.,1.]:
			var f=at+X*side*(w*.427)
			var dir=Vector3(.0,.0,h*.43)
			var j=side*X*(w*.049)
			quad(f-dir-j,f-dir+j*.37,f+dir+j*.37,f+dir-j,Y*s,band,MUSLIN)
			var corner=at-X*side*(w*.442)
			var crease=corner.lerp(at,.16)-Z*(h*.319)
			bar(corner-dir,crease,.41,band,MUSLIN)
	# The lifted tuck at the opening, the crease and the paper seam are
	# visible on end even when the print has mipmapped away.
	rail(d-4.21,d-.31,h*.5-.89,w*.43,2.54,.44,band,MUSLIN)
	rail(d-1.32,d+.38,h*.5-2.13,w*.43,4.14,.36,band,MUSLIN)
	rail(d*.22,d*.89,h*.5-.39,1.34,1.02,.25,paper,MUSLIN,w*.469)

func quiver():
	for j in 4:
		var origin=Vector3(7.7*(j%2),0.,8.2*(j/2))
		var tint="824634" if j%2 else "49362d"
		turned(origin,Y,[[.0,.0],[.0,3.17,SLATE],[9.,3.17,OX],[10.,2.77,STEEL],[267.,2.67,tint],
			[268.12,3.42,SLATE],[278.,3.43,OX],[279.,3.02,STEEL],[282.,3.81,POLISH],[300.,.0,STEEL]],10)
		for k in 3:
			var side=X.rotated(Y,k*TAU/3.+j*1.194)
			var center=origin+Y*9.1
			var pts=[center+side*2.47,center+side*6.84,center+side*4.71+Y*25.,center+side*2.31+Y*43.]
			for f in [-1.,1.]:quad(pts[0],pts[1],pts[2],pts[3],side.cross(Y)*f,PAPER if k else "a84e3d",MUSLIN)
	for y in [55.,236.]:
		rail(y,y+13.1,4.,17.61,17.92,3.81,FERN,WEB,3.91)
		for at in [y+2.,y+9.]:
			rail(at,at+1.21,4.,18.06,18.37,4.04,"3a4138",HIDE,3.91)
