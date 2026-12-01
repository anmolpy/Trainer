"""Per-user ridge regression; recovery is a transparent heuristic, not a diagnosis."""
from datetime import datetime, timezone
import math
import numpy as np
from sklearn.linear_model import Ridge
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import StandardScaler
from .schemas import History, Plan, PlannedExercise


def recovery(history: History, now: datetime) -> dict:
    result = {}
    catalog = {e.id: e for e in history.exercises}
    for muscle in sorted({m for e in history.exercises for m in e.primary + e.secondary}):
        exposure, count = 0., 0
        for w in history.workouts:
            if w.finished_at > now:
                continue
            for item in w.exercises:
                exercise = catalog[item.exercise_id]
                weight = 1. if muscle in exercise.primary else .5 if muscle in exercise.secondary else 0.
                for s in item.sets:
                    if s.warmup or s.completed_at > now or not weight:
                        continue
                    hours = (now - s.completed_at).total_seconds() / 3600
                    exposure += weight * math.exp(-hours / 36) * (1.25 if s.rir == 0 else 1.)
                    count += 1
        checks = [c for c in history.check_ins if c.muscle == muscle and 0 <= (now-c.date).total_seconds() <= 86400]
        check = max(checks, key=lambda c: c.date) if checks else None
        blocked = bool(check and (check.restricted or check.soreness >= 3 or check.readiness <= 2))
        result[muscle] = {'exposure': round(exposure, 3), 'status': 'limited' if blocked or exposure >= 3 else 'ready' if count or check else 'unknown', 'restricted': blocked}
    return result


def observations(history, exercise_id, now):
    rows = []
    exercise = next(e for e in history.exercises if e.id == exercise_id)
    for workout in sorted(history.workouts, key=lambda w: w.started_at):
        if workout.finished_at > now:
            continue
        for item in workout.exercises:
            if item.exercise_id != exercise_id:
                continue
            for index, s in enumerate(item.sets):
                if not s.warmup and (
                    (s.seconds or 0) > 0 if exercise.kind == 'timed' else s.reps > 0
                ) and s.completed_at <= now:
                    rows.append((s.completed_at, index, s))
    rows.sort(key=lambda row: row[0])
    return rows


def predict(history, exercise, now):
    rows = observations(history, exercise.id, now)
    timed = exercise.kind == 'timed'
    metric = 'seconds' if timed else 'reps'
    def value(record):
        return record.seconds if timed else record.reps
    def result(method, estimate, kg, mae=None, holdout=0):
        return {'exercise_id': str(exercise.id), 'method': method, 'samples': len(rows),
                'metric': metric, 'predicted_reps': 8 if timed else int(estimate),
                'predicted_seconds': int(estimate) if timed else None,
                'kg': None if timed else kg, 'mae': mae, 'holdout_samples': holdout}
    if not rows:
        return result('starter', 30 if timed else 8, None)
    last = rows[-1][2]
    dates = sorted({date.date() for date, _, _ in rows})
    upper = 600 if timed else 30
    if len(rows) < 8 or len(dates) < 3:
        return result('last_session', min(upper, value(last)), last.kg)
    origin = rows[0][0]
    def features(date, index, kg):
        return [(date-origin).total_seconds()/86400, index, 0 if timed else kg or 0]
    x = np.array([features(d, i, record.kg) for d, i, record in rows])
    y = np.array([value(record) for _, _, record in rows])
    # Hold out the latest entire training date: no sets from the evaluated
    # workout appear in training. Refit all observations only after evaluation.
    train = np.array([d.date() < dates[-1] for d, _, _ in rows])
    model = make_pipeline(StandardScaler(), Ridge(alpha=10))
    model.fit(x[train], y[train])
    mae = float(np.abs(model.predict(x[~train])-y[~train]).mean())
    model.fit(x, y)
    from datetime import timedelta
    target_date = min(now, rows[-1][0] + timedelta(days=7))
    prediction = float(model.predict([features(target_date, 0, last.kg)])[0])
    change = 10 if timed else 2
    prediction = max(1, min(upper, value(last) + change, max(value(last) - change, prediction)))
    return result('ridge', round(prediction), last.kg, round(mae, 2), int((~train).sum()))


def suggest(history: History, now=None):
    now = now or datetime.now(timezone.utc)
    readiness = recovery(history, now)
    eligible = [e for e in history.exercises if e.equipment in history.equipment
                and not any(readiness[m]['status'] == 'limited' for m in e.primary)
                and not any(readiness[m]['restricted'] for m in e.primary + e.secondary)]
    eligible.sort(key=lambda e: (sum(readiness[m]['exposure'] for m in e.primary), e.name))
    predictions = [predict(history, e, now) for e in eligible]
    items = []
    used = set()
    for exercise, prediction in zip(eligible, predictions):
        if set(exercise.primary) <= used:
            continue
        seconds = prediction['predicted_seconds']
        items.append(PlannedExercise(exercise_id=exercise.id, sets=2 if any(readiness[m]['status']=='unknown' for m in exercise.primary) else 3, reps=prediction['predicted_reps'], kg=prediction['kg'] if exercise.kind != 'timed' else None, seconds=seconds if exercise.kind=='timed' else None, reason=f"{prediction['method']}: {prediction['samples']} completed working sets. Recovery is an estimate; adjust to how you feel."))
        used.update(exercise.primary)
        if len(items) == 5:
            break
    return {'plan': Plan(name='Suggested next workout', explanation='Based on your completed sets, available equipment and recent muscle exposure. Unknown recovery uses a lighter starting volume.', exercises=items), 'predictions': predictions, 'recovery': readiness}


def validate_plan(plan: Plan, history: History, readiness: dict) -> Plan:
    catalog = {e.id: e for e in history.exercises}
    if len({e.exercise_id for e in plan.exercises}) != len(plan.exercises):
        raise ValueError('Duplicate planned exercise')
    for item in plan.exercises:
        exercise = catalog.get(item.exercise_id)
        if not exercise or exercise.equipment not in history.equipment:
            raise ValueError('Plan uses an unavailable exercise')
        if any(readiness[m]['restricted'] for m in exercise.primary + exercise.secondary):
            raise ValueError('Plan uses a muscle restricted by a recent check-in')
        if any(readiness[m]['status']=='limited' for m in exercise.primary):
            raise ValueError('Plan loads a muscle marked limited')
        if any(readiness[m]['status']=='unknown' for m in exercise.primary) and item.sets > 2:
            raise ValueError('Unknown recovery allows at most two sets')
        if exercise.kind == 'timed' and (item.seconds is None or item.kg is not None):
            raise ValueError('Timed exercises require seconds and no load')
        if exercise.kind != 'timed' and item.seconds is not None:
            raise ValueError('Only timed exercises use seconds')
        rows = observations(history, exercise.id, datetime.now(timezone.utc))
        if item.kg is not None:
            if not rows or rows[-1][2].kg is None:
                raise ValueError('Load needs a previous recorded baseline')
            baseline = rows[-1][2].kg
            if exercise.kind == 'assisted':
                if item.kg < baseline:
                    raise ValueError('Plan may not reduce assistance')
            elif item.kg > baseline * 1.1:
                raise ValueError('Plan load increase exceeds ten percent')
    return plan
