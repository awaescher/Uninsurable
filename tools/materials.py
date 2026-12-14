"""Fetch the selected CC0 Poly Haven PBR maps. No network used by the game."""
import json, hashlib, subprocess, concurrent.futures, pathlib, sys
from pathlib import Path
SETS=['marble_01','granite_tile','granite_tile_03','concrete_wall_006','metal_plate_03','fabric_leather_01','poly_wool_herringbone']
def fetch(url, dest, expected=None):
    if not dest.exists() or (expected and hashlib.md5(dest.read_bytes()).hexdigest()!=expected):
        subprocess.run(['curl','-fsSL','--retry','2','--max-time','55',url,'-o',str(dest)+'.part'],check=True)
        tmp=Path(str(dest)+'.part')
        if expected: assert hashlib.md5(tmp.read_bytes()).hexdigest()==expected
        tmp.replace(dest)
def asset(name):
    meta=Path('captures')/(name+'.json')
    fetch('https://api.polyhaven.com/files/'+name,meta)
    info=json.loads(meta.read_bytes())
    if '--preview' in sys.argv:
        sample=info['Diffuse']['1k']['jpg']
        fetch(sample['url'],Path('captures')/(name+'.jpg'),sample['md5'])
        print(name, 'arm' in info)
        return
    for channel in ['Diffuse','nor_gl','arm']:
        source=info[channel]['2k']['jpg']
        assert source['url'].startswith('https://dl.polyhaven.org/')
        fetch(source['url'],Path('art/pbr')/(name+'_'+channel+'.jpg'),source['md5'])
        print(name,channel,'OK',flush=True)
if __name__=='__main__':
    with concurrent.futures.ThreadPoolExecutor(5) as pool:
        list(pool.map(asset,sys.argv[2:] if '--preview' in sys.argv else SETS))
