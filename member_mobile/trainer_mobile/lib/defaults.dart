import 'package:material_ui/material_ui.dart';

/// Default content shown where the server has nothing yet, so no section is
/// ever blank. It is general guidance for everyone: it is never presented as
/// the trainer's plan and makes no medical claims.
class Tip {
  const Tip(this.icon, this.title, this.body);
  final IconData icon;
  final String title;
  final String body;
}

/// Shown under every guidance card.
const guidanceNote = 'General guidance for everyone, not your trainer\'s plan.';

/// Today and Plan, while the trainer has not planned anything.
const waitingTitle = 'While you wait for your plan';
const habitTips = <Tip>[
  Tip(Icons.water_drop_outlined, 'Keep water nearby', 'Sip through the day and have a glass with each meal.'),
  Tip(Icons.bedtime_outlined, 'Keep a regular bedtime', 'Sleeping and waking at similar times helps you feel ready to train.'),
  Tip(Icons.egg_alt_outlined, 'Protein with each meal', 'Add dal, eggs, paneer, curd, chicken or sprouts to your plate.'),
  Tip(Icons.directions_walk_rounded, 'A 20-minute walk', 'An easy walk on most days keeps you moving between workouts.'),
  Tip(Icons.accessibility_new_rounded, 'Warm up before lifting', 'Start with five minutes of light movement and a few easy sets.'),
];

/// Progress, until there are two weights to draw a trend from.
const weighInTitle = 'How to weigh yourself';
const weighInTips = <Tip>[
  Tip(Icons.schedule_rounded, 'Same time of day', 'Mornings work well, before breakfast.'),
  Tip(Icons.straighten_rounded, 'Same scale, hard flat floor', 'Carpets and different scales change the number.'),
  Tip(Icons.checkroom_rounded, 'Similar light clothing', 'Wear about the same each time you step on.'),
  Tip(Icons.show_chart_rounded, 'Watch the trend, not one day', 'Weight moves up and down daily. Once a week is enough.'),
];

/// Neutral one-liners for sections that have nothing to show.
const noPlanToday = 'Your trainer has not planned today yet. Pull down to check again.';
const noPlanWeek = 'Nothing is planned for the next 7 days yet. Pull down to check again.';
const noWorkoutToday = 'No workout planned for today. A rest day or an easy walk both count.';
const noMealsToday = 'No meals planned for today.';
const restDay = 'Rest day: nothing planned';
const noWeights = 'No weights logged yet. Your first entry will appear here.';
const noTrend = 'Log your weight a couple of times to see your trend here.';
const noHours = 'The gym has not shared its opening hours yet.';
const noReminders = 'No reminders right now. You are all caught up.';
const noFacilities = 'The gym has not listed its facilities yet.';
const noEvents = 'No upcoming events. New ones from your gym will show here.';
const noMessages = 'No messages from your gym yet.';
const noPayments = 'No payments recorded yet. Payments you make at the gym will show here.';
const noGoal = 'Not set yet';
const noLegalDocs = 'No documents have been published yet.';
