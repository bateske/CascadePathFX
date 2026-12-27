"""Decode page captures without resampling between pixels."""
import numpy as np
from PIL import Image
from pathlib import Path
def frames(name):
    buf=np.fromfile(Path('build')/(name+'.raw'),dtype=np.uint8)
    return np.unpackbits(buf.reshape(-1,8,1,128),axis=2,bitorder='little').reshape(-1,64,128)*255
def still(name,t=0):
    return Image.fromarray(frames(name)[t])
def sheet(names,path,scale=3,columns=3):
    im=Image.new('L',(132*columns,68*((len(names)+columns-1)//columns)),72)
    for i,n in enumerate(names):
        if isinstance(n,str):n=(n,0)
        im.paste(still(*n),(132*(i%columns)+2,68*(i//columns)+2))
    im.resize((im.width*scale,im.height*scale),Image.Resampling.NEAREST).save(path)
if __name__=='__main__':
    sheet(['title','party','store','road',('road',175),'plains','sign','choice','story','history','camp','map','stock',('hunt',12),('fish',37),'cross',('ferry',38),('raft',66),'ill','snow',('raid',8)],'build/review.png')
    sheet([('film%d'%i,45) for i in range(16)],'build/rushes.png',3,4)
