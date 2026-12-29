extends "res://field_guide.gd"
# A snow figure assembled from the square's common objects. The stockpot
# makes a battered hat and a bit of checked scarf is caught on the branch.
func build(_species):
	var fresh="e2e2d9";var grey="a6b3bc"
	joint("OldScout",O)
	oval(Y*.342,Vector3(.48,.443,.462),fresh,grey,12,7)
	oval(Y*.862-X*.028,Vector3(.368,.39,.365),fresh,"b9c2bf",11,7)
	oval(Y*1.34+X*.018,Vector3(.314,.31,.318),fresh,"bac6c4",11,7)
	for i in 3:
		oval(Vector3(0.,.68+i*.151,-.339-.026*(1-i%2)),Vector3(.036,.038,.033),BLACK,null,6,4)
	for i in 5:
		var u=i-2.
		oval(Vector3(.023+u*.046,1.226+.009*u*u,-.288+u*u*.004),Vector3(.013,.014,.02),INK,null,5,3)
	for j in [-1.,1.]:
		oval(Vector3(.012+j*.107,1.407-j*.013,-.286),Vector3.ONE*.036,BLACK,null,6,4)
		oval(Vector3(.004+j*.107,1.421-j*.013,-.317),Vector3.ONE*.009,"ead7b0",null,5,3)
		var end=Vector3(.91*j,1.075+.084*j,-.012)
		var root=Vector3(.258*j,.83,.027)
		stem(root,end,.044,.018,"4e3527")
		stem(root.lerp(end,.657),end+Vector3(-.04*j,.123,.12),.022,.007,"412d24")
		stem(root.lerp(end,.872),end+Vector3(.107*j,-.03,-.122),.012,.004,"4a3425")
	stem(Vector3(.012,1.328,-.28),Vector3(.076,1.284,-.553),.066,.012,"bd5c31",8)
	var cap=Vector3(-.035,1.55,.0)
	var top=cap+Vector3(.053,.276,.0)
	stem(cap,top,.268,.207,"475961",11)
	for q in [0.,.073,.932]:
		var c=cap.lerp(top,q)
		var w=.283-.059*q
		stem(c,c+Y*.023,w,w,"38434d" if q==0. else "6a7575",11)
	for j in [-1.,1.]:stem(cap+X*j*.245+Y*.054,cap+X*j*.335+Y*.054,.042,.026,"535459")
	stem(top,top+Y*.046,.224,.215,fresh,10)
	var scarf=Y*1.099-X*.016
	for n in 3:stem(scarf+Y*.051*n,scarf+Y*.051*(n+1),.31-.013*n,.286,"883432" if n!=1 else "c5a878",12)
	for n in 6:
		var a=scarf+Vector3(.169+.024*n,.072-.077*n,-.266-.016*sin(n))
		stem(a,a+Vector3(.026,-.087,-.016*cos(n)),.061,.056,"8d3836" if n%3!=1 else "cdaa79")
	for i in 14:
		var q=X.rotated(Y,i*2.39)
		oval(q*(.39+.117*cos(i*1.32))+Y*.048,Vector3(.142,.086,.123),fresh,grey,6,3)
