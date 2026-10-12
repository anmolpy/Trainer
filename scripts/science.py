import urllib.request, urllib.parse, json, re
from pathlib import Path
ids=['28965198','38970765','38393985','27219125','34542869','39205815','32078168','12641640','41343037']
for pmid in ids:
    url='https://www.ebi.ac.uk/europepmc/webservices/rest/search?'+urllib.parse.urlencode({'query':'EXT_ID:'+pmid+' AND SRC:MED','format':'json','resultType':'core'})
    try:
        data=json.load(urllib.request.urlopen(url)); r=data['resultList']['result'][0]
        text=r.get('title','')+'\n'+r.get('authorString','')+'\n'+r.get('abstractText','No abstract available')
        Path('.tools/science-'+pmid+'.txt').write_text(re.sub('<[^>]+>','',text))
        print(pmid+' '+re.sub('<[^>]+>','',text))
    except Exception as e: print(pmid,str(e))
