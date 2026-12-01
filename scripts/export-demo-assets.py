"""Export original native anatomy paths and exercise definitions for browser parity."""
import json
import re
from pathlib import Path
root = Path(__file__).resolve().parents[1]
source = (root / 'Sources/TrainerCore/Anatomy.swift').read_text()
regions = {}
for key, start, end in [('common','let common:', 'let front:'),('front','let front:', 'let back:'),('back','let back:', 'return common'),('side','static let side:', None)]:
    chunk = source.split(start,1)[1]
    if end: chunk = chunk.split(end,1)[0]
    regions[key] = [dict(id=m[0], muscle=None if m[1]=='nil' else m[1][1:], path=m[2], mirrored=bool(m[3])) for m in re.findall(r'\.init\("([^"]+)", (nil|\.\w+), "([^"]+)"(, mirrored: true)?\)',chunk)]
source = (root / 'Sources/TrainerCore/Library.swift').read_text()
pattern = r'\("([^"]+)", "([^"]+)", "([^"]+)", \.(\w+), \[([^\]]*)\], \[([^\]]*)\], "([^"]+)", (true|false)\)'
exercises = [dict(id=i,name=m[0],equipment=m[1],pattern=m[2],kind=m[3],primary=re.findall(r'\.(\w+)',m[4]),secondary=re.findall(r'\.(\w+)',m[5]),cue=m[6],unilateral=m[7]=='true') for i,m in enumerate(re.findall(pattern,source))]
assert len(exercises) >= 24 and all(regions.values())
(root/'backend/trainer/demo/native-data.js').write_text('// Generated from TrainerCore by scripts/export-demo-assets.py.\nconst NATIVE = '+json.dumps(dict(regions=regions,exercises=exercises),separators=(',',':'))+';\n')
print(f'Exported {len(exercises)} exercises and {sum(map(len,regions.values()))} anatomy regions')
