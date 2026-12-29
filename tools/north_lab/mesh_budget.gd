extends RefCounted
# Inspect the actual arrays submitted to RenderingServer. Storing an
# author-side triangle count is not enough to prove the levels exist.
static func indices(mesh,i=0):
	var shape=mesh._get_surfaces()[i]
	var raw=shape.get("lods",[])
	var out=[mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX]]
	for j in range(0,raw.size(),2):
		var bytes=raw[j+1]
		var idx=PackedInt32Array()
		if shape.vertex_count<=65536:
			idx.resize(bytes.size()/2)
			for k in idx.size():idx[k]=bytes.decode_u16(k*2)
		else:idx=bytes.to_int32_array()
		out.append(idx)
	return out

static func cost(idx):
	var used={}
	for v in idx:used[v]=true
	return Vector3i(idx.size()/3,used.size(),1)

static func extent(vertices,idx):
	var box=AABB(vertices[idx[0]],Vector3.ZERO)
	for v in idx:box=box.expand(vertices[v])
	return box
