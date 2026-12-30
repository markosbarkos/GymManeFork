"""the body made by shape.py: points, triangles, bones, weights"""
import sys; from here import HERE,TMP
import numpy as np, json, pyfqmr
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter1d
from inkpy import edges, vnormals
z=np.load(HERE+'/data/p2.npz'); V0,T0,part,W,rest,parent,TIPS=z['V'],z['T'],z['part'],z['W'],z['rest'],z['parent'],z['tips']; names=[str(x) for x in z['names']]; idx={n:i for i,n in enumerate(names)}; WLOW=z['WL']
