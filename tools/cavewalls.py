# стены пещер выше и отвеснее (один раз после world.py)
import numpy as np,os
p=os.path.join(os.path.dirname(__file__),'..','data','world.bin');N=1024;b=bytearray(open(p,'rb').read());H=np.frombuffer(b[:N*N*4],np.float32).reshape(N,N).copy();B=np.frombuffer(b[N*N*4:N*N*5],np.uint8).reshape(N,N);m=(B==7)&(H>3.9)
if H[B==7].max()<9.6:
    H[m]=3.9+(H[m]-3.9)*1.55;b[:N*N*4]=H.tobytes();open(p,'wb').write(b);print('ok',H[B==7].max())
