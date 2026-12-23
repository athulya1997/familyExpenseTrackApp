# Family Expense Sharing Mobile Application

A complete, modern Flutter Android application for Indian families to track, split, settle, and report shared household expenses in **Indian Rupees (INR / ₹)**.

## Key Features
- **Indian Currency & Localization**: Default `INR (₹)` with Indian numbering (`₹1,50,000.00`), `DD/MM/YYYY` dates, and `12-hour` (`hh:mm a`) time formatting.
- **Authentication**: Splash Screen, Welcome Screen, Email/Password Sign-In, Registration, Forgot Password, Google Sign-In, and User Profile.
- **Family Management**: Create a family group, shareable invitation code (`FAM-XXXXXX`), join by invite code, Admin & Member roles, add/edit/remove members, and view individual contributions.
- **Dashboard & Analytics**: Total Family Expenses, Current Month Expenses, Today's Expenses, Total Members, Pending Settlements, Monthly Summary, Category Pie Chart, 6-Month Bar Chart, and Recent Transactions.
- **Expense Management**: Add/Edit/Delete/View expenses, Equal / Custom Amount / Percentage splits (exact paise arithmetic with zero rounding drift), Receipt Image upload (Camera/Gallery), Search, and Filter by Date & Category.
- **13 Default Categories + Custom Admin Categories**: Groceries, House Rent, Electricity, Water Bill, Internet, Medical, Education, Shopping, Transportation, Food, Entertainment, Travel, Other.
- **Settlements**: Individual balances, Who Owes Whom debt simplification, Mark as Paid, Pending confirmations, Confirm Settlement, Settlement History, and Reminders.
- **Reports & Export**: Daily, Weekly, Monthly, Yearly, Individual Member, and Category-wise reports with interactive `fl_chart` graphs, **PDF export** (`NotoSans` Unicode `₹` support), and **Excel (`.xlsx`) export**.
- **Notifications & Admin Panel**: Notifications for new expenses, updates, settlement reminders, member joins, and monthly summaries, plus a dedicated Admin Control Center.
- **Light & Dark Themes**: Navy Blue & Teal Material 3 design.

## Backend & Database Architecture
The app supports both:
1. **Local SQLite Relational Engine (Out-of-the-Box)**: Works immediately after installing the APK with all 8 tables (`users`, `families`, `family_members`, `categories`, `expenses`, `expense_splits`, `settlements`, `notifications`) and includes a ready-to-explore **Sharma Family** demo (`rajesh.sharma@family.in` / `Family@123`) as well as fresh registration.
2. **Firebase Cloud Sync**: Full implementation in `lib/data/repositories/firebase_app_repository.dart` with `firestore.rules`, `firestore.indexes.json`, and `storage.rules`.
   - To enable Firebase Cloud Sync across devices, run `flutterfire configure` (updating `lib/firebase_options.dart` and placing `google-services.json` inside `android/app/`) and deploy rules via `firebase deploy --only firestore,storage`.

## Build Outputs
- Release APK: `build/app/outputs/flutter-apk/app-release.apk`
- Release App Bundle: `build/app/outputs/bundle/release/app-release.aab`

## Installing the APK on an Android Device
### Option 1: Direct Install on Phone
1. Copy `build/app/outputs/flutter-apk/app-release.apk` to your Android phone (via USB, Google Drive, or messaging).
2. Tap the `.apk` file in your phone's **Files** app.
3. If prompted, enable **Install unknown apps** for your file manager/browser.
4. Tap **Install** and open **Family Expense**.

### Option 2: Install via ADB (USB Debugging)
1. Enable **Developer options** and **USB debugging** on your Android device.
2. Connect the device via USB and run:
   ```powershell
   adb install -r build/app/outputs/flutter-apk/app-release.apk
   ```
