# Проходы пещер: до каждой вещи есть путь ниже порога стен. Где порог мешал, пол опущен.
import numpy as np,json,os,heapq
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','data');N=1024;P=D+'/world.bin';b=bytearray(open(P,'rb').read());H=np.frombuffer(bytes(b[:N*N*4]),np.float32).reshape(N,N).copy();B=np.frombuffer(bytes(b[N*N*4:N*N*5]),np.uint8).reshape(N,N);W=json.load(open(D+'/world.json'));ix=lambda v:int(round((v+1024)/2-.5));ch=0
for k,c in W['caves'].items():
    s0=(ix(c['to'][1]),ix(c['to'][0]));best={s0:H[s0]};pr={};q=[(H[s0],s0)]
    while q:
        d,a=heapq.heappop(q)
        if d>best[a]:continue
        for dz,dx in((0,1),(1,0),(0,-1),(-1,0)):
            n=(a[0]+dz,a[1]+dx)
            if not(0<=n[0]<N and 0<=n[1]<N) or B[n]!=7 or abs(n[1]*2-1023-c['to'][0])>62:continue
            nd=max(d,H[n]+.002*0)
            if nd<best.get(n,1e9):best[n]=nd;pr[n]=a;heapq.heappush(q,(nd,n))
    for s in W['st']:
        if s[4]=='' or abs(s[1]-c['to'][0])>56 or not -104<s[2]-c['to'][1]<12:continue
        n=(ix(s[2]),ix(s[1]));m=best.get(n)
        if m is None:print(k,s[0],s[5],'вне');continue
        if m>3.6:
            print(k,s[0],s[5],'перевал',round(float(m),2));a=n
            while a in pr:
                for dz in(-1,0,1):
                    for dx in(-1,0,1):
                        z=(a[0]+dz,a[1]+dx)
                        if H[a]>3.4 and H[z]>3.3 :H[z]=3.3+.1*((z[0]+z[1])%2);ch+=1
                a=pr[a]
            for z in best:best[z]=min(best[z],best[z])
print('клеток',ch);b[:N*N*4]=H.tobytes();open(P,'wb').write(b)
