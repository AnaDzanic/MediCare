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
The profile document contains `uid`, `name`, `email`, `role`, optional `phone`,
and `createdAt`;
passwords must only be handled by Firebase Authentication and must not be
stored in Firestore.

Before testing, publish `firestore.rules` in Firebase Console under
Firestore Database → Rules, or run `firebase deploy --only firestore:rules`
from this project after installing and signing into the Firebase CLI. The rules
let a signed-in user read their own profile, only allow public registration as
a patient, and let administrator accounts list user profiles.

Doctor and administrator accounts must be created by a trusted administrator
in Firebase Authentication. Add a matching Firestore document at
`users/{uid}` with the same `uid`, `email`, and `name`, and set `role` to
`doctor` or `admin`. The client cannot assign itself either role.

Patient registration and sign-in use Firebase Authentication and profiles in
Firestore. Appointments, doctor profiles and availability, medical records,
therapy prescriptions, and dose history are also stored in Firestore.

The Firestore collections are:

- `users/{uid}`: account profile
- `users/{patientUid}/careTeam/{doctorUid}`: patient-granted doctor access
- `users/{patientUid}/records/{recordId}`: medical notes
- `users/{patientUid}/therapies/{therapyId}`: prescriptions
- `users/{patientUid}/doseLogs/{logId}`: taken-dose history
- `appointments/{appointmentId}`: appointments, indexed by patient and doctor UID
- `doctors/{doctorUid}`: public doctor details and availability
- `migrations/demo_data_v1`: one-time demo import marker

Appointment payment tracking is offline only. An administrator can mark an
appointment as paid by cash or card at the clinic; patients can see whether the
payment was recorded. No payment is processed online and no prices or card
details are stored.

Doctor and administrator accounts are created by an administrator in Firebase
Authentication and Firestore Console. Use the Authentication UID as the
`users/{uid}` document ID and set `uid`, `name`, `email`, and `role` (`doctor`
or `admin`). A doctor also needs a `doctors/{uid}` document containing at
least `name`, `specialty`, `clinic`, `city`, `about`, and `slots` (time strings
such as `["09:00", "10:30"]`). The doctor's **Radno vreme** screen saves
availability to this document and booking options are limited to those hours.

To migrate the demo records, first create Firebase Authentication accounts and
matching `users/{uid}` profiles for the demo patient
`milena.nikolic@email.com` and the doctors `Dr Ana Petrović` and
`Dr Marko Jovanović`. Each user profile must contain its Authentication UID,
name, email, and correct role (`patient`, `doctor`, or `admin`). Sign in as an
administrator and use **Prebacite početne demo podatke**. The import checks
that these accounts exist before writing anything, then writes a one-time
marker. It copies sample appointments, records, therapies, dose history, and
matching doctor profiles; it does not import account passwords. Do not run
the import until these profiles and the Firestore rules are ready.

Test with a newly registered patient first: their profile should appear under
`users` with their Authentication UID as the document ID. Then book an
appointment, add a record and therapy as a linked doctor, and mark a dose as
taken. Confirm these documents in Firestore under the paths listed above.
Create doctor and administrator accounts in Authentication, then create their
`users/{uid}` profile documents manually in Firestore; public registration
cannot grant those roles. Never put passwords in Firestore.
