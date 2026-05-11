# MessPro 🍽️

**UET Hostel Mess Management System**  
A Flutter Android application that digitizes meal attendance for university hostel students.

---

## Problem Statement

In UET hostel, the mess manager had no reliable way to know how many students would eat on any given day. This led to two recurring problems — either excess food was prepared and wasted, or food ran out and students went hungry. The entire system relied on manual guesswork or random estimation.

**MessPro solves this by letting students mark their own meal attendance digitally, giving the mess manager an accurate real-time count before food preparation begins.**

---

## Features

### For Students
- 🔐 Secure login — only `@student.uet.edu.pk` emails accepted
- 🍱 Mark lunch and dinner attendance for today
- 📅 Mark attendance for the entire week (Mon–Sun) in advance
- ⏰ Automatic cutoff — marking locks at 10:00 AM for lunch, 5:00 PM for dinner
- 📶 Full offline support — mark without internet, syncs automatically when back online
- 🔔 Weekly reminder notification every Sunday at 8:00 PM
- 🔄 Pending sync badge shows unsynced marks clearly

### For Mess Manager
- 📊 Real-time lunch and dinner count for today
- 👥 Full list of student names eating each meal
- 📆 Week-ahead summary showing counts for every day
- 🔄 Auto-refreshes every 5 seconds
- 🔽 Manual pull-to-refresh

### General
- 🛡️ Role-based access — students and manager see completely different screens
- 📵 Offline banner and sync status indicator
- ✅ Pre-registration system — only admin-approved students can access

---

## Tech Stack

| Layer | Technology |
|-------|-----------|
| Framework | Flutter (Android only) |
| Language | Dart |
| State Management | Riverpod |
| Backend | Firebase (Firestore + Auth) |
| Navigation | GoRouter |
| Notifications | flutter_local_notifications |
| Offline Sync | Firestore offline persistence |
| Connectivity | connectivity_plus |

---

## Architecture

The project follows a clean **Feature-First + Layer Separation** architecture:

```
lib/
├── core/              # App-wide constants, utils, services, widgets
├── data/              # Models and repositories (business logic)
├── presentation/      # Screens and widgets (UI only)
└── providers/         # Riverpod state management
```

**Key architectural decisions:**
- UI never talks to Firebase directly — always through repositories
- Role-based routing — same app, completely different experience per role
- Server time used for cutoff logic — prevents device clock manipulation
- Firestore security rules enforce all permissions server-side

---

## Security Model

| Layer | Protection |
|-------|-----------|
| Client | Domain validation before Firebase call |
| Firebase Auth | Email/password authentication |
| Firestore Rules | Students can only read/write their own data |
| App Layer | Role check after login — students and managers separated |
| Account Control | Admin controls who can access via Firestore whitelist |

---

## Project Setup

### Prerequisites
- Flutter SDK (3.x or higher)
- Android Studio or VS Code
- Firebase account
- Android device or emulator (API 21+)

### Installation

**1. Clone the repository:**
```bash
git clone https://github.com/yourusername/messpro.git
cd messpro
```

**2. Install dependencies:**
```bash
flutter pub get
```

**3. Firebase Setup:**
- Create a Firebase project at [console.firebase.google.com](https://console.firebase.google.com)
- Enable Authentication (Email/Password)
- Enable Firestore Database (production mode)
- Download `google-services.json` and place in `android/app/`
- Run `flutterfire configure`

**4. Firestore Security Rules:**
- Copy rules from `firestore.rules` file and publish in Firebase Console

**5. Add First Manager Account:**
- Create user in Firebase Auth manually
- Add document in Firestore `users` collection with `role: manager`

**6. Add Students:**
- Create each student in Firebase Auth
- Add document in Firestore `users` collection with `role: student`

**7. Run the app:**
```bash
flutter run
```

---

## Firestore Data Structure

```
users/
  {uid}/
    email: string
    name: string
    rollNumber: string
    role: "student" | "manager"
    isActive: boolean

attendance/
  {uid}_{yyyy-MM-dd}/
    studentId: string
    date: string (yyyy-MM-dd)
    lunch: boolean
    dinner: boolean
    updatedAt: timestamp

server_time/
  current/
    timestamp: timestamp
```

---

## Sprint History

| Sprint | Focus | Status |
|--------|-------|--------|
| Sprint 1 | Project setup, Firebase, Authentication | ✅ Complete |
| Sprint 2 | Student dashboard, Meal marking, Weekly view, Cutoff logic | ✅ Complete |
| Sprint 3 | Offline sync, Connectivity awareness, Sync status UI | ✅ Complete |
| Sprint 4 | Manager dashboard, Real-time counts, Student lists | ✅ Complete |
| Sprint 5 | Local notifications, Weekly reminder | ✅ Complete |
| Sprint 6 | Polish, App icon, Splash screen, APK build | ✅ Complete |

---

## Business Rules

- Default attendance is **absent** — students must actively mark present
- Lunch cutoff: **10:00 AM** daily
- Dinner cutoff: **5:00 PM** daily
- Students can mark for today or any future day of the current week
- Past days are always locked
- Students cannot see other students' attendance
- Manager sees total counts and student name lists
- Only pre-registered students (added by admin) can access the app
- Only `@student.uet.edu.pk` emails accepted for students
- Manager can use any email (added manually by developer)

---

## Environment

- **Hostel:** UET Hostel
- **University:** University of Engineering and Technology (UET)
- **Target Users:** ~300–400 hostel students + 1 mess manager
- **Platform:** Android only
- **Minimum Android:** 5.0 (API 21)
- **Cost:** Zero — Firebase free Spark plan

---

## Developer

Developed by [Your Name]  
BSc Computer Science, UET  
[Your GitHub] | [Your LinkedIn]

---

## License

This project is for educational and internal university use only.