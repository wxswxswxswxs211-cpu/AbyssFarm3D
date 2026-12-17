# Skeleton keys in rig space. Aim vectors use Blender coordinates, -Y forward.
def simple(name,tint):
    m=bpy.data.materials.new(name);m.diffuse_color=(*tint,1);m.use_nodes=True
    bs=m.node_tree.nodes['Principled BSDF'];bs.inputs[0].default_value=(*tint,1);bs.inputs['Roughness'].default_value=.88
    return m
def skin(female):
    body=read('man')[0];rig=body.parent;rig.name="Survivor"
    m=material(Path('source/man/char_tex.png'));paint(body,m)
    for name in ['Gloves','Sleeve','Jacket','Face']:
        ma=m.copy();ma.name=name;body.data.materials.append(ma)
    # Anchor the wrist split to the imported skin, keeping its UVs.
    for f in body.data.polygons:
        x,y,z=body.matrix_world@f.center
        if abs(x)>.516:f.material_index=1
        elif abs(x)>.273:f.material_index=2
        elif z>1.538:f.material_index=4
        elif z>.966:f.material_index=3
        f.use_smooth=False
    if female:
        for v in body.data.vertices:
            x,y,z=body.matrix_world@v.co
            if 1.53<z<1.76:
                v.co.x*=.89
                if z<1.637:v.co.y+=.84
            elif abs(x)<.24 and z>.94:v.co.x*=.905
            if z<.92 and z>.2:v.co.x*=.944
        # Separate hair cap, fringe locks and scarf weighted to original bones.
    body.data.materials.append(simple('Wool',(.087,.111,.101) if not female else (.23,.041,.032)))
    body.data.materials.append(simple('Hair',(.043,.025,.016)))
    bm=bmesh.new();bm.from_mesh(body.data);layer=bm.verts.layers.deform.verify()
    def loft(rows,midx,bn='head',n=10):
        prev=[]
        for z,x,y,rx,ry in rows:
            row=[bm.verts.new((100*(x+rx*cos(t*2*pi/n)),100*(y+ry*sin(t*2*pi/n)),z*100)) for t in range(n)]
            for v in row:v[layer][body.vertex_groups[bn].index]=1.
            if prev:
                for j in range(n):bm.faces.new([prev[j-1],prev[j],row[j],row[j-1]]).material_index=midx
            else:bm.faces.new(list(reversed(row))).material_index=midx
            prev=row
        bm.faces.new(row).material_index=midx
    loft([(1.492,0,.051,.133,.155),(1.527,0,.032,.138,.142),(1.549,0,.042,.117,.133),(1.581,0,.036,.109,.119)],5,'neck_01')
    if female:
        loft([(1.55,0,.024,.096,.13),(1.581,0,.012,.095,.12),(1.61,0,.009,.089,.105),(1.628,0,.016,.084,.096)],5)
        loft([(1.71,0,.065,.103,.138),(1.773,0,.066,.086,.12),(1.811,0,.061,.048,.061)],6)
        for i in [-1,1]:
            loft([(1.52,i*.092,.073,.024,.044),(1.615,i*.088,.076,.029,.089),(1.723,i*.075,.065,.036,.111),(1.77,i*.056,.068,.028,.079)],6)
        loft([(1.483,0,.206,.052,.033),(1.589,0,.168,.102,.064),(1.735,0,.142,.1,.069)],6)
    # Reinforce joints while retaining the weights, texture layout and low-poly silhouette.
    edges=[e for e in bm.edges if .35<abs((e.verts[0].co.x+e.verts[1].co.x)*.005)<.404 or .46<(e.verts[0].co.z+e.verts[1].co.z)*.005<.536]
    bmesh.ops.subdivide_edges(bm,edges=edges,cuts=1,use_grid_fill=True)
    for height in [15.8,55.5,97.9,128.5]:
        bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),dist=.0001,plane_co=(0,0,height),plane_no=(0,0,1))
    bm.to_mesh(body.data);bm.free();body.data.update()
    body.data.transform(body.matrix_world.copy())
    vv=[v.co for v in body.data.vertices if v.co.z>1.71]
    print('CROWN',[(min(v[i] for v in vv),max(v[i] for v in vv)) for i in range(3)])
    rig.data.transform(rig.matrix_world.copy())
    rig.matrix_world=M.Identity(4)
    body.matrix_parent_inverse=M.Identity(4);body.matrix_basis=M.Identity(4)
    bpy.context.view_layer.update()
    # Original outfit remains available. Expose independent short-sleeve, shorts and skin surfaces.
    for label in ['Shirt','Forearm','Shin','Shorts']:
        ma=m.copy();ma.name=label;body.data.materials.append(ma)
    for f in body.data.polygons:
        x,y,z=f.center
        if f.material_index==2 and z<1.285:f.material_index=8
        elif f.material_index in (2,3) and z<1.53:f.material_index=7
        elif f.material_index==0 and .158<z<.555:f.material_index=9
        elif f.material_index==0 and .555<=z<.981:f.material_index=10
    body.data.materials.append(simple("Shoes",(.71,.71,.66)))
    for f in body.data.polygons:
        if f.center.z<.158:f.material_index=11
    body.shape_key_add(name="Basis")
    for label in ['Summer','Jaw','Brow','Nose']:
        morph=body.shape_key_add(name=label,from_mix=False)
        for v in morph.data:
            x,y,z=v.co
            if label=='Summer':
                if .157<z<.556:
                    v.co.x=(.159 if x>0 else -.159)*.20+x*.80
                    v.co.y=.056+(y-.056)*.82
                if .980<z<1.435 and abs(x)<.243:
                    v.co.y=.044+(y-.044)*.798
                if z>1.19 and y>.155 and abs(x)<.188 and z<1.53:v.co.y=.151
            elif abs(x)<.112 and y<.036 and 1.555<z<1.736:
                if label=='Jaw' and z<1.635:v.co.x*=.75;v.co.z+=.012
                if label=='Brow' and 1.655<z<1.697:v.co.z+=.012;v.co.x*=1.12
                if label=='Nose' and abs(x)<.044 and 1.604<z<1.665:v.co.y-=.016
    print('skin',body.name,len(body.data.loop_triangles),[m.name for m in body.data.materials])
    return rig,body
grips={}
def action(rig,name,duration,cycle):
    sc=bpy.context.scene
    sc.render.fps=30;sc.frame_start=1;sc.frame_end=duration+1
    rig.animation_data_create();a=bpy.data.actions.new(name);a.use_fake_user=True;rig.animation_data.action=a
    bones=rig.pose.bones
    def direction(b,k,target):
        v=bones[k].bone.head_local-bones[b].bone.head_local
        return v.rotation_difference(V(target))
    last={}
    frames=grips[name]=[]
    for tick in range(duration+1):
        t=tick/duration;u=2*pi*t;s=sin(u);c=cos(u)
        targets={};bob=0;tilt=0;twist=0
        stride=name in ('walk','run');run=name=='run';jump=name=='jump';eat=name=='eat';reach=name=='reach';grab=name=='take'
        operating=name in ('open_can','fill','drink','eat','present','snack')
        env=sin(t*pi)**2 if not cycle else 0
        lift=min(1,t*4,(1-t)*4) if eat else env
        lift=lift*lift*(3-2*lift)
        if operating:
            # Grip trajectories and the animated skeleton use the exact same clock.
            lift=min(1,t*4.5,(1-t)*4.5)
            lift=lift*lift*(3-2*lift)
            if name=='present':lift=1.
            pump=name=='fill'
            tilt=.405*lift if pump else .126*lift
            bob=-.415*lift if pump else -.013*lift
            mouth=V((0,-.117,1.613))
            base=V((-.208,-.219,1.087))
            center=V((-.115,-.323,1.275));rot=0.;tool=0.;lever=0.
            if name=='open_can':
                center=V((.035,-.327,1.293))
                tool=sin(6*pi*t)*.28
            if name=='drink':
                rot=-1.98+.095*cos(6*pi*t)
                center=mouth-Q((1,0,0),rot)@V((0,0,.161))
            if name in ('eat','snack'):
                rot=-1.21+.093*cos(6*pi*t)
                center=mouth+V((-.027,-.073,-.02))
            if pump:
                lever=(-.114+.392*cos((t-.22)*pi*10.6))*lift
                center=V((-.086,-.344,.632))
            center=base.lerp(center,lift)
            frames.append([*rnd(center),round(rot*lift,4),round(tool,4),round(lever,4),round(lift,5)])
        elif stride:
            bob=(-.053 if run else -.029)-(.05 if run else .019)*cos(2*u);tilt=.181 if run else .085;twist=(.127 if run else .088)*c
        elif jump:tilt=.19+.08*s;bob=-.085*(1-env)
        elif eat:tilt=.127*lift;twist=-.104*lift
        elif grab:tilt=.77*lift;bob=-.264*lift;twist=.23*lift
        else:bob=.005*s;tilt=.031+.014*c;twist=.032*s
        low=name in ('low','duck')
        flat=name in ('prone','crawl')
        climbing=name=='climb'
        brace=name in ('brace','carry_long','swing')
        if low:tilt=.47;bob=-.371+.022*cos(2*u) if name=='duck' else -.37
        if flat:tilt=1.42;bob=-.734+.012*cos(2*u)
        if climbing:tilt=.52*env;bob=-.172*env
        if name=='punch':twist=-.43*env;tilt=.27*env
        RX=lambda t:Q((1,0,0),t)
        RZ=lambda t:Q((0,0,1),t)
        targets.update(pelvis=RZ(-twist*.73),spine_01=RX(tilt*.6),spine_03=RZ(twist)@RX(tilt),head=RZ(.24*twist)@RX(tilt*.35+(.155*lift if eat else 0)))
        if flat:targets.update(pelvis=RX(1.42),spine_01=RX(1.45),head=RX(.62))
        for i,suff in [(1,'_l'),(-1,'_r')]:
            swing=c*i if stride else .027*s*i;phase=s*i
            thigh=(.81 if run else .479)*swing+(.292 if run else .092)
            knee=(.23+(1.31 if run else .492)*max(0,-phase)+(.33 if run else .075)*max(0,phase)) if stride else .18
            if name=='fill':thigh=.09+1.12*lift;knee=.18+1.97*lift
            if jump:thigh=.34+(.36+i*.23)*env;knee=.772+.41*env
            if grab:thigh=.09+.769*lift;knee=.18+1.491*lift
            if low:
                thigh=1.18+(.355*i*c if name=='duck' else .172*i)
                knee=1.95+(.38*i*c if name=='duck' else .23*i)
            if flat:
                thigh=-1.54+(.237*i*c if name=='crawl' else .0)
                knee=.17+.22*max(0,phase) if name=='crawl' else .085
            if climbing:thigh=.08+env*(1.18+.65*c*i);knee=.18+env*(1.38+.38*c*i)
            targets['thigh'+suff]=RX(-thigh);targets['calf'+suff]=RX(-thigh+knee)
            targets['foot'+suff]=RX(1.47 if flat else .28*env if jump else max(0,-phase)*(.49 if run else .26) if stride else 0)
            ua='upperarm'+suff;la='lowerarm'+suff;hand='hand'+suff
            arc=(.698 if run else .368)*swing
            upper=V((i*.133,sin(arc)+.029,-cos(arc)))
            fore=V((i*.09,sin(arc-1.49 if run else arc-.212),-cos(arc-1.49 if run else arc-.212)))
            if jump:upper=V((i*.58,i*.39,-.59));fore=V((i*.16,-.71,-.13+i*.32))
            if (eat or reach or grab) and i==-1:
                upper=upper.lerp(V((.08,-.815,-.48) if eat else (-.079,-.41,-.93) if grab else (-.13,-1,-.14)),lift)
                fore=fore.lerp(V((.58,-.301,.817) if eat else (.339,-.39,-.92) if grab else (.36,-1,.068)),lift)
            if low:upper=V((.32*i,.29*i*c,-.86));fore=V((.12*i,-1.,-.28))
            if flat:
                upper=V((i*.45,-.62-(.32*c*i if name=='crawl' else 0),-.57))
                fore=V((-.42*i,-.87,.19))
            if climbing:
                upper=upper.lerp(V((.53*i,-.72,.83-1.74*t)),min(1,env*2.5))
                fore=fore.lerp(V((-.32*i,-.69,.8-1.6*t)),min(1,env*2.5))
            if name=='punch':
                upper=upper.lerp(V((.083,-1,.11) if i<0 else (.24,.42,-.87)),env)
                fore=fore.lerp(V((.32,-1,.17) if i<0 else (-.46,-.81,.41)),env)
            if name=='guard':
                upper=V((i*.34,-.51,-.81));fore=V((-.64*i,-.27,.99))
            if brace:
                raise_=1 if name=='brace' else env if name=='swing' else 0
                upper=V((.22*i,-.65-.29*raise_,-.9+.67*raise_))
                fore=V((-.26*i,-.93,.23+.28*raise_))
            targets[ua]=direction(ua,la,upper)
            targets[la]=direction(la,hand,fore)
            targets[hand]=targets[la]
            if operating and (i==-1 or name in ('fill','open_can')):
                # Analytic two-link IK, with elbows out and below the wrist.
                p=V((i*.224,.099-.09*tilt,1.416+bob))
                A=(bones[ua].bone.head_local-bones[la].bone.head_local).length
                B=(bones[la].bone.head_local-bones[hand].bone.head_local).length
                target=center+V((.079*i,.055,-.019))
                if name=='open_can' and i==-1:target=center+V((-.194,.063+.11*sin(tool),.039))
                if name=='fill' and i==1:target=V((.292,-.592+.394*cos(lever)+.075,1.138+.394*sin(lever)))
                if i==1:target=V((.297,-.08,1.085)).lerp(target,lift)
                delta=target-p;d=max(.056,min(delta.length,A+B-.002));axis=delta.normalized()
                pole=V((i*.66,.19,-.94));axis2=(pole-axis*pole.dot(axis)).normalized()
                along=(A*A-B*B+d*d)/(2*d)
                elbow=axis*along+axis2*sqrt(max(0,A*A-along*along))
                targets[ua]=direction(ua,la,elbow)
                targets[la]=direction(la,hand,axis*d-elbow)
                targets[hand]=direction(la,hand,(-.46*i,-.84,.07 if pump else .22))
        # Compute local transforms independently from absolute rotations; keep quaternion continuity.
        for nm,q in targets.items():
            b=bones[nm];p=b.parent
            while p and p.name not in targets:p=p.parent
            parent=targets[p.name] if p else Q()
            rest=b.bone.matrix_local.to_quaternion()
            value=rest.inverted()@parent.inverted()@q@rest
            if nm in last and value.dot(last[nm])<0:value.negate()
            last[nm]=value
            b.rotation_mode='QUATERNION';b.rotation_quaternion=value;b.keyframe_insert('rotation_quaternion',frame=1+tick)
            if nm=='pelvis':
                b.location=rest.inverted()@V((.0094*s if stride else 0,0,bob))
                b.keyframe_insert('location',frame=1+tick)
    rig.animation_data.action=None
    for b in bones:b.matrix_basis=M.Identity(4)
for female in [False,True]:
    rig,body=skin(female)
    for name,frames in [('idle',84),('walk',29),('run',20),('jump',32),('reach',16),('take',25),('eat',54),('open_can',72),('drink',61),('fill',99),('present',36),('snack',43),('duck',34),('low',49),('crawl',48),('prone',49),('guard',45),('punch',17),('brace',54),('carry_long',42),('swing',24),('climb',44)]:action(rig,name,frames,name in ('idle','walk','run'))
    bpy.context.scene.frame_set(1)
    part='mira' if female else 'ilya'
    emit(part,[body,rig],True)
    rig.animation_data.action=bpy.data.actions['idle'];bpy.context.scene.frame_end=85
    bpy.data.orphans_purge(do_recursive=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(Path('source',part+'.blend').resolve()),compress=True)

Path('art/motion.json').write_text(json.dumps(grips),encoding='utf8')
