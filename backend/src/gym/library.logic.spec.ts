import { detailsToExercises, exercisesToDetails, guessCategory, mirrorOf, weekFromDays, weeksFromMeals, weeksOf } from './library.logic';
import { membership, streaks, targetProgress } from './coaching.logic';

describe('exercise sequences', () => {
  it('turns lines into name and prescription, and back', () => {
    const exercises = detailsToExercises('Squat | 4 × 10\nGoblet squat 4x10\nPlank 3x40 s\nStretch');
    expect(exercises).toEqual([
      { name: 'Squat', prescription: '4 × 10' },
      { name: 'Goblet squat', prescription: '4x10' },
      { name: 'Plank', prescription: '3x40 s' },
      { name: 'Stretch', prescription: '' },
    ]);
    expect(exercisesToDetails(exercises.slice(0, 1))).toBe('Squat | 4 × 10');
  });
});

describe('weekly diet templates', () => {
  const meal = { slot: 1, description: 'Idli', calories: 300 };
  it('spreads a one-day template over the week for its own diet only', () => {
    const weeks = weeksFromMeals('veg', [meal]);
    expect(weeks.veg.sun).toEqual([meal]);
    expect(weeks.non_veg.mon).toEqual([]);
  });
  it('reads older templates as weeks, and keeps the weeks of newer ones', () => {
    expect(weeksOf({ weeks: null, dietType: 'non_veg', meals: [meal] }).non_veg.wed).toEqual([meal]);
    const own = weeksFromMeals('veg', []);
    expect(weeksOf({ weeks: own, dietType: 'veg', meals: [] })).toBe(own);
  });
  it('mirrors the first filled day into the older single-day fields', () => {
    const weeks = weeksFromMeals('veg', []);
    weeks.non_veg.tue = [meal];
    expect(mirrorOf(weeks)).toEqual({ dietType: 'non_veg', meals: [meal] });
    expect(mirrorOf(weeksFromMeals('veg', []))).toEqual({ dietType: 'veg', meals: [] });
  });
  it('fills a week by repeating the days given', () => {
    const week = weekFromDays([[meal], [{ ...meal, description: 'Dosa' }]]);
    expect(week.mon[0].description).toBe('Idli');
    expect(week.tue[0].description).toBe('Dosa');
    expect(week.wed[0].description).toBe('Idli');
  });
});

describe('facility categories', () => {
  it.each([['Treadmills', 'Cardio'], ['Kettlebells 8–24 kg', 'Functional'], ['Cable crossover', 'Machines'], ['Power racks', 'Strength'], ['Lockers and showers', 'Amenities']])('%s is %s', (name, category) =>
    expect(guessCategory(name)).toBe(category));
});

describe('membership state', () => {
  const today = '2026-12-18';
  it('says Paid till with the date', () => expect(membership('2027-01-16', today)).toMatchObject({ status: 'paid', label: 'Paid till 16 Jan', daysToDue: 29 }));
  it('is due soon within 7 days, with the days left', () => expect(membership('2026-12-19', today)).toMatchObject({ status: 'due_soon', label: 'Due in 1d' }));
  it('is due today on the paid-through day', () => expect(membership('2026-12-18', today)).toMatchObject({ status: 'due_soon', label: 'Due today', daysToDue: 0 }));
  it('is overdue after it, with the days late', () => expect(membership('2026-12-03', today)).toMatchObject({ status: 'overdue', label: 'Overdue 15d', daysToDue: -15 }));
  it('is not set without a date', () => expect(membership(null, today)).toMatchObject({ status: 'not_set', label: 'Not set', daysToDue: null }));
});

describe('progress towards the target', () => {
  it('measures the way from start to target', () => expect(targetProgress(92.4, 87.1, 80)).toEqual({ percent: 43, remainingKg: 7.1, changeKg: -5.3, direction: 'lost' }));
  it('works for gaining weight', () => expect(targetProgress(60, 62, 70)).toMatchObject({ percent: 20, direction: 'gained' }));
  it('is empty without a start, current weight or target', () => {
    expect(targetProgress(null, 80, 70)).toBeNull();
    expect(targetProgress(80, null, 70)).toBeNull();
    expect(targetProgress(80, 80, null)).toBeNull();
  });
  it('never goes past 100 or below 0', () => {
    expect(targetProgress(90, 70, 80)?.percent).toBe(100);
    expect(targetProgress(90, 95, 80)?.percent).toBe(0);
  });
});

describe('streaks', () => {
  it('finds the best run and the current one', () => {
    const done = new Set(['2026-12-01', '2026-12-02', '2026-12-03', '2026-12-05', '2026-12-17', '2026-12-18']);
    expect(streaks(done, '2026-12-01', '2026-12-18')).toEqual({ best: 3, current: 2 });
  });
  it('keeps the streak alive until today is over', () => {
    expect(streaks(new Set(['2026-12-16', '2026-12-17']), '2026-12-10', '2026-12-18')).toEqual({ best: 2, current: 2 });
    expect(streaks(new Set(['2026-12-10']), '2026-12-10', '2026-12-18')).toEqual({ best: 1, current: 0 });
  });
});
