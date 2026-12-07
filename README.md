# medicare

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

## Firebase

Firebase Authentication uses the Email/Password provider. Patient registration
creates an Authentication account and a Firestore document at `users/{uid}`.
The profile document contains `uid`, `name`, `email`, `role`, and `createdAt`;
passwords must only be handled by Firebase Authentication and must not be
stored in Firestore.

Before testing registration, publish the rules in `firestore.rules` using
Firestore Database → Rules in the Firebase Console. The rules let a signed-in
user read their own profile, only allow public registration as a patient, and
let administrator accounts list user profiles.

Doctor and administrator accounts must be created by a trusted administrator
in Firebase Authentication. Add a matching Firestore document at
`users/{uid}` with the same `uid`, `email`, and `name`, and set `role` to
`doctor` or `admin`. The client cannot assign itself either role.

Firebase Authentication and patient profiles are connected to the app.
The administrator user list reads profiles from Firestore. Appointments,
medical records, and therapy data still use in-memory demo data.
