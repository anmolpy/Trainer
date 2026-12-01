from datetime import datetime, timedelta, timezone
from uuid import uuid4
import pytest
from fastapi.testclient import TestClient
import httpx
from pydantic import ValidationError
from trainer.schemas import History, Plan
from trainer.engine import suggest, validate_plan
from trainer.main import app

NOW = datetime.now(timezone.utc)
EXERCISE = str(uuid4())

def history(count=0, restricted=False):
    workouts = []
    for i in range(count):
        date = NOW - timedelta(days=(count-i)*3)
        workouts.append({'id': str(uuid4()), 'name': 'Session', 'started_at': date.isoformat(), 'finished_at': (date+timedelta(minutes=30)).isoformat(), 'exercises': [{'exercise_id': EXERCISE, 'sets': [{'kg': 50, 'reps': 8+i%3, 'completed_at': (date+timedelta(minutes=j+1)).isoformat()} for j in range(3)]}]})
    return History.model_validate({'exercises': [{'id': EXERCISE,'name': 'Press','equipment': 'Barbell','kind': 'weighted','primary': ['chest'],'secondary': ['triceps']}], 'workouts': workouts, 'check_ins': [{'muscle':'chest','date':NOW.isoformat(),'soreness':0,'readiness':4,'restricted':restricted}], 'equipment':['Barbell']})

def test_starter_and_sparse_are_honest():
    assert suggest(history(), NOW)['predictions'][0]['method']=='starter'
    assert suggest(history(1), NOW)['predictions'][0]['method']=='last_session'

def test_regression_learns_from_history_and_has_holdout_error():
    result = suggest(history(5), NOW)
    p = result['predictions'][0]
    assert p['method']=='ridge' and p['samples']==15
    assert p['mae'] is not None and p['mae'] >= 0
    changed = history(5)
    for w in changed.workouts:
        for s in w.exercises[0].sets:
            s.reps = 20
    assert suggest(changed, NOW)['predictions'][0]['predicted_reps'] != p['predicted_reps']

def test_restricted_muscle_and_equipment_excluded():
    assert suggest(history(5, restricted=True), NOW)['plan'].exercises == []
    h = history(5); h.equipment=[]
    assert suggest(h, NOW)['plan'].exercises == []

def test_future_workouts_and_warmups_not_training_data():
    h=history(5)
    h.workouts[0].finished_at=NOW+timedelta(days=1)
    for s in h.workouts[1].exercises[0].sets: s.warmup=True
    assert suggest(h, NOW)['predictions'][0]['samples']==9

def test_plan_catalog_and_load_validation():
    h=history(5); result=suggest(h, NOW); plan=result['plan']
    validate_plan(plan,h,result['recovery'])
    plan.exercises[0].kg=100
    with pytest.raises(ValueError): validate_plan(plan,h,result['recovery'])
    plan.exercises[0].exercise_id=uuid4()
    with pytest.raises(ValueError): validate_plan(plan,h,result['recovery'])

def test_plan_pydantic_rejects_excess_volume_and_nonfinite():
    obj=suggest(history(5), NOW)['plan'].model_dump(mode='json')
    obj['exercises'][0]['sets']=100
    with pytest.raises(ValidationError): Plan.model_validate(obj)
    obj['exercises'][0]['sets']=3; obj['exercises'][0]['kg']=float('nan')
    with pytest.raises(ValidationError): Plan.model_validate(obj)

def test_api_verifies_token_and_uses_user_identity(monkeypatch):
    monkeypatch.setenv('SUPABASE_URL','https://supabase.test')
    monkeypatch.setenv('SUPABASE_ANON_KEY','public-key')
    saved=[]
    def handler(request):
        if request.url.path == '/auth/v1/user':
            return httpx.Response(200,json={'id':'user-a'}) if request.headers['authorization']=='Bearer valid' else httpx.Response(401)
        assert request.headers['authorization']=='Bearer valid'
        if request.method=='POST':
            import json
            payload=json.loads(request.content)
            assert payload['user_id']=='user-a'
            saved.append(payload['payload'])
            return httpx.Response(201)
        assert request.url.params['user_id']=='eq.user-a'
        return httpx.Response(200,json=[{'payload':saved[0]}] if saved else [])
    with TestClient(app) as client:
        original=app.state.http
        app.state.http=httpx.AsyncClient(transport=httpx.MockTransport(handler))
        assert client.get('/suggestions').status_code in (401,403)
        assert client.get('/suggestions',headers={'Authorization':'Bearer bad'}).status_code==401
        headers={'Authorization':'Bearer valid'}
        assert client.get('/suggestions',headers=headers).status_code==409
        assert client.put('/history',headers=headers,json=history(5).model_dump(mode='json')).status_code==200
        response=client.get('/suggestions',headers=headers)
        assert response.status_code==200
        assert response.json()['predictions'][0]['method']=='ridge'
        app.state.http=original

def test_recent_volume_limits_primary_muscle():
    h=history(5)
    latest=h.workouts[-1]
    latest.started_at=NOW-timedelta(minutes=30)
    latest.finished_at=NOW
    for s in latest.exercises[0].sets:
        s.completed_at=NOW-timedelta(minutes=1)
        s.rir=0
    result=suggest(h,NOW)
    assert result['recovery']['chest']['status']=='limited'
    assert result['plan'].exercises==[]

def test_assistance_and_timed_semantics():
    h=history(5)
    h.exercises[0].kind='assisted'
    result=suggest(h,NOW)
    result['plan'].exercises[0].kg=40
    with pytest.raises(ValueError): validate_plan(result['plan'],h,result['recovery'])
    h.exercises[0].kind='timed'
    for w in h.workouts:
        for s in w.exercises[0].sets: s.seconds=45
    result=suggest(h,NOW)
    item=result['plan'].exercises[0]
    assert item.seconds==45 and item.kg is None
    validate_plan(result['plan'],h,result['recovery'])


def test_history_rejects_unknown_exercise_and_invalid_chronology():
    obj=history(1).model_dump(mode='json')
    obj['workouts'][0]['exercises'][0]['exercise_id']=str(uuid4())
    with pytest.raises(ValidationError): History.model_validate(obj)
    obj=history(1).model_dump(mode='json')
    obj['workouts'][0]['finished_at']='2000-01-01T00:00:00Z'
    with pytest.raises(ValidationError): History.model_validate(obj)


def test_real_timed_sets_with_zero_reps_train_duration_model():
    h = history(5)
    h.exercises[0].kind = 'timed'
    for i, w in enumerate(h.workouts):
        for s in w.exercises[0].sets:
            s.reps = 0
            s.kg = None
            s.seconds = 30 + i * 5
    result = suggest(h, NOW)
    prediction = result['predictions'][0]
    assert prediction['method'] == 'ridge'
    assert prediction['metric'] == 'seconds'
    assert prediction['samples'] == 15
    assert prediction['holdout_samples'] == 3
    assert 40 <= prediction['predicted_seconds'] <= 60
    assert result['plan'].exercises[0].seconds == prediction['predicted_seconds']
    assert result['plan'].exercises[0].kg is None
    validate_plan(result['plan'], h, result['recovery'])


def test_sparse_timed_history_uses_last_duration():
    h = history(1)
    h.exercises[0].kind = 'timed'
    for s in h.workouts[0].exercises[0].sets:
        s.reps = 0
        s.seconds = 45
    result = suggest(h, NOW)
    assert result['predictions'][0]['method'] == 'last_session'
    assert result['plan'].exercises[0].seconds == 45


def test_holdout_contains_whole_latest_training_date():
    h = history(4)
    h.workouts[-1].exercises[0].sets += [
        h.workouts[-1].exercises[0].sets[-1].model_copy() for _ in range(4)
    ]
    prediction = suggest(h, NOW)['predictions'][0]
    assert prediction['holdout_samples'] == 7


@pytest.mark.parametrize('failure', ['timeout', 'upstream', 'expired'])
def test_auth_failures_return_recoverable_status(monkeypatch, failure):
    monkeypatch.setenv('SUPABASE_URL', 'https://supabase.test')
    monkeypatch.setenv('SUPABASE_ANON_KEY', 'anon')
    def handler(request):
        if failure == 'timeout':
            raise httpx.ReadTimeout('No response', request=request)
        return httpx.Response(500 if failure == 'upstream' else 401)
    with TestClient(app) as client:
        original = app.state.http
        app.state.http = httpx.AsyncClient(transport=httpx.MockTransport(handler))
        response = client.get('/suggestions', headers={'Authorization': 'Bearer token'})
        assert response.status_code == (401 if failure == 'expired' else 503)
        assert 'token' not in response.text
        app.state.http = original


def test_secondary_muscle_restriction_blocks_standard_and_ai_plan():
    from trainer.schemas import CheckIn
    h = history(5)
    previous = suggest(h, NOW)['plan']
    h.check_ins.append(CheckIn(muscle='triceps', date=NOW, soreness=0, readiness=4, restricted=True))
    result = suggest(h, NOW)
    assert not result['plan'].exercises
    with pytest.raises(ValueError, match='restricted'):
        validate_plan(previous, h, result['recovery'])


def test_generative_endpoint_is_removed():
    with TestClient(app) as client:
        assert client.post('/suggestions/ai').status_code == 404
        assert '/suggestions/ai' not in client.get('/openapi.json').json()['paths']
