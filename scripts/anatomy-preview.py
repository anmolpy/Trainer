"""Review original vectors using SVG; this is not a SwiftUI screen renderer."""
from pathlib import Path
import re
source=Path('Sources/TrainerCore/Anatomy.swift').read_text()
sections={}
for name,nextname in [('common','front'),('front','back'),('back','return common'),('side',None)]:
    start=source.index('static let side:') if name=='side' else source.index('let '+name+':')
    end=source.index('let '+nextname+':',start) if nextname in ('front','back') else source.index('return common',start) if nextname else len(source)
    sections[name]=re.findall(r'\.init\("([^"\n]+)", (nil|\.\w+), "([^"]+)"(, mirrored: true)?\)',source[start:end])
colors={'chest':'#ff6b35','shoulders':'#de9c52','quads':'#739f9b','abs':'#c08769'}
html='<html><body style="background:#0b1018;color:#f1f5f9;font:16px sans-serif"><h1>Trainer original anatomy • vector review only</h1><div style="display:flex;gap:32px">'
for view in ['front','side','back']:
    rows=sections[view] if view=='side' else sections['common']+sections[view]
    if view=='side':
        arms={'shoulder','triceps','biceps','forearm','hand'}
        rows=[r for r in rows if r[0] not in arms]+[r for r in rows if r[0] in arms]
    paths=''
    for name,muscle,path,mirror in rows:
        fill='#394554' if muscle=='nil' else colors.get(muscle[1:],'#60798d')
        p=f'<path d="{path}" fill="{fill}" stroke="#aab6c8" stroke-width="0.6"><title>{muscle}</title></path>'
        paths+=p
        if mirror: paths+='<g transform="translate(200,0) scale(-1,1)">'+p+'</g>'
    html+=f'<section><h2>{view}</h2><svg width="240" height="528" viewBox="0 0 200 440">{paths}</svg></section>'
html+='</div><p>Illustrative colors; no user data. Not native iPhone validation.</p></body></html>'
Path('docs/anatomy-preview.html').write_text(html)
