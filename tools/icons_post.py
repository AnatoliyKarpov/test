# Из крупных рендеров делает иконки: контур, мягкая тень, резкость
import cv2,numpy as np,glob,os,sys
S=160
for f in sys.argv[1:] or glob.glob('/tmp/icraw/*.png'):
    im=cv2.imread(f,-1).astype(np.float32)/255;a=im[...,3:];rgb=im[...,:3]*(a if 1 else 1);pm=np.dstack([rgb,a]);n=im.shape[0];pad=int(n*.045);pm=cv2.copyMakeBorder(pm,pad,pad,pad,pad,cv2.BORDER_CONSTANT,value=(0,0,0,0));q=cv2.resize(pm,(S,S),interpolation=cv2.INTER_AREA)
    al=q[...,3:];c=q[...,:3]/np.maximum(al,1e-4);bl=cv2.GaussianBlur(q,(0,0),1.1);bc=bl[...,:3]/np.maximum(bl[...,3:],1e-3);c=np.clip(c+.55*(c-bc)*(al>.6),0,1)
    g=c.mean(2,keepdims=True);c=np.clip(g+(c-g)*1.16,0,1);c=np.clip((c**.88)*1.04,0,1)
    k=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(5,5));o=cv2.GaussianBlur(cv2.dilate(al[...,0],k),(0,0),.7)[...,None];sh=cv2.GaussianBlur(np.roll(o[...,0],(4,2),(0,1)),(0,0),3.)[...,None]*.55
    A=al;C=c*al;ol=np.array([.045,.05,.06],np.float32);C=C+ol*o*.95*(1-A);A=A+o*.95*(1-A);A2=A+sh*(1-A);out=np.dstack([np.clip(C/np.maximum(A2,1e-4),0,1),A2]);cv2.imwrite('/home/claude/game/icons/'+os.path.basename(f),(np.clip(out,0,1)*255+.5).astype(np.uint8))
