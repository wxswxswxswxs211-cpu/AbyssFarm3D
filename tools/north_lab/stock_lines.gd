extends "res://eagle_shell.gd"
# Separate silhouette, finish and action pieces. Origin and bore height
# are shared with the character rig and muzzle sockets.
const Book=preload("res://arsenal_book.gd")
const PALETTES={
	"gold":["e3ad47","775222","ffe5a1"],"silver":["c1c8cd","606976","ebeeeb"],
	"walnut":["80533c","492e28","ae7955"],"russet":["905135","56322b","b57951"],
	"amber":["b67233","764424","ddad68"],"cedar":["997350","674a39","c69969"],
	"poly":["393f43","242b2e","5c6364"],"charcoal":["45484a","303233","676a6d"],
	"iron":["4b535b","262d33","717c81"],"blue":["445161","2b3540","71828c"],
	"ivory":["ebe2cc","817060","fff5dc"],"rose":["c08090","755368","ddadba"],
	"fern":["70745a","444b3f","979977"],"sand":["a28d6c","685a46","cdaf80"],
	"red":["c5503a","753832","d87551"]
}
var key=""
var design=[]
var family=""
var cut=""
var paint=[]
var length_=0.
var material_index=HIDE

# Eye box, ocular relief and mounting feet. The moving part names are
# preserved so that aiming, the mirror and the shoulder use the same asset.
func glass(y,z,s):
	var compact=key in ["ns_aug","ns_m4glass","ns_falfold"] or family=="bull"
	var cold=key=="ns_sv98" or key=="awm"
	var far=key in ["awm","barrett"]
	var body="3b403c" if cold else "303638" if compact else "282d30"
	var band="414548" if not cold else "515548"
	var pos=Vector3(0,y,z-84.*s)
	var restore=stamp
	var bottom=-53. if not far else -68.
	if compact:bottom=-55.
	var short=s<.7
	if short:bottom=z-12.6
	var base_z=minf(bottom-3.,pos.z+32.41*s)
	rail(y-74.*s,y+118.*s,base_z+1.87,28.71*s,8.34*s,2.67,body)
	for dy in [-28.,74.]:
		var p=pos+Y*dy*s
		var w=16.94*s
		cheek([[p.y-w*.691,p.z+10.*s],[p.y+w*.691,p.z+10.*s],[p.y+w*.691,p.z+21.*s],
			[p.y+1.27*w,base_z-4.*s],[p.y+1.32*w,bottom],[p.y-1.21*w,bottom],
			[p.y-1.21*w,base_z-4.*s],[p.y-w*.71,p.z+23.*s]],24.*s,body,METAL,0.,1.44*s)
		turned(p,Y,[[-11.*s,15.51*s],[-11.*s,18.82*s,band],[-9.42*s,20.17*s,body],[8.8*s,20.17*s,body],
			[10.41*s,18.78*s,band],[10.41*s,15.58*s,body]],22)
		for side in [-1.,1.]:
			rail(p.y-10.11*s,p.y+9.86*s,p.z,9.51*s,6.91*s,.71*s,body,METAL,21.*side*s)
			rail(p.y-w,p.y+w,base_z+3.*s,7.*s,11.*s,.67*s,band,METAL,13.21*side*s)
			pin(Vector3(16.42*side*s,p.y,base_z+3.*s),side,3.82*s,OX,.69)
			for offset in [-5.,4.61]:
				var pt=p+Vector3(22.*side,offset,-4.21)*s
				shaft(pt,pt+Z*2.82*s,2.17*s,band,METAL,8)
				shaft(pt-Z*.131*s,pt+Z*.47*s,1.14*s,VOID,METAL,6)
	stamp=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*s),pos)
	var rear=-109. if not compact else -82.
	var front=183. if not compact else 124.
	var rear_r=24. if not compact else 20.
	var lens_r=32. if not compact else 22.
	turned(O,Y,[[rear,rear_r],[rear+6.,rear_r,body],[rear+9.,rear_r-.67,band],
		[rear+18.,rear_r-.67,body],[rear+22.,rear_r,band],[-48.,rear_r,body],
		[-41.,16.,body],[87.,16.,body],[88.,16.34,band],[91.,16.71,body],
		[front-(43. if not compact else 19.),lens_r,body],[front-6.,lens_r,body],
		[front-4.,lens_r+.49,band],[front,lens_r+.49,body]],26)
	for side in [-1.,1.]:
		var end=Y*(rear if side<.0 else front)
		var r=rear_r if side<.0 else lens_r
		var axis=Y*side
		var shadow="151819"
		var tint="355766" if side>0 else "393e52"
		turned(end,axis,[[-2.,r+.61],[.0,r+.612,body],[1.71,r-.71,band,.142],[1.71,r-2.17,body],
			[1.27,r-2.63,shadow],[-4.61,r-2.63,shadow],[-4.61,r-4.32,body],[-8.2,r-4.32,shadow]],28)
		shaft(end-axis*8.83,end-axis*8.12,r-4.14,tint,GLASS,26)
		for j in 2:
			var c=end-axis*(11.21+j*4.16)
			turned(c,axis,[[-1.,r-.56],[-.4,r+.94,band],[1.4,r+.94,body],[2.,r-.54,body]],24)
	var sleeve=rear+23.
	turned(O,Y,[[sleeve-2.,rear_r-.874],[sleeve,rear_r+1.12,band],[sleeve+12.,rear_r+1.12,body],
		[sleeve+13.36,rear_r-1.17,band]],26)
	for i in 28:
		var spin=Basis(Y,i*TAU/28.)
		block(spin*Vector3(rear_r+1.04,sleeve+6.,0.),Vector3(1.01,10.69,1.68),band,WEB,spin)
	var middle=Y*17.38
	for axis in [-Z,X,-X]:
		var r=10.03 if axis==-X else 13.37
		var scale_=.828 if axis==-X else 1.
		turned(middle,axis,[[11.,r],[16.,r+1.41,body],[20.,r+1.41,band],[20.,r-.45,VOID],
			[23.,r-.47,body],[24.,r+1.73,band],[31.,r+1.73,body],[32.,r+.42,band,.13],[32.,r-.74,body],
			[31.41,r-1.67,band],[31.41,.0,body]],18)
		for j in 16:
			var spin=Basis(Quaternion(Y,axis))*Basis(Y,j*TAU/16.)
			var at=middle+spin*Vector3(r+1.63,27.59,.0)
			block(at,Vector3(.97,4.93,1.37)*scale_,band,METAL,spin)
			if j%2==0:
				block(middle+spin*Vector3(r-.93,32.,0.),Vector3(2.,.26,.68),PAPER,PAINT,spin)
	stamp=restore

func receiver_tube(a,b,z,r,c,top=-1.,n=12):
	shaft(Vector3(0.,a,z),Vector3(0.,b,z),r,c,METAL,n,top)

func notch(rear,front,low,bracket=false):
	var height=-Book.sight_mm(key)
	var eye=family in ["ar","smg","battle","bull"] and cut!="short"
	var wood=family in ["field","bolt","single","twin","pump","gas","lever"]
	if eye:
		var bottom=height+12.
		rail(rear-16.,rear+19.,bottom+3.,27.,9.,2.,OX)
		rail(rear-7.,rear+12.,(bottom+low)*.5,14.,maxf(absf(low-bottom),2.),2.,OX)
		ring_sight(rear,height,10.,6.8,GRIP)
		for side in [-1.,1.]:
			cheek([[rear-12,height+13],[rear-11,height-6],[rear+2,height-9],[rear+9,height+13]],3.,SLATE,METAL,side*13.6)
		stud(rear+1.,height+14.,37.,4.3,SLATE)
	elif family in ["pump","gas","twin","single"]:
		rail(rear,front+10.,-59.,7.,8.,1.2,OX)
	else:
		casing([[rear-13,height+11.,24,8,1],[rear+31,height+12.,22,11,2],[rear+63,low+2.,19,11,2]],SLATE)
		rail(rear-10.,rear+19.,height+10.,22.,8.,1.7,GRIP)
		for side in [-1.,1.]:
			cheek([[rear-9.,height+9.],[rear-8.,height],[rear+2.,height],[rear+10.,height+7.]],8.,GRIP,METAL,8.3*side,.58)
			for j in 4:rail(rear+15.+j*7.,rear+17.+j*7.,height+7.7+j*.56,5.,1.52,.4,STEEL,METAL,side*6.)
		stud(rear+31.,height+15.,25.,3.5,GRIP)
	if wood:
		rail(front-13.,front+8.,-58.,9.,13.,1.7,OX)
		cheek([[front-11,-61],[front-6,height+4.],[front+1.,height+1.],[front+6,-61]],3.5,OX,METAL,0.,.43)
		shaft(Vector3(0.,front-4.,height+2.),Vector3(0.,front+1.,height+2.),2.03,BRASS,METAL,8)
	else:
		receiver_tube(front-12.,front+16.,-39.,17.44,OX)
		if bracket:
			loop_bar([[front-37,-43],[front-39,-54],[front-8,height+18.],[front+5,height+18.],[front+9,-41.]],15.,10.,GRIP)
			receiver_tube(front-44.,front-28.,-39.,15.8,GRIP)
		else:
			cheek([[front-21,-46],[front-9,height+16],[front+5,height+15],[front+13,-44]],12.,GRIP)
			stud(front-6.,-54.,17.,3.12,STEEL)
		rail(front-11.,front+9.,height+16.,18.,9.,2.,SLATE)
		if family=="smg" or family=="ak" or key=="ns_sks":
			ring_sight(front,height,13.,8.5,GRIP)
		else:
			for side in [-1.,1.]:
				cheek([[front-10.,height+17.],[front-8.,height-5.],[front+4.,height-4.],[front+8.,height+14.]],3.4,OX,METAL,10.*side,.8)
		rail(front-2.,front+2.,height+7.,3.62,14.,.42,GRIP)
