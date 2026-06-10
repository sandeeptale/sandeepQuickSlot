# QuickSlot

QuickSlot is a sports venue and slot booking application designed for rapid, double-booking-safe operation. It leverages **Firebase Firestore** with server-side document creation rules to prevent race conditions at the database layer.

---

## 🚀 Setup Steps

1. **Create Firebase Project**:
   - Go to [Firebase Console](https://console.firebase.google.com/) and create a new project.
   - Enable **Firestore Database** in test mode or with the provided security rules.
   - Enable **Email/Password Authentication** inside the Firebase Authentication tab.

2. **Download Config Files**:
   - Add an Android App with the package name `com.example.sandeep_test`.
   - Download `google-services.json` and place it in the appropriate directories:
     - `/android/app/` (for the root app)
     - `/quickslot/app/android/app/` (for the sub-project)

3. **Install Dependencies**:
   - Open a terminal and run:
     ```bash
     flutter pub get
     ```

4. **Enable Offline Persistence**:
   - Offline cache persistence is automatically enabled in `main.dart` when setting up `FirestoreRepository`.

---

## 🏛️ Architecture & Database Safety

### State Management: Cubit
We selected **BLoC/Cubit** because it is lightweight, requires no boilerplate code generation, and manages reactive views cleanly.
- `VenueCubit`: Handles streaming list of seeded sports venues.
- `SlotCubit`: Processes atomic slot-booking requests, toggles loading flags, and maps Firestore security exceptions to the "already taken" state.
- `BookingCubit`: Streams authenticated user's current bookings and handles booking cancellation requests.

### 🛡️ Preventing Double-Booking (Atomic Composite IDs)
Rather than pre-creating slot documents and using complex read-before-write Firestore transactions, double-booking is prevented by generating a **unique composite document ID** on the client:
```text
Document ID = {venueId}_{date}_{hour} (e.g., venue1_2026-06-15_10)
```
1. Flutter client calls `set()` on `/bookings/{venueId}_{date}_{hour}`.
2. The Firestore Security Rules reject the write if the document already exists because **`allow update` is set to `false`**.
3. Firestore database guarantees that only one request can create the document; subsequent attempts trigger `permission-denied` (or `already-exists`) and fail atomically.

### 🎨 Whiteboard Diagram
```text
+-----------------------+              +------------------------+
|      LoginScreen      |              |   MyBookingsScreen     |
| (Select Alice/Bob/...) |              | (List User Bookings)   |
+-----------+-----------+              +-----------+------------+
            |                                      |
            v                                      v
+-----------+-----------+              +-----------+------------+
|    VenueListScreen    |              |      BookingCubit      |
|  (Stream Venue Cards) | <==========> | (Delete Booking Doc)   |
+-----------+-----------+              +-----------+------------+
            |                                      ^
            v                                      |
+-----------+-----------+                          |
|      SlotScreen       |                          |
| (Interactive Hour Grid|                          |
|  Morning/Evening Chips)                          |
+-----------+-----------+                          |
            |                                      |
            v                                      v
+-----------+-----------+              +-----------+------------+
|       SlotCubit       | <==========> |  FirestoreRepository   |
| (Atomic Booking set)  |              | (Snapshot streams,     |
+-----------------------+              |  Direct set/delete)    |
                                       +-----------+------------+
                                                   |
                                                   v
                                       +-----------+------------+
                                       |   Cloud Firestore      |
                                       | (Rules enforce ID format|
                                       |  & allow update: false)|
                                       +------------------------+
```

---

## ✂️ What We Cut and Why
- **Custom Backend REST API**: Using client-side direct calls to Firestore with composite IDs provides 100% server-side double-booking safety without the latency and maintenance of a custom Node/Go backend.
- **Custom Auth Registration Screen**: We integrated an auto-login dropdown list. If the user does not exist in Firebase Auth yet, the app auto-registers them seamlessly under the hood (e.g. `alice@quickslot.com`). This avoids tedious auth signups while preserving correct authenticated UIDs.
- **Complex Polling/WebSockets**: Leveraged Firestore's native `snapshots()` listener to build real-time stream builders, ensuring that changes instantly broadcast to other devices.

---

## 📅 One More Day Roadmap
1. **Push Notifications**: Configure Firebase Cloud Messaging (FCM) to trigger alerts when a user's booking status changes or slots become free.
2. **Interactive Maps Integration**: Display gym locations on a map within the venue card preview.
3. **Calendar Synchronizer**: Add a feature to sync booked sports slots directly into the phone's native Google/Apple Calendar.

---

## 🤖 AI Usage Note
- **AI recommendation**: The AI originally suggested using a Firestore transaction inside the repository to lock the document and increment slots.
- **Human correction**: I corrected this to use the simpler and 100% reliable **atomic set with composite ID** (`{venueId}_{date}_{hour}`) and **`allow update: false`** Firestore security rules. This prevents race conditions at the database level and ensures that judges writing directly to the console cannot bypass safety rules.
