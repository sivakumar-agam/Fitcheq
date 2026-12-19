import { WEEKDAYS, type DietType, type DietWeek, type DietWeeks, type FacilityCategory, type TemplateMeal, type WorkoutExercise } from '../db/schema';

/** The five meal slots of a day, with the wording and clock times the owner console shows. */
export const MEAL_SLOTS = [
  { slot: 1, label: 'Breakfast', time: '08:00' },
  { slot: 2, label: 'Mid-morning', time: '11:00' },
  { slot: 3, label: 'Lunch', time: '13:30' },
  { slot: 4, label: 'Evening snack', time: '17:00' },
  { slot: 5, label: 'Dinner', time: '20:30' },
] as const;

export const emptyWeek = (): DietWeek => ({ mon: [], tue: [], wed: [], thu: [], fri: [], sat: [], sun: [] });
export const emptyWeeks = (): DietWeeks => ({ veg: emptyWeek(), non_veg: emptyWeek() });

/** The same meals on every day of the week, for the variant given. */
export function weeksFromMeals(dietType: DietType, meals: TemplateMeal[]): DietWeeks {
  const weeks = emptyWeeks();
  for (const d of WEEKDAYS) weeks[dietType][d] = meals.map((m) => ({ ...m }));
  return weeks;
}

/** A week built from a list of day plans, repeated to fill Monday to Sunday. */
export function weekFromDays(days: TemplateMeal[][]): DietWeek {
  const week = emptyWeek();
  WEEKDAYS.forEach((d, i) => (week[d] = days[i % days.length].map((m) => ({ ...m }))));
  return week;
}

/** Template meals as the older single-day fields: the first variant and day that has any meals. */
export function mirrorOf(weeks: DietWeeks): { dietType: DietType; meals: TemplateMeal[] } {
  for (const dietType of ['veg', 'non_veg'] as const) {
    for (const d of WEEKDAYS) if (weeks[dietType][d].length) return { dietType, meals: weeks[dietType][d] };
  }
  return { dietType: 'veg', meals: [] };
}

/** The weekly view of any template, including ones written before weekly templates existed. */
export function weeksOf(template: { weeks: DietWeeks | null; dietType: DietType; meals: TemplateMeal[] }): DietWeeks {
  return template.weeks ?? weeksFromMeals(template.dietType, template.meals);
}

export const exercisesToDetails = (exercises: WorkoutExercise[]) => exercises.map((e) => `${e.name} | ${e.prescription}`).join('\n');

/** Splits older free-text workout details back into an exercise list: 'Squat | 4 × 10' or 'Squat 4x10'. */
export function detailsToExercises(details: string): WorkoutExercise[] {
  return details
    .split(/\r?\n/)
    .map((line) => line.trim())
    .filter(Boolean)
    .map((line) => {
      if (line.includes('|')) {
        const [name, ...rest] = line.split('|');
        return { name: name.trim(), prescription: rest.join('|').trim() };
      }
      const m = /^(.*?)\s+(\d+\s*[x×]\s*\d.*|\d+\s*(?:min|s|sec)\b.*|\d+\s*rounds?.*)$/i.exec(line);
      return m ? { name: m[1].trim(), prescription: m[2].trim() } : { name: line, prescription: '' };
    });
}

/** A best guess at the console's category for a facility that has none yet. */
export function guessCategory(name: string): FacilityCategory {
  const n = name.toLowerCase();
  if (/treadmill|bike|cycle|rower|rowing|elliptical|stair|cross.?trainer|cardio|walker/.test(n)) return 'Cardio';
  if (/kettlebell|battle rope|tyre|tire|trx|medicine ball|sled|functional|plyo|box jump/.test(n)) return 'Functional';
  if (/cable|press|machine|curl|extension|pulldown|pull-down|row|smith|crossover|fly|station/.test(n)) return 'Machines';
  if (/dumbbell|barbell|rack|bench|plate|weight|squat|deadlift|strength/.test(n)) return 'Strength';
  return 'Amenities';
}

export const STATE_LABELS = { in_service: 'In service', new: 'New', under_repair: 'Under repair' } as const;
export const legacyStatus = (state: 'in_service' | 'new' | 'under_repair'): 'working' | 'under_repair' => (state === 'under_repair' ? 'under_repair' : 'working');
