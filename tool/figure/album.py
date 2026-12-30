"""album.py prefix cell cols rows phases [a:b | slug ...] : every movement at these moments, side by side"""
import sys; from here import HERE,TMP
import see,cv2,numpy as np,os
if __name__=='__main__':
    pre,P,cols,rows,ph=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4]),sys.argv[5]; L=[l.strip() for l in open(HERE+'/data/use.txt')]; a=sys.argv[6:]
    if a and ':' in a[0]: i,j=a[0].split(':'); L=L[int(i or 0):int(j or len(L))]
    elif a: L=a
    ex=os.environ.get('JOINT',''); n=cols*rows//len(ph.split(','))
    for k in range(0,len(L),n):
        it=[f'{s}@{ph}'+ex for s in L[k:k+n]]; im=see.make(it,P,cols); cv2.imwrite(f'{pre}{k//n}.png',im); print(f'{pre}{k//n}.png',L[k],'...',L[min(k+n,len(L))-1])
