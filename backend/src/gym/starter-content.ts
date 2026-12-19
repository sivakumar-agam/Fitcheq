import type { Executor } from '../db/database';
import {
  dietTemplates, facilities, feePlans, gymPosts, gymProfile, WEEKDAYS, workoutLibrary, workoutWeekTemplates,
  type DietType, type DietWeeks, type FacilityCategory, type FacilityState, type WeekHours, type WorkoutExercise,
} from '../db/schema';
import { emptyWeek, exercisesToDetails, legacyStatus, mirrorOf, weekFromDays } from './library.logic';

const day = (open: string, close: string, second?: [string, string]) => ({
  closed: false,
  sessions: second ? [{ open, close }, { open: second[0], close: second[1] }] : [{ open, close }],
});
const HOURS: WeekHours = {
  mon: day('06:00', '10:00', ['17:00', '21:00']), tue: day('06:00', '10:00', ['17:00', '21:00']), wed: day('06:00', '10:00', ['17:00', '21:00']),
  thu: day('06:00', '10:00', ['17:00', '21:00']), fri: day('06:00', '10:00', ['17:00', '21:00']), sat: day('06:00', '11:00'), sun: { closed: true, sessions: [] },
};

const meal = (slot: number, description: string, calories: number, proteinG: number) => ({ slot, description, calories, proteinG });
/** A meal with calories but no protein figure, as the weekly Muscle gain template has it. */
const light = (slot: number, description: string, calories: number) => ({ slot, description, calories });

const ex = (name: string, prescription: string): WorkoutExercise => ({ name, prescription });
type Starter = { name: string; goal: string; minutes: number; exercises: WorkoutExercise[] };
/** The workout library a new gym starts with. */
export const STARTER_WORKOUTS: Starter[] = [
  { name: 'Full body A', goal: 'Strength', minutes: 50, exercises: [ex('Goblet squat', '4 × 10'), ex('Dumbbell bench press', '4 × 10'), ex('Seated row', '3 × 12'), ex('Romanian deadlift', '3 × 10'), ex('Plank', '3 × 40 s')] },
  { name: 'HIIT 30 + core', goal: 'Fat loss', minutes: 30, exercises: [ex('Air bike sprints', '10 × 20 s'), ex('Kettlebell swings', '4 × 15'), ex('Burpees', '3 × 10'), ex('Dead bug', '3 × 12 each side')] },
  { name: 'Legs', goal: 'Muscle gain', minutes: 60, exercises: [ex('Back squat', '5 × 5'), ex('Bulgarian split squat', '3 × 8 each leg'), ex('Leg extension', '3 × 12'), ex('Calf raise', '4 × 15')] },
  { name: 'Lower body + incline walk', goal: 'Fat loss', minutes: 55, exercises: [ex('Leg press', '4 × 12'), ex('Walking lunges', '3 × 12 each leg'), ex('Leg curl', '3 × 12'), ex('Incline walk', '20 min at 10%')] },
  { name: 'Mobility and recovery', goal: 'Recovery', minutes: 30, exercises: [ex('Mobility flow', '15 min'), ex('Foam rolling', '10 min'), ex('Easy cycling', '10 min')] },
  { name: 'Pull', goal: 'Muscle gain', minutes: 60, exercises: [ex('Deadlift', '5 × 5'), ex('Lat pulldown', '4 × 10'), ex('Chest-supported row', '4 × 10'), ex('Hammer curl', '3 × 12')] },
  { name: 'Push', goal: 'Muscle gain', minutes: 60, exercises: [ex('Bench press', '5 × 5'), ex('Shoulder press', '4 × 8'), ex('Cable fly', '3 × 12'), ex('Assisted dips', '3 × 8')] },
];

/** Week templates, by the names of the workouts they use: Monday to Sunday, null for a rest day. */
export const STARTER_WEEKS: { name: string; days: (string | null)[] }[] = [
  { name: 'Fat loss week', days: ['Full body A', 'HIIT 30 + core', 'Lower body + incline walk', 'Mobility and recovery', 'HIIT 30 + core', 'Full body A', null] },
  { name: 'Muscle gain split', days: ['Push', 'Pull', 'Legs', 'Mobility and recovery', 'Push', 'Pull', null] },
];

/** Guesses for a gym's older, free-text workouts: the training focus and a duration by name. */
export function focusFor(name: string): { goal: string; minutes: number } {
  const n = name.toLowerCase();
  if (/mobility|recovery|stretch/.test(n)) return { goal: 'Recovery', minutes: 30 };
  if (/hiit|cardio|fat|incline|conditioning/.test(n)) return { goal: 'Fat loss', minutes: 40 };
  if (/push|pull|leg|chest|back|shoulder|arm|split/.test(n)) return { goal: 'Muscle gain', minutes: 60 };
  return { goal: 'Strength', minutes: 50 };
}

/** Equipment and amenities, with the category, how many there are, their state and a note for members. */
export const STARTER_FACILITIES: { name: string; category: FacilityCategory; quantity: number; state: FacilityState; notes: string | null }[] = [
  { name: 'Lockers and showers', category: 'Amenities', quantity: 1, state: 'in_service', notes: 'Bring your own lock' },
  { name: 'Air bikes', category: 'Cardio', quantity: 3, state: 'new', notes: 'Ask a trainer for an intro' },
  { name: 'Spin bikes', category: 'Cardio', quantity: 10, state: 'in_service', notes: null },
  { name: 'Treadmills', category: 'Cardio', quantity: 6, state: 'in_service', notes: 'Incline up to 15%' },
  { name: 'Kettlebells 8–24 kg', category: 'Functional', quantity: 16, state: 'in_service', notes: null },
  { name: 'Cable crossover', category: 'Machines', quantity: 1, state: 'under_repair', notes: 'Left cable being replaced' },
  { name: 'Leg press', category: 'Machines', quantity: 2, state: 'in_service', notes: null },
  { name: 'Dumbbells 2.5–40 kg', category: 'Strength', quantity: 1, state: 'in_service', notes: 'Full rack' },
  { name: 'Power racks', category: 'Strength', quantity: 3, state: 'in_service', notes: 'With safety arms' },
];

type DayMeals = { slot: number; description: string; calories?: number; proteinG?: number }[];
const vegDays: DayMeals[] = [
  [meal(1, 'Vegetable poha with peanuts and a glass of milk', 380, 14), meal(2, 'Fruit and a handful of nuts', 180, 5), meal(3, '2 rotis, dal, mixed vegetable sabzi, curd and salad', 560, 24), meal(4, 'Roasted chana and buttermilk', 200, 10), meal(5, 'Paneer bhurji with 1 roti and cucumber salad', 480, 26)],
  [meal(1, 'Idli x3 with sambar', 330, 11), meal(2, 'Papaya bowl and green tea', 110, 2), meal(3, 'Curd rice, beans poriyal and chickpea sundal', 520, 20), meal(4, 'Sprouts chaat', 170, 9), meal(5, 'Vegetable khichdi with curd', 430, 16)],
  [meal(1, 'Oats upma with vegetables', 300, 10), meal(2, 'Banana and almonds', 190, 5), meal(3, '2 phulka, chana masala and salad', 520, 21), meal(4, 'Peanut chikki (small) and tea', 150, 4), meal(5, 'Moong dal soup, 1 phulka and sauteed vegetables', 340, 17)],
];
const nonVegDays: DayMeals[] = [
  [meal(1, '3-egg omelette, 2 slices whole wheat toast and a banana', 420, 24), meal(2, 'Curd with fruit', 160, 7), meal(3, 'Grilled chicken, 1 cup rice, dal and salad', 620, 42), meal(4, 'Boiled eggs (2) and green tea', 170, 13), meal(5, 'Fish or chicken curry with 2 rotis and vegetables', 560, 38)],
  [meal(1, 'Ragi dosa x2 with egg bhurji', 400, 22), meal(2, 'Buttermilk and a handful of nuts', 150, 5), meal(3, 'Chicken biryani (small) with raita', 640, 36), meal(4, 'Whey, 1 scoop in water', 120, 24), meal(5, 'Grilled fish, 2 phulka and sauteed beans', 480, 40)],
];
const gainDays: DayMeals[] = [
  [light(1, 'Ragi dosa ×2, sambar', 340), light(2, 'Greek yogurt 150 g', 140), light(3, 'Millet pongal, sambar, beans poriyal', 480), light(4, 'Chickpea sundal', 180), light(5, 'Tofu stir-fry, quinoa', 420)],
  [light(1, 'Idli ×3, sambar', 330), light(2, 'Roasted chana 30 g, green tea', 130), light(3, 'Soya pulao, raita', 500), light(4, 'Fruit bowl', 120), light(5, 'Ragi mudde, keerai kootu', 380)],
  [light(1, 'Oats upma with vegetables', 300), light(2, 'Papaya bowl', 110), light(3, '2 phulka, chana masala, salad', 520), light(4, 'Peanut chikki (small), tea', 150), light(5, 'Vegetable khichdi, curd', 410)],
  [light(1, 'Paneer bhurji 80 g, 1 phulka', 380), light(2, 'Coconut water, 10 almonds', 130), light(3, 'Curd rice, poriyal, sundal', 470), light(4, 'Corn chaat', 160), light(5, '2 phulka, paneer bhurji, salad', 450)],
  [light(1, 'Besan chilla ×2, curd', 320), light(2, 'Whey, 1 scoop in water', 120), light(3, 'Veg biryani (small), raita', 540), light(4, 'Buttermilk, 2 khakhra', 140), light(5, 'Moong dal soup, 1 phulka', 340)],
];

/** The weekly diet templates a new gym starts with. */
export function starterDietPlans(): { name: string; dietType: DietType; weeks: DietWeeks }[] {
  const both = (veg: DayMeals[] | null, nonVeg: DayMeals[] | null): DietWeeks => ({
    veg: veg ? weekFromDays(veg) : emptyWeek(), non_veg: nonVeg ? weekFromDays(nonVeg) : emptyWeek(),
  });
  const muscle = emptyWeek();
  gainDays.forEach((d, i) => (muscle[WEEKDAYS[i]] = d));
  return [
    { name: 'Balanced vegetarian 1800', dietType: 'veg', weeks: both(vegDays, null) },
    { name: 'Balanced non-veg 2000', dietType: 'non_veg', weeks: both(null, nonVegDays) },
    { name: 'Muscle gain', dietType: 'veg', weeks: { veg: muscle, non_veg: emptyWeek() } },
  ];
}

/**
 * What every new gym starts with, so nothing is empty on day one. Everything here is an ordinary editable
 * row: the owner can change or delete any of it. Prices and diets are general examples, not advice.
 */
export async function seedStarterContent(tx: Executor, tenantId: string, gymName: string) {
  await tx.insert(feePlans).values([
    { tenantId, name: 'Monthly', months: 1, pricePaise: 150_000 },
    { tenantId, name: 'Quarterly', months: 3, pricePaise: 400_000 },
    { tenantId, name: 'Half-yearly', months: 6, pricePaise: 720_000 },
    { tenantId, name: 'Yearly', months: 12, pricePaise: 1_200_000 },
  ]);
  const library = await tx
    .insert(workoutLibrary)
    .values(STARTER_WORKOUTS.map((w) => ({ tenantId, name: w.name, goal: w.goal, minutes: w.minutes, exercises: w.exercises, details: exercisesToDetails(w.exercises) })))
    .returning({ id: workoutLibrary.id, name: workoutLibrary.name });
  await tx.insert(workoutWeekTemplates).values(
    STARTER_WEEKS.map((w) => ({ tenantId, name: w.name, days: w.days.map((n) => (n ? (library.find((l) => l.name === n)?.id ?? null) : null)) })),
  );
  await tx.insert(dietTemplates).values(starterDietPlans().map((p) => ({ tenantId, name: p.name, weeks: p.weeks, ...mirrorOf(p.weeks) })));
  await tx.insert(facilities).values(
    STARTER_FACILITIES.map((f) => ({ tenantId, name: f.name, category: f.category, quantity: f.quantity, state: f.state, status: legacyStatus(f.state), notes: f.notes })),
  );
  await tx.insert(gymProfile).values({ tenantId, about: 'Strength floor, cardio, functional zone and personal training.', hours: HOURS });
  await tx.insert(gymPosts).values({
    tenantId, kind: 'message', title: `Welcome to ${gymName}`,
    body: 'Your trainer will plan your meals and workouts here. Tick them off each day, log your weight now and then, and ask us anything at the front desk.',
  });
}
