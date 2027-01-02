import '../data/patient.dart';
import '../format.dart';

class S {
  const S();

  String get appName => 'Shwaskar';
  String get tagline => 'Lung-sound screening and referral support';
  String get retry => 'Try again';
  String get cancel => 'Cancel';
  String get close => 'Close';
  String get ok => 'OK';
  String get save => 'Save';

  String get online => 'Online';
  String get offline => 'Offline';

  String get email => 'Email';
  String get password => 'Password';
  String get showPassword => 'Show password';
  String get hidePassword => 'Hide password';
  String get logIn => 'Log in';
  String get loggingIn => 'Logging in…';
  String get loginHeadline => 'Sign in';
  String get accountsByAdmin => 'Accounts are created by your clinic admin.';
  String get forgotPassword => 'Forgot password?';
  String get forgotPasswordHelp =>
      'Passwords are reset by your clinic admin. Contact them to get a new one.';
  String get errEmptyFields => 'Enter your email and password.';
  String get errInvalidEmail => 'Enter a valid email address.';
  String get errWrongCredentials => 'Email or password is incorrect.';
  String errLockedOut(int minutes) => minutes == 1
      ? 'Too many attempts. Try again in 1 minute.'
      : 'Too many attempts. Try again in $minutes minutes.';
  String get errDeactivated =>
      'This account is not active. Contact your clinic admin.';
  String get errWrongRole =>
      'This account is for the web portal. Health workers sign in here.';
  String get errUnreachable =>
      'Cannot reach the server. Check the connection and try again.';
  String get errServer =>
      'The server could not complete the request. Try again later.';

  String get elsewhereTitle => 'Signed in on another device';
  String get elsewhereBody =>
      'An account can be used on one device at a time. Log in here to '
      'continue; the other device is logged out.';
  String get expiredTitle => 'Your session has ended';
  String get expiredBody => 'Log in again to continue where you left off.';
  String get useThisPhone => 'Log in on this phone';
  String get logOutInstead => 'Log out instead';

  String get navPatients => 'Patients';
  String get patientsHint => 'Find a patient or register a new one.';
  String get navSettings => 'Settings';
  String get settingsHint => 'Your account and security on this phone.';

  String get searchPatientsHint => 'Name, village or phone';
  String get clearSearch => 'Clear search';
  String get allPatients => 'All patients';
  String get searchResults => 'Results';
  String get showMore => 'Show more';
  String get newPatient => 'New patient';
  String get editPatient => 'Edit patient';
  String get patient => 'Patient';
  String get noPatientsYet => 'No patients yet. Register your first patient.';
  String get noPatientFound => 'No patient found. Register a new patient?';
  String get patientNotFound => 'Patient not found.';
  String get registered => 'Registered';
  String get noPhone => 'No phone number';

  String ageYears(int age) => '$age yrs';
  String ageOf(Patient patient) {
    final age = ageYears(ageInYears(patient.dateOfBirth));
    return patient.dobApproximate ? '~$age' : age;
  }

  String sexShort(Sex sex) => switch (sex) {
    Sex.female => 'F',
    Sex.male => 'M',
    Sex.other => 'O',
  };
  String sexLabel(Sex sex) => switch (sex) {
    Sex.female => 'Female',
    Sex.male => 'Male',
    Sex.other => 'Other',
  };

  String get fullName => 'Full name';
  String get dateOfBirth => 'Date of birth';
  String get estimatedFromAge => 'Estimated from the age';
  String get selectDate => 'Select date';
  String get age => 'Age';
  String get ageIsApproximate => 'I only know the age';
  String get sex => 'Sex';
  String get villageOrWard => 'Village or ward';
  String get phone => 'Phone';
  String get phoneOptional => 'Phone (optional)';
  String get requiredField => 'Required';
  String get increase => 'Increase';
  String get decrease => 'Decrease';
  String get similarPatientExists => 'A similar patient exists';
  String get openThatPatient => 'Open that patient';
  String get continueAnyway => 'Continue anyway';
  String get patientSaved => 'Patient saved.';
  String get notSaved =>
      'Cannot reach the server, so this was not saved. Your entries are still '
      'here; try again.';
  String get changedElsewhereTitle => 'Changed on another device';
  String get changedElsewhereBody =>
      'Someone else changed this patient after you opened it. Load their '
      'version, then make your change again.';
  String get loadLatest => 'Load latest';
  String get deletedElsewhere => 'This patient was deleted on another device.';

  String get deletePatient => 'Delete patient';
  String deletePatientTitle(String name) => 'Delete $name?';
  String get deletePatientWarning =>
      'This permanently deletes the patient and all their records on the '
      'server. It cannot be undone.';
  String get deletePatientConfirm => 'Delete permanently';
  String patientDeleted(String name) => '$name was deleted.';

  String get settingsGeneralSection => 'Security & preferences';
  String get languageTitle => 'Language';
  String get languageSubtitle => 'English (नेपाली coming soon)';
  String get nepaliComingSoon =>
      'Nepali will be available in an upcoming update.';

  String get appLockTitle => 'App lock';
  String get appLockSubtitle => 'Ask for a PIN when you come back to the app';
  String get appLockEnabled => 'App lock enabled.';
  String get appLockDisabled => 'App lock disabled.';
  String get setPinTitle => 'Choose a 4-digit PIN';
  String get confirmPinTitle => 'Enter the PIN again';
  String get pinMismatch => 'The PINs did not match. Try again.';
  String get deleteDigit => 'Delete';
  String get lockTitle => 'Shwaskar is locked';
  String lockSubtitle(String name) => 'Enter your PIN to continue, $name.';
  String wrongPin(int left) =>
      'Wrong PIN. $left tries left before you are logged out.';

  String get changePasswordTitle => 'Change password';
  String get changePasswordSubtitle => 'Update your account password';
  String get currentPassword => 'Current password';
  String get newPassword => 'New password';
  String get confirmNewPassword => 'Confirm new password';
  String get updatePassword => 'Update password';
  String get passwordChanged => 'Password updated successfully.';
  String get errFillAllFields => 'Enter current and new password.';
  String get errPasswordTooShort => 'Password must be at least 8 characters.';
  String get errPasswordMismatch => 'New passwords do not match.';
  String get errCurrentPasswordWrong => 'The current password is not correct.';

  String get logOut => 'Log out';
  String get logOutConfirmTitle => 'Log out?';
  String get logOutConfirmBody =>
      'You need your email and password to log in again.';
}
