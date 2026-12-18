# trainer_mobile

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Fitcheq Trainer app
Sign in with a mobile number and a texted one-time code (trainers only). Screens: Today (follow up, needs a plan, came today),
Clients (search, 7-day picture, remind by WhatsApp), Client (plan editor with meals, workout, tick-off, copy and templates; profile and weight), Me.
Run: `flutter run --dart-define=API_URL=http://10.0.2.2:3000/v1` (Android emulator). The API needs an SMS provider, or `OTP_DEV_ECHO=1` locally.
