import { body, clientStatus, feeState, trainerScore, type ClientStats } from './coaching.logic';

const today = '2026-12-18';
const base: ClientStats = {
  joinedOn: '2026-11-01', workoutsPlanned: 7, workoutsDone: 6, mealsPlanned: 35, mealsHad: 30,
  lastWorkoutDone: '2026-12-17', lastSeen: '2026-12-17',
};

describe('client status', () => {
  it('is on track at 70% or more and seen recently', () => expect(clientStatus(base, today)).toBe('on_track'));
  it('is getting started when nothing is planned or done', () =>
    expect(clientStatus({ ...base, workoutsPlanned: 0, workoutsDone: 0, mealsPlanned: 0, mealsHad: 0 }, today)).toBe('getting_started'));
  it('is away after 3 days without a workout', () =>
    expect(clientStatus({ ...base, lastWorkoutDone: '2026-12-15', lastSeen: '2026-12-15' }, today)).toBe('away'));
  it('is at risk after 5 days away', () =>
    expect(clientStatus({ ...base, lastWorkoutDone: '2026-12-13' }, today)).toBe('at_risk'));
  it('is at risk under 40% of workouts', () =>
    expect(clientStatus({ ...base, workoutsDone: 2 }, today)).toBe('at_risk'));
  it('is at risk with workouts planned and none done', () =>
    expect(clientStatus({ ...base, workoutsDone: 0, lastWorkoutDone: null }, today)).toBe('at_risk'));
  it('needs attention between 40% and 70%', () =>
    expect(clientStatus({ ...base, workoutsDone: 4 }, today)).toBe('needs_attention'));
  it('needs attention when not seen in 2 days even with good numbers', () =>
    expect(clientStatus({ ...base, lastSeen: '2026-12-15', lastWorkoutDone: '2026-12-16' }, today)).toBe('needs_attention'));
});

describe('trainer score', () => {
  it('weights 35/25/25/15', () => {
    const r = trainerScore({ clients: 10, clientsPlanned3Days: 10, awayClients: 4, awayClientsReminded: 2, workoutsPlanned: 100, workoutsDone: 80, mealsPlanned: 100, mealsHad: 60 });
    expect(r.components).toEqual({ plansReady: 100, awayReminded: 50, workoutsDone: 80, mealsHad: 60 });
    expect(r.score).toBe(Math.round(35 + 12.5 + 20 + 9));
  });
  it('has no score without clients', () =>
    expect(trainerScore({ clients: 0, clientsPlanned3Days: 0, awayClients: 0, awayClientsReminded: 0, workoutsPlanned: 0, workoutsDone: 0, mealsPlanned: 0, mealsHad: 0 }).score).toBeNull());
  it('counts nobody away as fully reminded', () =>
    expect(trainerScore({ clients: 1, clientsPlanned3Days: 1, awayClients: 0, awayClientsReminded: 0, workoutsPlanned: 1, workoutsDone: 1, mealsPlanned: 1, mealsHad: 1 }).score).toBe(100));
});

describe('fees and body', () => {
  it('classifies fees', () => {
    expect(feeState(null, today)).toBe('overdue');
    expect(feeState('2026-12-17', today)).toBe('overdue');
    expect(feeState('2026-12-18', today)).toBe('due_soon');
    expect(feeState('2026-12-25', today)).toBe('due_soon');
    expect(feeState('2026-12-26', today)).toBe('paid');
  });
  it('computes BMI, ideal weight and healthy range', () => {
    const b = body(170, 80, null);
    expect(b.bmi).toBe(27.7);
    expect(b.idealWeightKg).toBe(62.1);
    expect(b.healthyRangeKg).toEqual([53.5, 66.2]);
    expect(body(170, 80, 65).idealWeightKg).toBe(65);
    expect(body(null, 80, null).bmi).toBeNull();
  });
});
