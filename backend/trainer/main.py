from pathlib import Path
from dotenv import load_dotenv
import os
from contextlib import asynccontextmanager
from datetime import datetime, timezone
from typing import Annotated
from fastapi import Depends, FastAPI, HTTPException
from fastapi.responses import RedirectResponse
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from fastapi.staticfiles import StaticFiles
import httpx
from .schemas import History
from .engine import suggest


# A local .env is convenient during development; deployed environment wins.
load_dotenv(Path(__file__).resolve().parents[1] / '.env', override=False)

def config(name):
    value = os.getenv(name)
    if not value:
        raise HTTPException(503, f'{name} is not configured on the server')
    return value

@asynccontextmanager
async def lifespan(app):
    async with httpx.AsyncClient(timeout=30) as client:
        app.state.http = client
        yield

app = FastAPI(title='Trainer', lifespan=lifespan)
# The browser demo is isolated from authenticated history and coaching APIs.
app.mount('/demo', StaticFiles(directory=Path(__file__).with_name('demo'), html=True), name='demo')
bearer = HTTPBearer()

class User:
    def __init__(self, id, token):
        self.id, self.token = id, token
    @property
    def headers(self):
        return {'apikey': config('SUPABASE_ANON_KEY'), 'Authorization': f'Bearer {self.token}'}

async def service_request(method, url, **kwargs):
    try:
        return await app.state.http.request(method, url, **kwargs)
    except httpx.HTTPError:
        raise HTTPException(503, 'The connected service is unavailable. Try again shortly.')

async def user(credentials: Annotated[HTTPAuthorizationCredentials, Depends(bearer)]):
    token = credentials.credentials
    response = await service_request('GET', config('SUPABASE_URL').rstrip('/') + '/auth/v1/user', headers={'apikey': config('SUPABASE_ANON_KEY'), 'Authorization': f'Bearer {token}'})
    if response.status_code in (401, 403):
        raise HTTPException(401, 'Session expired or invalid')
    if response.status_code != 200:
        raise HTTPException(503, 'Account verification is temporarily unavailable')
    return User(response.json()['id'], token)

async def database(method, account, **kwargs):
    response = await service_request(method, config('SUPABASE_URL').rstrip('/') + '/rest/v1/trainer_history', headers={**account.headers, 'Prefer': 'resolution=merge-duplicates'}, **kwargs)
    if response.status_code in (401, 403):
        raise HTTPException(401, 'Session expired or access denied')
    if response.is_error:
        raise HTTPException(502, 'History storage is temporarily unavailable')
    return response

async def load(account):
    response = await database('GET', account, params={'user_id': f'eq.{account.id}', 'select': 'payload'})
    rows = response.json()
    if not rows:
        raise HTTPException(409, 'Upload workout history before requesting suggestions')
    return History.model_validate(rows[0]['payload'])

@app.get('/', include_in_schema=False)
def root():
    return RedirectResponse(url='/demo/')

@app.get('/health')
def health():
    return {'status': 'ok'}

@app.put('/history')
async def save_history(history: History, account: Annotated[User, Depends(user)]):
    await database('POST', account, json={'user_id': account.id, 'payload': history.model_dump(mode='json'), 'updated_at': datetime.now(timezone.utc).isoformat()})
    return {'saved': True, 'workouts': len(history.workouts)}

@app.get('/history')
async def get_history(account: Annotated[User, Depends(user)]):
    return await load(account)

@app.get('/suggestions')
async def suggestions(account: Annotated[User, Depends(user)]):
    return suggest(await load(account))
