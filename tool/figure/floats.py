"""floats.py : parts that come close to the floor but do not touch it (cm)"""
from here import HERE,TMP
import sys; from floor import *
if __name__=='__main__':
    L=sys.argv[1:] or open(HERE+'/data/use.txt').read().split()
    from multiprocessing import Pool
    with Pool(2) as p: R=p.map(parts,L,chunksize=4)
    for n,us,o in R:
        q=[f'{g}:{v.min()*100:.1f}..{v.max()*100:.1f}' for g,v in o.items() if .007<v.min()<.06]
        if q: print(f'{n:36s}',' '.join(q))
