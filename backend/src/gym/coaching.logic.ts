import { addDays } from '../common/dates';

/**
 * The BRD's coaching rules, as pure functions so they can be tested against fixed data.
 * Thresholds are the BRD defaults; they become per-gym settings later (open question Q-?).
 */
export const RULES = {
  onTrackPercent: 70,
  atRiskPercent: 40,
  awayDays: 3,
  atRiskAwayDays: 5,
  seenWithinDays: 2,
  remindedWithinDays: 3,
  feeDueSoonDays: 7,
  idealBmi: 21.5,
  healthyBmi: [18.5, 22.9] as const,
  scoreWeights: { plansReady: 35, awayReminded: 25, workoutsDone: 25, mealsHad: 15 },
};

export type ClientStatus = 'getting_started' | 'on_track' | 'needs_attention' | 'at_risk' | 'away';

export interface ClientStats {
  joinedOn: string;
  workoutsPlanned: number;
  workoutsDone: number;
  mealsPlanned: number;
  mealsHad: number;
  /** Latest day a workout was marked done, ever. */
  lastWorkoutDone: string | null;
  /** Latest day anything (workout or meal) was marked positively. */
  lastSeen: string | null;
}

const daysBetween = (from: string, to: string) =>
  Math.round((Date.parse(`${to}T00:00:00Z`) - Date.parse(`${from}T00:00:00Z`)) / 86_400_000);

export const percent = (done: number, planned: number) => (planned > 0 ? Math.round((done / planned) * 100) : null);

/** Days since a workout was done; a member who never has is counted from their join date. */
export function daysAway(stats: Pick<ClientStats, 'joinedOn' | 'lastWorkoutDone'>, today: string) {
  return Math.max(0, daysBetween(stats.lastWorkoutDone ?? stats.joinedOn, today));
}

/**
 * Order of checks: nothing happened yet -> at risk -> away -> on track -> needs attention.
 * "On track" needs every category that has a plan to reach 70%, and at least one category planned.
 */
export function clientStatus(stats: ClientStats, today: string): ClientStatus {
  const nothing = stats.workoutsPlanned + stats.mealsPlanned + stats.workoutsDone + stats.mealsHad === 0;
  if (nothing) return 'getting_started';
  const away = daysAway(stats, today);
  const workoutPct = percent(stats.workoutsDone, stats.workoutsPlanned);
  const mealPct = percent(stats.mealsHad, stats.mealsPlanned);
  if (
    away >= RULES.atRiskAwayDays ||
    (workoutPct !== null && workoutPct < RULES.atRiskPercent) ||
    (stats.workoutsPlanned > 0 && stats.workoutsDone === 0)
  ) {
    return 'at_risk';
  }
  if (away >= RULES.awayDays) return 'away';
  const seen = stats.lastSeen !== null && daysBetween(stats.lastSeen, today) <= RULES.seenWithinDays;
  const pcts = [workoutPct, mealPct].filter((p): p is number => p !== null);
  if (pcts.length > 0 && pcts.every((p) => p >= RULES.onTrackPercent) && seen) return 'on_track';
  return 'needs_attention';
}

export interface TrainerInputs {
  clients: number;
  /** Clients with meals and a workout planned for each of today and the next two days. */
  clientsPlanned3Days: number;
  awayClients: number;
  awayClientsReminded: number;
  workoutsPlanned: number;
  workoutsDone: number;
  mealsPlanned: number;
  mealsHad: number;
}

export interface TrainerScore {
  score: number | null;
  components: { plansReady: number; awayReminded: number; workoutsDone: number; mealsHad: number };
}

/**
 * Follow-up score, 0 to 100: plans ready 35% + away clients reminded 25% + workouts done 25% + meals had 15%.
 * A trainer with no clients has no score. "Nobody is away" counts as fully reminded; a category with
 * nothing planned counts as 0, because not planning is exactly what the score is meant to expose.
 */
export function trainerScore(input: TrainerInputs): TrainerScore {
  const w = RULES.scoreWeights;
  const ratio = (n: number, d: number, whenEmpty: number) => (d > 0 ? n / d : whenEmpty);
  const components = {
    plansReady: Math.round(ratio(input.clientsPlanned3Days, input.clients, 0) * 100),
    awayReminded: Math.round(ratio(input.awayClientsReminded, input.awayClients, 1) * 100),
    workoutsDone: Math.round(ratio(input.workoutsDone, input.workoutsPlanned, 0) * 100),
    mealsHad: Math.round(ratio(input.mealsHad, input.mealsPlanned, 0) * 100),
  };
  if (input.clients === 0) return { score: null, components };
  const score = Math.round(
    (components.plansReady * w.plansReady +
      components.awayReminded * w.awayReminded +
      components.workoutsDone * w.workoutsDone +
      components.mealsHad * w.mealsHad) /
      100,
  );
  return { score, components };
}

export type FeeState = 'paid' | 'due_soon' | 'overdue';

export function feeState(paidUntil: string | null, today: string): FeeState {
  if (!paidUntil || paidUntil < today) return 'overdue';
  return paidUntil <= addDays(today, RULES.feeDueSoonDays) ? 'due_soon' : 'paid';
}

/** BMI, the ideal weight (the trainer's figure, else the weight at BMI 21.5) and the healthy weight range. */
export function body(heightCm: number | null, weightKg: number | null, idealKg: number | null) {
  if (!heightCm) return { bmi: null, idealWeightKg: idealKg, healthyRangeKg: null };
  const m = heightCm / 100;
  const [lo, hi] = RULES.healthyBmi;
  return {
    bmi: weightKg ? Math.round((weightKg / (m * m)) * 10) / 10 : null,
    idealWeightKg: idealKg ?? Math.round(RULES.idealBmi * m * m * 10) / 10,
    healthyRangeKg: [Math.round(lo * m * m * 10) / 10, Math.round(hi * m * m * 10) / 10] as [number, number],
  };
}

export type MembershipStatus = 'paid' | 'overdue' | 'due_soon' | 'not_set';
export interface Membership {
  status: MembershipStatus;
  /** The wording the owner console shows: 'Paid till 16 Jan', 'Overdue 15d', 'Due in 1d', 'Due today' or 'Not set'. */
  label: string;
  paidUntil: string | null;
  /** Days from today to the paid-through date; negative when it has passed. null when no date is set. */
  daysToDue: number | null;
}

const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
/** '2027-01-16' becomes '16 Jan'. */
export const shortDate = (date: string) => `${Number(date.slice(8, 10))} ${MONTHS[Number(date.slice(5, 7)) - 1]}`;
export const monthLabel = (month: string) => MONTHS[Number(month.slice(5, 7)) - 1];

/**
 * The membership badge on the Members page. Unlike feeState, a member with no paid-through date at all is
 * 'not_set' rather than 'overdue': nobody has recorded a payment or a date yet.
 */
export function membership(paidUntil: string | null, today: string): Membership {
  if (!paidUntil) return { status: 'not_set', label: 'Not set', paidUntil: null, daysToDue: null };
  const daysToDue = daysBetween(today, paidUntil);
  if (daysToDue < 0) return { status: 'overdue', label: `Overdue ${-daysToDue}d`, paidUntil, daysToDue };
  if (daysToDue === 0) return { status: 'due_soon', label: 'Due today', paidUntil, daysToDue };
  if (daysToDue <= RULES.feeDueSoonDays) return { status: 'due_soon', label: `Due in ${daysToDue}d`, paidUntil, daysToDue };
  return { status: 'paid', label: `Paid till ${shortDate(paidUntil)}`, paidUntil, daysToDue };
}

/** The coaching statuses the console shows. 'away' (3 to 4 days without a workout) is folded into 'Needs attention'. */
export const COACHING_LABELS: Record<ClientStatus, 'On track' | 'Needs attention' | 'At risk' | 'Getting started'> = {
  on_track: 'On track',
  needs_attention: 'Needs attention',
  away: 'Needs attention',
  at_risk: 'At risk',
  getting_started: 'Getting started',
};

/** Whole days between two calendar dates, exported for the services. */
export const daysApart = daysBetween;

/** Share of the way from the start weight to the target (0 to 100), and how far is left. null without a start, a target or a current weight. */
export function targetProgress(startKg: number | null, currentKg: number | null, targetKg: number | null) {
  if (startKg === null || currentKg === null || targetKg === null) return null;
  const remainingKg = Math.round(Math.abs(targetKg - currentKg) * 10) / 10;
  const gap = targetKg - startKg;
  const changeKg = Math.round((currentKg - startKg) * 10) / 10;
  const percent = Math.abs(gap) < 0.1 ? 100 : Math.max(0, Math.min(100, Math.round(((currentKg - startKg) / gap) * 100)));
  return { percent, remainingKg, changeKg, direction: changeKg <= 0 ? ('lost' as const) : ('gained' as const) };
}

/** Longest and current run of consecutive days with something done. `done` is a set of 'YYYY-MM-DD'. */
export function streaks(done: Set<string>, from: string, to: string) {
  let best = 0;
  let run = 0;
  for (let d = from; d <= to; d = addDays(d, 1)) {
    run = done.has(d) ? run + 1 : 0;
    if (run > best) best = run;
  }
  // The current streak survives until the day is over: if today is not done yet, count back from yesterday.
  let current = 0;
  let d = done.has(to) ? to : addDays(to, -1);
  while (done.has(d)) {
    current++;
    d = addDays(d, -1);
  }
  return { best, current };
}
