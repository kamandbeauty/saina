"""Powered by Poly Haven. Download CC0 diffuse maps for offline use."""
import json, urllib.request, pathlib, hashlib
ROOT=pathlib.Path(__file__).resolve().parents[1]
OUT=ROOT/'assets'/'materials'
OUT.mkdir(parents=True,exist_ok=True)
def get(url):
    with urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':'SainaEstateAssetBuilder/1.0'}),timeout=90) as r:
        return r.read()
def api(path):
    return json.loads(get('https://api.polyhaven.com/'+path))
catalog=api('assets?type=textures')
manifest={}
for role,terms in {'courtyard_stone':('stone','floor'),'hall_marble':('marble','floor'),'hall_wood':('wood','floor')}.items():
    candidates=[]
    for key,meta in catalog.items():
        name=(key+' '+meta.get('name','')+' '+meta.get('category','')+' '+' '.join(meta.get('tags',[]))).lower()
        if all(t in name for t in terms):
            candidates.append((key,meta))
    if not candidates:
        raise RuntimeError('No matching texture: '+role)
    for key,meta in sorted(candidates,key=lambda x:(-x[1].get('download_count',0),x[0])):
        maps=api('files/'+key)
        diffuse=maps.get('diff',{})
        entry=diffuse.get('2k',{}).get('jpg')
        if not entry:
            continue
        data=get(entry['url'])
        if entry.get('md5') and hashlib.md5(data).hexdigest()!=entry['md5']:
            raise RuntimeError('Checksum mismatch: '+key)
        (OUT/(role+'.jpg')).write_bytes(data)
        manifest[role]={'asset':key,'source':'https://polyhaven.com/a/'+key,'license':'CC0','sha256':hashlib.sha256(data).hexdigest()}
        break
    else:
        raise RuntimeError('No suitable 2K diffuse map: '+role)
(OUT/'sources.json').write_text(json.dumps(manifest,indent=2))
print('Powered by Poly Haven:',manifest)
