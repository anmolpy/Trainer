from datetime import datetime
from typing import Literal
from uuid import UUID
from pydantic import BaseModel, ConfigDict, Field, AwareDatetime, model_validator

Muscle = Literal['chest','shoulders','biceps','triceps','forearms','abs','obliques','traps','lats','lowerBack','glutes','quads','hamstrings','calves']

class Model(BaseModel):
    model_config = ConfigDict(extra='forbid', allow_inf_nan=False)

class Exercise(Model):
    id: UUID
    name: str = Field(min_length=1, max_length=200)
    equipment: str = Field(max_length=100)
    kind: Literal['weighted','bodyweight','assisted','timed']
    primary: list[Muscle] = Field(min_length=1, max_length=14)
    secondary: list[Muscle] = Field(default_factory=list, max_length=14)

class LoggedSet(Model):
    kg: float | None = Field(default=None, ge=0, le=10000)
    reps: int = Field(ge=0, le=10000)
    seconds: int | None = Field(default=None, ge=0, le=86400)
    rir: float | None = Field(default=None, ge=0, le=10)
    warmup: bool = False
    completed_at: AwareDatetime

class Activity(Model):
    exercise_id: UUID
    sets: list[LoggedSet] = Field(max_length=100)

class Workout(Model):
    id: UUID
    name: str = Field(min_length=1, max_length=200)
    started_at: AwareDatetime
    finished_at: AwareDatetime
    exercises: list[Activity] = Field(max_length=100)

    @model_validator(mode='after')
    def chronology(self):
        if self.finished_at < self.started_at:
            raise ValueError('Workout ends before it starts')
        for item in self.exercises:
            if any(not self.started_at <= s.completed_at <= self.finished_at for s in item.sets):
                raise ValueError('Set completion must be within its workout')
        return self

class CheckIn(Model):
    muscle: Muscle
    date: AwareDatetime
    soreness: int = Field(ge=0, le=4)
    readiness: int = Field(ge=1, le=5)
    restricted: bool = False

class History(Model):
    exercises: list[Exercise] = Field(max_length=500)
    workouts: list[Workout] = Field(max_length=5000)
    check_ins: list[CheckIn] = Field(default_factory=list, max_length=5000)
    equipment: list[str] = Field(max_length=50)

    @model_validator(mode='after')
    def references(self):
        ids = [e.id for e in self.exercises]
        if len(set(ids)) != len(ids) or len({w.id for w in self.workouts}) != len(self.workouts):
            raise ValueError('Duplicate exercise or workout IDs')
        if any(a.exercise_id not in ids for w in self.workouts for a in w.exercises):
            raise ValueError('Unknown exercise in workout')
        return self

class PlannedExercise(Model):
    exercise_id: UUID
    sets: int = Field(ge=1, le=5)
    reps: int = Field(ge=1, le=30)
    kg: float | None = Field(default=None, ge=0, le=10000)
    seconds: int | None = Field(default=None, ge=1, le=600)
    rest_seconds: int = Field(default=120, ge=30, le=600)
    reason: str = Field(min_length=1, max_length=1000)

class Plan(Model):
    name: str = Field(min_length=1, max_length=200)
    explanation: str = Field(min_length=1, max_length=2000)
    exercises: list[PlannedExercise] = Field(max_length=6)
