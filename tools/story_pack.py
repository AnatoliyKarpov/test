# ОСТОРОЖНО, СПОЙЛЕРЫ. Весь сюжет лежит в data/story.bin в сжатом виде.
# python3 story_pack.py unpack story.json   /   python3 story_pack.py pack story.json
import json,zlib,sys,os
P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','data','story.bin');K=b'gorn9tish'
x=lambda b:bytes(v^K[i%len(K)] for i,v in enumerate(b))
def load():return json.loads(zlib.decompress(x(open(P,'rb').read())))
if __name__=='__main__':
    if sys.argv[1]=='unpack':json.dump(load(),open(sys.argv[2],'w'),ensure_ascii=False,indent=1)
    else:open(P,'wb').write(x(zlib.compress(json.dumps(json.load(open(sys.argv[2])),ensure_ascii=False).encode())))
