import bpy,numpy as np,cv2,sys
def load(p):
    bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=p);o=max([o for o in bpy.data.objects if o.type=='MESH'],key=lambda o:len(o.data.vertices));M=np.array(o.matrix_world);me=o.data
    V=np.array([v.co for v in me.vertices])@M[:3,:3].T+M[:3,3];me.calc_loop_triangles();T=np.array([t.vertices for t in me.loop_triangles]);TL=np.array([t.loops for t in me.loop_triangles]);uv=np.zeros(len(me.loops)*2);me.uv_layers[0].data.foreach_get('uv',uv);uv=uv.reshape(-1,2)
    N=np.zeros(len(me.loops)*3);me.corner_normals.foreach_get('vector',N);N=N.reshape(-1,3)@np.linalg.inv(M[:3,:3]);N/=np.linalg.norm(N,axis=1)[:,None]+1e-9
    mt=me.materials[0];im={}
    for n in mt.node_tree.nodes:
        if n.type=='TEX_IMAGE' and n.image:
            for l in n.outputs[0].links:im[(l.to_socket.name,l.to_node.type)]=n.image
    return o,V,T,TL,uv,N,im
def img(i):
    a=np.array(i.pixels[:],np.float32).reshape(i.size[1],i.size[0],-1);return a
def splat(V,T,TL,uv,N,A,ax,S=700,n=900000,lim=None):
    r=np.random.default_rng(0);P=V[T];ar=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1);t=r.choice(len(T),n,p=ar/ar.sum());b=r.random((n,2));s=b.sum(1)>1;b[s]=1-b[s];w=np.c_[1-b.sum(1),b]
    p=(P[t]*w[:,:,None]).sum(1);u=(uv[TL[t]]*w[:,:,None]).sum(1);nn=(N[TL[t]]*w[:,:,None]).sum(1);h,wd=A.shape[:2];c=A[(np.clip(u[:,1]%1,0,.9999)*h).astype(int),(np.clip(u[:,0]%1,0,.9999)*wd).astype(int),:3]
    i,j,d,sg=ax;lo,hi=lim if lim else(V.min(0)-.05,V.max(0)+.05);sc=S/max(hi[i]-lo[i],hi[j]-lo[j]);x=((p[:,i]-lo[i])*sc).astype(int);y=((hi[j]-p[:,j])*sc).astype(int);z=p[:,d]*sg;l=.55+.5*np.clip(nn@np.array([.3,-.3,.8]),-.3,1);H=np.full((S+2,S+2,3),.45,np.float32);o=np.argsort(z);H[np.clip(y[o],0,S),np.clip(x[o],0,S)]=np.clip(c[o]*l[o][:,None],0,1)
    H=(H[:,:,::-1]*255).astype(np.uint8);st=.1 if (hi-lo).max()<2.5 else .5
    for k in np.arange(np.ceil(lo[i]/st)*st,hi[i],st):
        X=int((k-lo[i])*sc);cv2.line(H,(X,0),(X,S),(90,90,90) if abs(k)>1e-6 else (0,0,255),1);cv2.putText(H,f'{k:.1f}',(X+1,S-3),0,.33,(0,255,255),1)
    for k in np.arange(np.ceil(lo[j]/st)*st,hi[j],st):
        Y=int((hi[j]-k)*sc);cv2.line(H,(0,Y),(S,Y),(90,90,90),1);cv2.putText(H,f'{k:.1f}',(1,Y-1),0,.33,(0,255,255),1)
    return H
if __name__=='__main__':
    for i in sys.argv[2:]:
        o,V,T,TL,uv,N,im=load(f'/home/claude/src/fal/m3/{i}_model_glb.glb');print(i,len(V),len(T),{k:(v.name,v.size[:]) for k,v in im.items()},V.min(0).round(2),V.max(0).round(2));A=img(im[('Base Color','BSDF_PRINCIPLED')])
        cv2.imwrite(f'/tmp/s/l{i}.jpg',np.hstack([splat(V,T,TL,uv,N,A,(0,2,1,-1)),splat(V,T,TL,uv,N,A,(1,2,0,1))]))
