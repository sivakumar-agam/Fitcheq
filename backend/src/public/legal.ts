import { Controller, Get, NotFoundException, Param } from '@nestjs/common';
import { Public } from '@nestjs/authentication';

/**
 * TEMPLATE legal documents. They are standard, plain-language starting points for an Indian gym software
 * service, not legal advice. The platform owner must have them reviewed by a lawyer before launch and
 * must fill in the company name, address and grievance contact (the {{placeholders}}).
 * Changing the text means bumping LEGAL_VERSION, so people can be asked to accept the new version.
 */
export const LEGAL_VERSION = '2026-12-template';
const UPDATED_ON = '2026-12-19';
const NOTE = 'Template text. It has not been reviewed by a lawyer. Replace the {{placeholders}} and have it reviewed before you go live.';

type Section = { heading: string; body: string };
type Doc = { slug: 'terms' | 'privacy' | 'data-policy'; title: string; sections: Section[] };

const DOCS: Doc[] = [
  {
    slug: 'terms',
    title: 'Terms and Conditions',
    sections: [
      { heading: '1. About these terms', body: 'These terms apply when you use Fitcheq, a gym management service run by {{company_name}} ("we", "us"). Fitcheq is used by gyms ("gyms"), their staff and trainers, and their members. By signing in or creating an account you agree to these terms.' },
      { heading: '2. Who is responsible for what', body: 'The gym you belong to decides who joins, what plans are offered, what fees are charged and what meal and workout plans you receive. We provide the software. Your relationship for membership, fees, refunds and training is with your gym.' },
      { heading: '3. Your account', body: 'Your account is linked to your mobile number (members and trainers) or your email address (gym owners). Keep your sign-in codes and passwords private and do not share them. Tell your gym or us if you think someone else has used your account. We may suspend an account that is used to break the law or harm others.' },
      { heading: '4. Acceptable use', body: 'Do not misuse the service, try to access another gym\'s information, upload harmful content, or interfere with how the service works. Trainers and staff must only use members\' information to do their job at the gym.' },
      { heading: '5. Health information is not medical advice', body: 'Meal plans, workouts, weights and other figures in the app are for fitness tracking and general guidance set by your trainer. They are not medical advice. Talk to a doctor before starting a new exercise or diet programme, especially if you have a health condition. Stop exercising and seek help if you feel unwell.' },
      { heading: '6. Fees and subscriptions for gyms', body: 'Gyms pay for the service as shown on their plan, plus GST. Trials, renewals, late payment and suspension follow the plan terms shown at sign-up. Members pay their fees to the gym, not to us.' },
      { heading: '7. Availability', body: 'We work to keep the service available but do not promise it will never be interrupted. We may change or improve features and will tell gyms about important changes.' },
      { heading: '8. Our responsibility', body: 'To the extent the law allows, we are not responsible for indirect losses, or for decisions made by a gym or trainer. Nothing in these terms limits rights you have under Indian consumer law.' },
      { heading: '9. Ending your account', body: 'You can ask your gym to delete your account at any time from the app. Gyms can close their account by contacting us. Some records, such as payment records, may be kept where the law requires.' },
      { heading: '10. Changes, law and contact', body: 'We may update these terms and will show the new version before you continue using the app. These terms are governed by the laws of India and the courts of {{jurisdiction_city}} have jurisdiction. Contact: {{company_name}}, {{company_address}}, {{support_email}}.' },
    ],
  },
  {
    slug: 'privacy',
    title: 'Privacy Policy',
    sections: [
      { heading: '1. What this policy covers', body: 'This policy explains what personal information Fitcheq ({{company_name}}) handles for gyms and their members, trainers and staff, why, and the choices you have. It is written to follow the principles of India\'s Digital Personal Data Protection Act, 2023.' },
      { heading: '2. Information we handle', body: 'Account details: name, mobile number and email. Membership details: join date, plan, fee payments and status. Health and fitness details: height, weight, goal, diet type, meal and workout plans and the items you tick off. Usage details: sign-in times and technical logs used to keep the service secure.' },
      { heading: '3. Why we use it', body: 'To run your gym membership and show your plan; to let your trainer follow your progress and remind you; to send sign-in codes; to bill gyms; to keep the service secure and fix problems. We do not sell personal information and do not use it for advertising.' },
      { heading: '4. Your consent', body: 'We ask for your clear agreement before storing your own health and fitness details. You can withdraw it by asking your gym to delete your account. Withdrawing may stop parts of the service from working.' },
      { heading: '5. Who can see it', body: 'Your own gym\'s owner, staff and your assigned trainer can see your details so they can serve you. Other gyms cannot see them. Service providers who host our systems or send messages for us handle information only on our instructions.' },
      { heading: '6. How long we keep it', body: 'We keep information while your account is active. After you leave or ask for deletion we remove or anonymise it, except records we must keep by law (for example payment records) for as long as the law requires.' },
      { heading: '7. Security', body: 'Gym information is separated by gym, passwords are stored in a protected form, access is limited by role, and connections are encrypted. No system is perfectly secure; tell us at once if you suspect a problem.' },
      { heading: '8. Your rights', body: 'You can ask to see, correct or delete your information, and to withdraw consent. Start in the app (Me, then Request account deletion) or contact your gym. If you are not satisfied, contact our grievance officer below.' },
      { heading: '9. Children', body: 'Members under 18 should join only with a parent or guardian\'s consent, given to the gym.' },
      { heading: '10. Contact and changes', body: 'Grievance officer: {{grievance_officer_name}}, {{support_email}}, {{company_address}}. We will show you the new version of this policy before it applies when we make important changes.' },
    ],
  },
  {
    slug: 'data-policy',
    title: 'Data Retention and Protection Policy',
    sections: [
      { heading: '1. Purpose', body: 'This policy sets out how Fitcheq keeps, protects and removes the data it holds for gyms, so gyms and members know what to expect.' },
      { heading: '2. Whose data it is', body: 'A gym\'s member, staff and payment records belong to that gym. Fitcheq stores and processes them on the gym\'s behalf to provide the service.' },
      { heading: '3. Separation between gyms', body: 'Each gym\'s data is kept apart and every request is limited to the gym of the person signed in. Staff and trainers see only what their role needs.' },
      { heading: '4. Retention periods', body: 'Active gym and member records: kept while the account is active. Archived members: kept for 12 months so the gym can restore them, then removed or anonymised unless a longer period is required by law. Payment and invoice records: kept for 8 years, or as long as tax law requires. Sign-in codes: removed within 24 hours of expiry. Security and audit logs: kept for 12 months. Closed gyms: data is exported on request and then removed within 90 days.' },
      { heading: '5. Deletion requests', body: 'A member, trainer or staff member can request deletion from the app. The gym reviews the request. Approved requests archive the account and remove personal details after the retention period for records the law requires us to keep.' },
      { heading: '6. Backups and recovery', body: 'Data is backed up by our database provider. Deleted data may remain in backups for a limited time until they expire.' },
      { heading: '7. Export', body: 'A gym can ask us for an export of its data in a common file format when it leaves or on request.' },
      { heading: '8. Incidents', body: 'If personal data is exposed, we will investigate promptly, tell affected gyms and, where the law requires, the authorities and the people affected.' },
      { heading: '9. Review', body: 'This policy is reviewed at least once a year by {{company_name}}.' },
    ],
  },
];

@Public()
@Controller('v1/public/legal')
export class LegalController {
  @Get()
  list() {
    return DOCS.map((d) => ({ slug: d.slug, title: d.title, version: LEGAL_VERSION, updatedOn: UPDATED_ON }));
  }

  @Get(':slug')
  one(@Param('slug') slug: string) {
    const doc = DOCS.find((d) => d.slug === slug);
    if (!doc) throw new NotFoundException('Document not found');
    return { slug: doc.slug, title: doc.title, version: LEGAL_VERSION, updatedOn: UPDATED_ON, note: NOTE, sections: doc.sections };
  }
}
