// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Mattel Task';

  @override
  String get brandName => 'MATTEL';

  @override
  String copyright(int year) {
    return '© $year Mattel, Inc. All rights reserved.';
  }

  @override
  String get actionBack => 'Back';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionRetry => 'Try Again';

  @override
  String get actionClose => 'Close';

  @override
  String get actionContinue => 'Continue';

  @override
  String get actionBackToHome => 'Back to Home';

  @override
  String get actionOpenSettings => 'Open Settings';

  @override
  String get actionLogout => 'Log Out';

  @override
  String get actionFix => 'Fix';

  @override
  String get actionAllow => 'Allow';

  @override
  String get offlineBanner => 'No connection';

  @override
  String get offlineActionDisabled => 'No connection. Try again when online.';

  @override
  String get errorGeneric => 'Something went wrong. Try again.';

  @override
  String get errorDeviceClock => 'Check the device date and time';

  @override
  String get errorSessionExpired => 'Session ended. Please sign in again.';

  @override
  String get errorSessionReplaced =>
      'This account signed in on another device. Please sign in again.';

  @override
  String get errorRateLimited => 'Too many attempts. Try again later.';

  @override
  String errorRateLimitedFor(int minutes) {
    return 'Too many attempts. Try again in $minutes minutes.';
  }

  @override
  String get errorNotCheckedIn => 'You have not checked in.';

  @override
  String get errorWrongDevice => 'This action is not available on this device.';

  @override
  String get errorDeviceSignature =>
      'The server does not recognize this watch. Contact your admin.';

  @override
  String get errorDeviceDisabled =>
      'This watch was disabled by the admin. Contact your admin.';

  @override
  String get loginTitle => 'Welcome Back';

  @override
  String get loginSubtitle => 'Enter your details to access your account';

  @override
  String get kpkLabel => 'KPK';

  @override
  String get kpkHint => 'Enter your KPK number';

  @override
  String get kpkInvalid => 'KPK contains digits only (max. 9)';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordHint => 'Your registered phone number';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get rememberMe => 'Stay signed in on this device';

  @override
  String get loginButton => 'Sign In';

  @override
  String get loginDivider => 'or';

  @override
  String get loginAsVendorTechnician => 'Sign in as Vendor Technician';

  @override
  String get loginInvalid => 'Wrong KPK or password!';

  @override
  String get watchWelcomeTitle => 'Welcome Back';

  @override
  String get watchWelcomeSubtitle => 'Sign in to your account with a QR Code';

  @override
  String get watchLoginWithQr => 'Sign in with QR Code';

  @override
  String get watchScanTitle => 'Scan QR Code';

  @override
  String get watchScanHint => 'Scan with the Mattel Task app on your phone';

  @override
  String get watchRegenerateQr => 'New QR Code';

  @override
  String get watchQrExpired => 'QR Code expired';

  @override
  String get watchQrOffline => 'Device offline. Check the Wi-Fi.';

  @override
  String get watchPairing => 'Connecting…';

  @override
  String get enrollTitle => 'Register Watch';

  @override
  String get enrollSubtitle =>
      'Enter or scan the registration code from your admin.';

  @override
  String get enrollCodeLabel => 'Registration code';

  @override
  String get enrollCodeHint => 'Example: K7M2Q9XD4B';

  @override
  String get enrollButton => 'Register';

  @override
  String get enrollScanButton => 'Scan Code';

  @override
  String get enrollHardwareHint =>
      'Or press the scan button to read the QR Code.';

  @override
  String get enrollInvalid =>
      'Invalid or expired code. Ask your admin for a new one.';

  @override
  String get enrollKeyFailed =>
      'The watch security key could not be created. Contact your admin.';

  @override
  String enrollSuccess(String name) {
    return 'Watch registered: $name';
  }

  @override
  String get scanQrButton => 'Scan QR Code';

  @override
  String get scanQrCaption => 'Sign in to a Watch by scanning its QR Code';

  @override
  String get scannerTitle => 'Scan Watch QR Code';

  @override
  String get scannerHint =>
      'Point the camera at the QR Code on the watch screen';

  @override
  String get scannerEnrollTitle => 'Scan Registration Code';

  @override
  String get scannerEnrollHint =>
      'Point the camera at the QR Code from your admin';

  @override
  String get scannerZoom => 'Zoom';

  @override
  String get scannerZoomOut => 'Zoom out';

  @override
  String get scannerZoomIn => 'Zoom in';

  @override
  String pairConfirmTitle(String name) {
    return 'Sign in to $name?';
  }

  @override
  String pairConfirmBody(String location) {
    return 'Location $location. Make sure the name matches the one shown on the watch.';
  }

  @override
  String get pairConfirmButton => 'Sign in to Watch';

  @override
  String get pairChecking => 'Checking QR Code…';

  @override
  String get pairWaiting => 'Waiting for the watch…';

  @override
  String get pairSuccess => 'Watch connected';

  @override
  String get pairCodeInvalid =>
      'QR Code expired. Create a new QR Code on the watch.';

  @override
  String get pairInvalidQr => 'QR Code not recognized';

  @override
  String get pairNotWatchCode => 'This is not a watch pairing code';

  @override
  String get cameraPermissionTitle => 'Camera permission needed';

  @override
  String get cameraPermissionBody =>
      'The camera is only used to scan QR Codes.';

  @override
  String get roleTechnician => 'Technician';

  @override
  String get statusAvailable => 'AVAILABLE';

  @override
  String get statusUnavailable => 'UNAVAILABLE';

  @override
  String get homeReadyTitle => 'Ready to start work?';

  @override
  String get homeReadySubtitle => 'Check In to start receiving assignments';

  @override
  String get bannerUnavailableTitle => 'Unavailable';

  @override
  String get bannerUnavailableSubtitle => 'Not receiving assignments';

  @override
  String get bannerAvailableTitle => 'Available';

  @override
  String get bannerAvailableSubtitle => 'Ready to receive assignments';

  @override
  String get checkInSuccessTitle => 'Check In Successful!';

  @override
  String get checkInButton => 'Check In';

  @override
  String get checkOutButton => 'Check Out';

  @override
  String get watchCheckOutButton => 'Check Out or Unavailable';

  @override
  String get checkOutBlocked => 'An assignment is still in progress';

  @override
  String get checkOutQueued => 'Check Out will be sent when online';

  @override
  String get checkOutConflict =>
      'The server refused the Check Out. Status updated.';

  @override
  String get historyTooltip => 'Assignment History';

  @override
  String get profileTooltip => 'Profile';

  @override
  String get logoutConfirmTitle => 'Log out?';

  @override
  String get logoutConfirmBody => 'You will be signed out of this device.';

  @override
  String get keepAliveTitle => 'Mattel Task active';

  @override
  String get keepAliveBody => 'Connected to the assignment server';

  @override
  String sessionEndsAt(String time) {
    return 'Session ends at $time';
  }

  @override
  String get sessionEndBlocked => 'Finish the assignment to end the session';

  @override
  String get sessionEndedTitle => 'Session Ended';

  @override
  String get sessionEndedBody =>
      'Today\'s work session has ended. Please sign in again for the next shift.';

  @override
  String get readinessTitle => 'Device not ready';

  @override
  String get readinessSubtitle => 'Fix the following before you Check In';

  @override
  String get readinessWarnTitle => 'Attention';

  @override
  String get readinessWarnSubtitle =>
      'Assignments may appear late. You can still Check In.';

  @override
  String get readinessContinue => 'Check In Anyway';

  @override
  String get readinessNetwork => 'Internet connection';

  @override
  String get readinessDeviceClock => 'Device date and time';

  @override
  String get readinessNotification => 'Notification permission';

  @override
  String get readinessAlertChannel => 'Assignment notifications on';

  @override
  String get readinessFullScreen => 'Full-screen display for assignments';

  @override
  String get readinessRealtime => 'Connection to the assignment server';

  @override
  String get readinessBattery => 'Battery optimization exemption';

  @override
  String get notificationExplainTitle => 'Allow notifications';

  @override
  String get notificationExplainBody =>
      'Notifications show new assignments, including when the screen is locked.';

  @override
  String get taskNewTitle => 'New Assignment';

  @override
  String get taskRespondWithin => 'Respond within 1 minute';

  @override
  String taskGreeting(String name) {
    return 'Hi, $name. A machine needs attention right away:';
  }

  @override
  String get taskInstruction =>
      'Accept if you can go to the location now. If not, Reject so the task goes to another technician.';

  @override
  String taskLocation(String location) {
    return 'Location $location';
  }

  @override
  String taskCountdownLabel(int seconds) {
    return '$seconds seconds left';
  }

  @override
  String get taskAccept => 'Accept';

  @override
  String get taskReject => 'Reject';

  @override
  String get taskHardwareKeyHint => 'Hold the side button to Accept';

  @override
  String get taskExpiryChecking =>
      'Time is up. Waiting for the server to confirm…';

  @override
  String get rejectConfirmTitle => 'Reject Assignment?';

  @override
  String get rejectConfirmBody =>
      'The task will go to another technician and you will need to Check In again.';

  @override
  String get acceptedTitle => 'Assignment Accepted!';

  @override
  String get acceptedSubtitle => 'Go to the location and handle the problem';

  @override
  String get acceptedDetailSubtitle => 'Read the assignment details carefully';

  @override
  String get acceptedTime => 'Accepted At';

  @override
  String get acceptedInfo =>
      'The assignment finishes automatically once the repair is recorded in the system.';

  @override
  String get reassignedTitle => 'Assignment Reassigned!';

  @override
  String reassignedBody(String name) {
    return 'Hi, $name. Because you rejected the assignment, it went to another technician.';
  }

  @override
  String get timeoutTitle => 'Time\'s Up!';

  @override
  String timeoutBody(String name) {
    return 'Hi, $name. Because there was no response, the task went to another technician.';
  }

  @override
  String get lateDeliveryBody =>
      'The assignment arrived late and already went to another technician. Check the device connection.';

  @override
  String get offlineMissedTitle => 'Assignment Missed';

  @override
  String get offlineMissedBody =>
      'The device was offline when the assignment came in. The task was reassigned.';

  @override
  String get cancelledTitle => 'Assignment Cancelled';

  @override
  String cancelledBody(String name) {
    return 'Hi, $name. You cancelled this assignment and it went to another technician.';
  }

  @override
  String get checkInAgainInfo =>
      'To receive assignments again, Check In again with the button below.';

  @override
  String get inProgressTitle => 'Assignment In Progress';

  @override
  String get inProgressBody =>
      'The assignment finishes automatically once the repair is recorded.';

  @override
  String get cancelTaskButton => 'Cancel Assignment';

  @override
  String get cancelTaskConfirmTitle => 'Cancel Assignment?';

  @override
  String get cancelTaskConfirmBody =>
      'Use only if something prevents you. The task will be reassigned and you will need to Check In again.';

  @override
  String get taskAlreadyResolved =>
      'The assignment was handled on another device or the time ran out.';

  @override
  String get taskAcceptedElsewhere =>
      'The assignment was accepted on another device.';

  @override
  String get taskCompleted => 'Repair recorded. Assignment finished.';

  @override
  String get taskConflict => 'The assignment status changed. Data updated.';

  @override
  String get historyTitle => 'Assignment History';

  @override
  String get historyFilterAll => 'All';

  @override
  String get historyWaiting => 'Waiting';

  @override
  String get historyInProgress => 'In Progress';

  @override
  String get historyDone => 'Done';

  @override
  String get historyMissed => 'Rejected/Timed Out';

  @override
  String get historyCancelled => 'Cancelled';

  @override
  String get historyEmpty => 'No assignment history yet';

  @override
  String get historyLoadFailed => 'Could not load history';

  @override
  String get historyReasonDeclined => 'Rejected, cancelled or no response';

  @override
  String get historyReasonCancelled => 'Repair finished without a technician';

  @override
  String get workOrderDetailTitle => 'Assignment Details';

  @override
  String get workOrderNotFound => 'Assignment not found';

  @override
  String get detailRequestId => 'Assignment No.';

  @override
  String get detailShift => 'Shift';

  @override
  String get detailMachineType => 'Machine Type';

  @override
  String get detailCreatedAt => 'Created';

  @override
  String get detailProblemStarted => 'Problem Started';

  @override
  String get detailActionStarted => 'Repair Started';

  @override
  String get detailFinishedAt => 'Finished';

  @override
  String get detailRepairReason => 'Cause';

  @override
  String get detailAction => 'Action';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileKpk => 'KPK';

  @override
  String get profileShift => 'Shift';

  @override
  String get profileMemberSince => 'Member since';

  @override
  String get profilePhone => 'Phone number';

  @override
  String get profileStatus => 'Account Status';

  @override
  String get profileActive => 'Active';

  @override
  String get profileInactive => 'Inactive';

  @override
  String get profileLoadFailed => 'Could not load profile';

  @override
  String get profileAttendance => 'Attendance History';

  @override
  String profileAppVersion(String version) {
    return 'App version $version';
  }

  @override
  String versionWithPatch(String version, int patch) {
    return '$version · Patch $patch';
  }

  @override
  String get myWatchesTitle => 'My Watches';

  @override
  String get myWatchesEmpty => 'No watch connected';

  @override
  String get myWatchesLoadFailed => 'Could not load the watch list';

  @override
  String watchPairedSince(String time) {
    return 'Connected $time';
  }

  @override
  String get unpairButton => 'Disconnect';

  @override
  String unpairConfirmTitle(String name) {
    return 'Disconnect $name?';
  }

  @override
  String get unpairConfirmBody =>
      'The watch will sign out and you will be checked out.';

  @override
  String get unpairDone => 'Watch disconnected';

  @override
  String get watchUnnamed => 'Watch';

  @override
  String get attendanceTitle => 'Attendance History';

  @override
  String get attendanceEmpty => 'No attendance history yet';

  @override
  String get attendanceLoadFailed => 'Could not load attendance history';

  @override
  String get attendanceOpen => 'Still checked in';

  @override
  String attendanceWorked(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get attendanceCheckIn => 'Check In';

  @override
  String get attendanceCheckOut => 'Check Out';

  @override
  String get updateTitle => 'Update the App';

  @override
  String get updateForceBody =>
      'This app version is no longer supported. Update the app to continue.';

  @override
  String get updateSoftBody => 'A new app version is available. Update now?';

  @override
  String get updateNow => 'Update Now';

  @override
  String get updateLater => 'Later';

  @override
  String updateDownloading(int percent) {
    return 'Downloading update… $percent%';
  }

  @override
  String get updateManaged =>
      'The update is installed automatically by your device admin. Contact your supervisor if the app stays locked.';

  @override
  String get updateFailed => 'Update failed. Try again.';

  @override
  String get updateInstallPermission =>
      'Allow installing apps from this source to continue.';

  @override
  String get patchTitle => 'Update Ready to Install';

  @override
  String get patchBody =>
      'The app update has been downloaded. Restart the app to continue.';

  @override
  String get patchAppVersion => 'App version';

  @override
  String get patchCurrent => 'Current patch';

  @override
  String get patchNext => 'New patch';

  @override
  String get patchNone => 'No patch';

  @override
  String get patchUnknown => '-';

  @override
  String get patchRestartButton => 'Restart Now';

  @override
  String get patchReopenApp =>
      'Close the app and open it again to install the update.';

  @override
  String get patchRestartFailed =>
      'The app could not restart. Close the app and open it again.';

  @override
  String get languageTitle => 'Choose Language';

  @override
  String get languageSubtitle =>
      'You can change it later in Profile or on the sign-in page.';

  @override
  String get languageSetting => 'Language';

  @override
  String get languageNameId => 'Bahasa Indonesia';

  @override
  String get languageNameEn => 'English';
}
