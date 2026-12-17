// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Prune';

  @override
  String get appTagline => 'TrueNAS, made simple';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navStorage => 'Storage';

  @override
  String get navFolders => 'Folders';

  @override
  String get navFiles => 'Files';

  @override
  String get navSnapshots => 'Snapshots';

  @override
  String get navBackups => 'Backups';

  @override
  String get navApps => 'Apps';

  @override
  String get navVms => 'VMs';

  @override
  String get navActivity => 'Activity';

  @override
  String get navHealth => 'Health';

  @override
  String get navSettings => 'Settings';

  @override
  String get noDataTitle => 'Nothing to show yet';

  @override
  String get noDataMessage =>
      'Connect to TrueNAS or refresh to load the server state.';

  @override
  String get activeAlerts => 'active alerts';

  @override
  String get view => 'View';

  @override
  String get storagePools => 'Storage pools';

  @override
  String get healthy => 'healthy';

  @override
  String get totalStorage => 'Total storage';

  @override
  String get used => 'used';

  @override
  String get shares => 'Shares';

  @override
  String get appsLower => 'apps';

  @override
  String get uptime => 'Uptime';

  @override
  String get noJobsRunning => 'No jobs running';

  @override
  String get runningJobs => 'jobs running';

  @override
  String get system => 'System';

  @override
  String get cpu => 'CPU';

  @override
  String get memory => 'Memory';

  @override
  String get cores => 'cores';

  @override
  String get storage => 'Storage';

  @override
  String get free => 'free';

  @override
  String get disks => 'Disks';

  @override
  String get installed => 'Installed';

  @override
  String get inPools => 'In pools';

  @override
  String get needsAttention => 'Needs attention';

  @override
  String get storageSubtitle => 'Pools, disks, health and capacity';

  @override
  String get createPool => 'Create pool';

  @override
  String get name => 'Name';

  @override
  String get raidLayout => 'RAID layout';

  @override
  String get pools => 'Pools';

  @override
  String get capacity => 'Capacity';

  @override
  String get lastScrub => 'Last scrub';

  @override
  String get scrubNow => 'Scrub now';

  @override
  String get expandPool => 'Expand pool';

  @override
  String get replaceDrive => 'Replace drive';

  @override
  String get encryption => 'Encryption';

  @override
  String get errors => 'Errors';

  @override
  String get enabled => 'Enabled';

  @override
  String get disabled => 'Disabled';

  @override
  String get unused => 'Unused';

  @override
  String get pool => 'Pool';

  @override
  String get foldersSubtitle => 'Shared folders, users and access';

  @override
  String get newUser => 'New user';

  @override
  String get newFolder => 'New folder';

  @override
  String get noFoldersTitle => 'No folders yet';

  @override
  String get noFoldersMessage =>
      'Create a folder to share files with people and devices on your network.';

  @override
  String get publicFolder => 'Public folder';

  @override
  String get privateFolder => 'Private folder';

  @override
  String get timeMachine => 'Time Machine';

  @override
  String get quota => 'Quota';

  @override
  String get path => 'Path';

  @override
  String get permissions => 'Permissions';

  @override
  String get readAccess => 'Read access';

  @override
  String get writeAccess => 'Write access';

  @override
  String get edit => 'Edit';

  @override
  String get browse => 'Browse';

  @override
  String get downloadFromUrl => 'Download from URL';

  @override
  String get uploadFile => 'Upload file';

  @override
  String get size => 'Size';

  @override
  String get modified => 'Modified';

  @override
  String get localImport => 'Import local files';

  @override
  String get connectInstructions => 'Connect instructions';

  @override
  String get url => 'URL';

  @override
  String get snapshotsSubtitle => 'Point-in-time recovery for your datasets';

  @override
  String get createSnapshot => 'Create snapshot';

  @override
  String get dataset => 'Dataset';

  @override
  String get retention => 'Retention';

  @override
  String get noSnapshotsTitle => 'No snapshots yet';

  @override
  String get noSnapshotsMessage =>
      'Create snapshots so mistakes and ransomware do not become permanent.';

  @override
  String get recursive => 'Recursive';

  @override
  String get rollback => 'Rollback';

  @override
  String get delete => 'Delete';

  @override
  String get backupsSubtitle => 'Replication and restore points';

  @override
  String get newReplication => 'New replication';

  @override
  String get noBackupsTitle => 'No backup jobs yet';

  @override
  String get noBackupsMessage =>
      'Create a replication job to copy important datasets to another pool or server.';

  @override
  String get source => 'Source';

  @override
  String get target => 'Target';

  @override
  String get direction => 'Direction';

  @override
  String get transport => 'Transport';

  @override
  String get lastRun => 'Last run';

  @override
  String get nextRun => 'Next run';

  @override
  String get restore => 'Restore';

  @override
  String get start => 'Start';

  @override
  String get appsSubtitle => 'Install and manage applications';

  @override
  String get installApp => 'Install app';

  @override
  String get noAppsTitle => 'No apps installed';

  @override
  String get noAppsMessage =>
      'Install apps from the TrueNAS catalog without working out every port, dataset and permission yourself.';

  @override
  String get updateAvailableShort => 'Update available';

  @override
  String get openWebUi => 'Open web UI';

  @override
  String get stop => 'Stop';

  @override
  String get updateApp => 'Update app';

  @override
  String get logs => 'Logs';

  @override
  String get vmsSubtitle => 'Virtual machines on your server';

  @override
  String get createVm => 'Create VM';

  @override
  String get operatingSystem => 'Operating system';

  @override
  String get cpus => 'CPUs';

  @override
  String get noVmsTitle => 'No virtual machines';

  @override
  String get noVmsMessage =>
      'Create a virtual machine to run another operating system on this server.';

  @override
  String get disk => 'Disk';

  @override
  String get autostart => 'Autostart';

  @override
  String get restart => 'Restart';

  @override
  String get console => 'Console';

  @override
  String get clone => 'Clone';

  @override
  String get activitySubtitle => 'Jobs, alerts and recovery guidance';

  @override
  String get noActivityTitle => 'No activity';

  @override
  String get noActivityMessage =>
      'Jobs and alerts will appear here when the server needs your attention.';

  @override
  String get running => 'Running';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get healthSubtitle => 'Hardware, drives, UPS and diagnostics';

  @override
  String get runDiagnostics => 'Run diagnostics';

  @override
  String get network => 'Network';

  @override
  String get ups => 'UPS';

  @override
  String get temperatures => 'Temperatures';

  @override
  String get advisories => 'Advisories';

  @override
  String get noIssues => 'No issues found';

  @override
  String get settingsSubtitle => 'Preferences, security and updates';

  @override
  String get preferences => 'Preferences';

  @override
  String get theme => 'Theme';

  @override
  String get systemTheme => 'System';

  @override
  String get lightTheme => 'Light';

  @override
  String get darkTheme => 'Dark';

  @override
  String get oledTheme => 'OLED';

  @override
  String get language => 'Language';

  @override
  String get systemDefault => 'System default';

  @override
  String get advancedMode => 'Advanced mode';

  @override
  String get advancedModeDescription =>
      'Show exact TrueNAS objects, technical details and recovery controls.';

  @override
  String get server => 'Server';

  @override
  String get trueNasConnection => 'TrueNAS connection';

  @override
  String get serverAddress => 'Server address';

  @override
  String get pruneVersion => 'Prune version';

  @override
  String get unknown => 'Unknown';

  @override
  String get osUpdates => 'Operating system updates';

  @override
  String get checkNow => 'Check now';

  @override
  String get osUpdatesDescription =>
      'Prune checks the supported TrueNAS update train and warns before disruptive upgrades.';

  @override
  String get notifications => 'Notifications';

  @override
  String get emailNotifications => 'Email notifications';

  @override
  String get emailNotificationsDescription =>
      'Send critical alerts and completed jobs by email.';

  @override
  String get webhookNotifications => 'Webhook notifications';

  @override
  String get webhookNotificationsDescription =>
      'Post alerts to Discord, Slack, automation systems or another webhook.';

  @override
  String get configure => 'Configure';

  @override
  String get pruneUpdates => 'Prune updates';

  @override
  String get checkForUpdates => 'Check for updates';

  @override
  String get updateNotChecked => 'Updates have not been checked yet.';

  @override
  String get updateCheckFailed => 'The update check failed.';

  @override
  String get upToDate => 'Up to date';

  @override
  String get updateAvailable => 'Update available';

  @override
  String get viewRelease => 'View release';

  @override
  String get allReleases => 'All releases';

  @override
  String get security => 'Security';

  @override
  String get changePassword => 'Change password';

  @override
  String get enableMfa => 'Enable MFA';

  @override
  String get mfaDescription => 'Require a time-based code when signing in.';

  @override
  String get setupTitle => 'Set up Prune';

  @override
  String get setupIntro => 'A simpler command deck for your TrueNAS server.';

  @override
  String get connectTrueNAS => 'Connect to TrueNAS';

  @override
  String get bootstrapExplanation =>
      'Enter the TrueNAS administrator details once. Prune uses them to create its own limited connection and does not keep your admin password.';

  @override
  String get certificateWarningTitle => 'Check the TrueNAS certificate';

  @override
  String get certificateWarningBody =>
      'Prune does not trust this certificate automatically. Compare the fingerprint with the certificate details in TrueNAS before trusting it.';

  @override
  String get certificateFingerprint => 'Certificate fingerprint';

  @override
  String get trustCertificate =>
      'I checked the fingerprint and trust this certificate';

  @override
  String get adminUser => 'Administrator user';

  @override
  String get adminPassword => 'Administrator password';

  @override
  String get otpToken => 'One-time password (if required)';

  @override
  String get connectionFailed =>
      'Could not connect. Check the address and credentials. You may need to use https:// in the server address.';

  @override
  String get validating => 'Checking connection';

  @override
  String get continueLabel => 'Continue';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get username => 'Username';

  @override
  String get password => 'Password';

  @override
  String get refresh => 'Refresh';

  @override
  String get signInTitle => 'Sign in to Prune';

  @override
  String get signInIntro => 'Use your local Prune account.';

  @override
  String get signIn => 'Sign in';

  @override
  String get signInFailed => 'Incorrect username, password or code.';

  @override
  String get signOut => 'Sign out';

  @override
  String get currentPassword => 'Current password';

  @override
  String get newPassword => 'New password';

  @override
  String get mfaSetup => 'Set up two-factor sign-in';

  @override
  String get mfaSecret =>
      'Add this secret to your authenticator app, then enter the current code.';

  @override
  String get authenticationCode => 'Authentication code';

  @override
  String get enable => 'Enable';

  @override
  String get disableMfa => 'Disable MFA';

  @override
  String get emailRecipient => 'Email recipient';

  @override
  String get webhookUrl => 'Webhook URL';

  @override
  String get test => 'Test';

  @override
  String get confirmDestructiveTitle => 'Confirm destructive action';

  @override
  String get confirmPoolBody =>
      'Creating a pool erases the selected disks. Continue?';

  @override
  String get confirmRollbackBody =>
      'Rolling back destroys changes made after this snapshot. Continue?';

  @override
  String get confirmSnapshotDeleteBody =>
      'Delete this snapshot? This cannot be undone.';

  @override
  String get continueAction => 'Continue';

  @override
  String get confirmDuplicateSerialsBody =>
      'The selected disks have duplicate or missing serial numbers. Only continue if you are certain they are the correct disks.';

  @override
  String get confirmVmDeleteBody =>
      'Deleting this VM permanently deletes every virtual disk attached to it.';

  @override
  String get upsConfigured => 'UPS configured';

  @override
  String get upsNotConfigured => 'No UPS configured';

  @override
  String get noUpsConfigured =>
      'Connect a UPS in TrueNAS to monitor power events.';

  @override
  String get statusOnline => 'Online';

  @override
  String get statusHealthy => 'Healthy';

  @override
  String get statusPassed => 'Passed';

  @override
  String get statusSuccess => 'Success';

  @override
  String get statusDegraded => 'Degraded';

  @override
  String get statusWarning => 'Warning';

  @override
  String get statusPaused => 'Paused';

  @override
  String get statusCritical => 'Critical';

  @override
  String get statusError => 'Error';

  @override
  String get statusFaulted => 'Faulted';

  @override
  String get statusOffline => 'Offline';

  @override
  String get statusInfo => 'Info';

  @override
  String get statusStopped => 'Stopped';
}

/// The translations for English, as used in the United Kingdom (`en_GB`).
class AppLocalizationsEnGb extends AppLocalizationsEn {
  AppLocalizationsEnGb() : super('en_GB');

  @override
  String get appTitle => 'Prune';

  @override
  String get appTagline => 'TrueNAS, made simple';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navStorage => 'Storage';

  @override
  String get navFolders => 'Folders';

  @override
  String get navFiles => 'Files';

  @override
  String get navSnapshots => 'Snapshots';

  @override
  String get navBackups => 'Backups';

  @override
  String get navApps => 'Apps';

  @override
  String get navVms => 'VMs';

  @override
  String get navActivity => 'Activity';

  @override
  String get navHealth => 'Health';

  @override
  String get navSettings => 'Settings';

  @override
  String get noDataTitle => 'Nothing to show yet';

  @override
  String get noDataMessage =>
      'Connect to TrueNAS or refresh to load the server state.';

  @override
  String get activeAlerts => 'active alerts';

  @override
  String get view => 'View';

  @override
  String get storagePools => 'Storage pools';

  @override
  String get healthy => 'healthy';

  @override
  String get totalStorage => 'Total storage';

  @override
  String get used => 'used';

  @override
  String get shares => 'Shares';

  @override
  String get appsLower => 'apps';

  @override
  String get uptime => 'Uptime';

  @override
  String get noJobsRunning => 'No jobs running';

  @override
  String get runningJobs => 'jobs running';

  @override
  String get system => 'System';

  @override
  String get cpu => 'CPU';

  @override
  String get memory => 'Memory';

  @override
  String get cores => 'cores';

  @override
  String get storage => 'Storage';

  @override
  String get free => 'free';

  @override
  String get disks => 'Disks';

  @override
  String get installed => 'Installed';

  @override
  String get inPools => 'In pools';

  @override
  String get needsAttention => 'Needs attention';

  @override
  String get storageSubtitle => 'Pools, disks, health and capacity';

  @override
  String get createPool => 'Create pool';

  @override
  String get name => 'Name';

  @override
  String get raidLayout => 'RAID layout';

  @override
  String get pools => 'Pools';

  @override
  String get capacity => 'Capacity';

  @override
  String get lastScrub => 'Last scrub';

  @override
  String get scrubNow => 'Scrub now';

  @override
  String get expandPool => 'Expand pool';

  @override
  String get replaceDrive => 'Replace drive';

  @override
  String get encryption => 'Encryption';

  @override
  String get errors => 'Errors';

  @override
  String get enabled => 'Enabled';

  @override
  String get disabled => 'Disabled';

  @override
  String get unused => 'Unused';

  @override
  String get pool => 'Pool';

  @override
  String get foldersSubtitle => 'Shared folders, users and access';

  @override
  String get newUser => 'New user';

  @override
  String get newFolder => 'New folder';

  @override
  String get noFoldersTitle => 'No folders yet';

  @override
  String get noFoldersMessage =>
      'Create a folder to share files with people and devices on your network.';

  @override
  String get publicFolder => 'Public folder';

  @override
  String get privateFolder => 'Private folder';

  @override
  String get timeMachine => 'Time Machine';

  @override
  String get quota => 'Quota';

  @override
  String get path => 'Path';

  @override
  String get permissions => 'Permissions';

  @override
  String get readAccess => 'Read access';

  @override
  String get writeAccess => 'Write access';

  @override
  String get edit => 'Edit';

  @override
  String get browse => 'Browse';

  @override
  String get downloadFromUrl => 'Download from URL';

  @override
  String get uploadFile => 'Upload file';

  @override
  String get size => 'Size';

  @override
  String get modified => 'Modified';

  @override
  String get localImport => 'Import local files';

  @override
  String get connectInstructions => 'Connect instructions';

  @override
  String get url => 'URL';

  @override
  String get snapshotsSubtitle => 'Point-in-time recovery for your datasets';

  @override
  String get createSnapshot => 'Create snapshot';

  @override
  String get dataset => 'Dataset';

  @override
  String get retention => 'Retention';

  @override
  String get noSnapshotsTitle => 'No snapshots yet';

  @override
  String get noSnapshotsMessage =>
      'Create snapshots so mistakes and ransomware do not become permanent.';

  @override
  String get recursive => 'Recursive';

  @override
  String get rollback => 'Rollback';

  @override
  String get delete => 'Delete';

  @override
  String get backupsSubtitle => 'Replication and restore points';

  @override
  String get newReplication => 'New replication';

  @override
  String get noBackupsTitle => 'No backup jobs yet';

  @override
  String get noBackupsMessage =>
      'Create a replication job to copy important datasets to another pool or server.';

  @override
  String get source => 'Source';

  @override
  String get target => 'Target';

  @override
  String get direction => 'Direction';

  @override
  String get transport => 'Transport';

  @override
  String get lastRun => 'Last run';

  @override
  String get nextRun => 'Next run';

  @override
  String get restore => 'Restore';

  @override
  String get start => 'Start';

  @override
  String get appsSubtitle => 'Install and manage applications';

  @override
  String get installApp => 'Install app';

  @override
  String get noAppsTitle => 'No apps installed';

  @override
  String get noAppsMessage =>
      'Install apps from the TrueNAS catalog without working out every port, dataset and permission yourself.';

  @override
  String get updateAvailableShort => 'Update available';

  @override
  String get openWebUi => 'Open web UI';

  @override
  String get stop => 'Stop';

  @override
  String get updateApp => 'Update app';

  @override
  String get logs => 'Logs';

  @override
  String get vmsSubtitle => 'Virtual machines on your server';

  @override
  String get createVm => 'Create VM';

  @override
  String get operatingSystem => 'Operating system';

  @override
  String get cpus => 'CPUs';

  @override
  String get noVmsTitle => 'No virtual machines';

  @override
  String get noVmsMessage =>
      'Create a virtual machine to run another operating system on this server.';

  @override
  String get disk => 'Disk';

  @override
  String get autostart => 'Autostart';

  @override
  String get restart => 'Restart';

  @override
  String get console => 'Console';

  @override
  String get clone => 'Clone';

  @override
  String get activitySubtitle => 'Jobs, alerts and recovery guidance';

  @override
  String get noActivityTitle => 'No activity';

  @override
  String get noActivityMessage =>
      'Jobs and alerts will appear here when the server needs your attention.';

  @override
  String get running => 'Running';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get healthSubtitle => 'Hardware, drives, UPS and diagnostics';

  @override
  String get runDiagnostics => 'Run diagnostics';

  @override
  String get network => 'Network';

  @override
  String get ups => 'UPS';

  @override
  String get temperatures => 'Temperatures';

  @override
  String get advisories => 'Advisories';

  @override
  String get noIssues => 'No issues found';

  @override
  String get settingsSubtitle => 'Preferences, security and updates';

  @override
  String get preferences => 'Preferences';

  @override
  String get theme => 'Theme';

  @override
  String get systemTheme => 'System';

  @override
  String get lightTheme => 'Light';

  @override
  String get darkTheme => 'Dark';

  @override
  String get oledTheme => 'OLED';

  @override
  String get language => 'Language';

  @override
  String get systemDefault => 'System default';

  @override
  String get advancedMode => 'Advanced mode';

  @override
  String get advancedModeDescription =>
      'Show exact TrueNAS objects, technical details and recovery controls.';

  @override
  String get server => 'Server';

  @override
  String get trueNasConnection => 'TrueNAS connection';

  @override
  String get serverAddress => 'Server address';

  @override
  String get pruneVersion => 'Prune version';

  @override
  String get unknown => 'Unknown';

  @override
  String get osUpdates => 'Operating system updates';

  @override
  String get checkNow => 'Check now';

  @override
  String get osUpdatesDescription =>
      'Prune checks the supported TrueNAS update train and warns before disruptive upgrades.';

  @override
  String get notifications => 'Notifications';

  @override
  String get emailNotifications => 'Email notifications';

  @override
  String get emailNotificationsDescription =>
      'Send critical alerts and completed jobs by email.';

  @override
  String get webhookNotifications => 'Webhook notifications';

  @override
  String get webhookNotificationsDescription =>
      'Post alerts to Discord, Slack, automation systems or another webhook.';

  @override
  String get configure => 'Configure';

  @override
  String get pruneUpdates => 'Prune updates';

  @override
  String get checkForUpdates => 'Check for updates';

  @override
  String get updateNotChecked => 'Updates have not been checked yet.';

  @override
  String get updateCheckFailed => 'The update check failed.';

  @override
  String get upToDate => 'Up to date';

  @override
  String get updateAvailable => 'Update available';

  @override
  String get viewRelease => 'View release';

  @override
  String get allReleases => 'All releases';

  @override
  String get security => 'Security';

  @override
  String get changePassword => 'Change password';

  @override
  String get enableMfa => 'Enable MFA';

  @override
  String get mfaDescription => 'Require a time-based code when signing in.';

  @override
  String get setupTitle => 'Set up Prune';

  @override
  String get setupIntro => 'A simpler command deck for your TrueNAS server.';

  @override
  String get connectTrueNAS => 'Connect to TrueNAS';

  @override
  String get bootstrapExplanation =>
      'Enter the TrueNAS administrator details once. Prune uses them to create its own limited connection and does not keep your admin password.';

  @override
  String get certificateWarningTitle => 'Check the TrueNAS certificate';

  @override
  String get certificateWarningBody =>
      'Prune does not trust this certificate automatically. Compare the fingerprint with the certificate details in TrueNAS before trusting it.';

  @override
  String get certificateFingerprint => 'Certificate fingerprint';

  @override
  String get trustCertificate =>
      'I checked the fingerprint and trust this certificate';

  @override
  String get adminUser => 'Administrator user';

  @override
  String get adminPassword => 'Administrator password';

  @override
  String get otpToken => 'One-time passcode (if required)';

  @override
  String get connectionFailed =>
      'Could not connect. Check the address and credentials. You may need to use https:// in the server address.';

  @override
  String get validating => 'Checking connection';

  @override
  String get continueLabel => 'Continue';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get username => 'Username';

  @override
  String get password => 'Password';

  @override
  String get refresh => 'Refresh';

  @override
  String get signInTitle => 'Sign in to Prune';

  @override
  String get signInIntro => 'Use your local Prune account.';

  @override
  String get signIn => 'Sign in';

  @override
  String get signInFailed => 'Incorrect username, password or code.';

  @override
  String get signOut => 'Sign out';

  @override
  String get currentPassword => 'Current password';

  @override
  String get newPassword => 'New password';

  @override
  String get mfaSetup => 'Set up two-factor sign-in';

  @override
  String get mfaSecret =>
      'Add this secret to your authenticator app, then enter the current code.';

  @override
  String get authenticationCode => 'Authentication code';

  @override
  String get enable => 'Enable';

  @override
  String get disableMfa => 'Disable MFA';

  @override
  String get emailRecipient => 'Email recipient';

  @override
  String get webhookUrl => 'Webhook URL';

  @override
  String get test => 'Test';

  @override
  String get confirmDestructiveTitle => 'Confirm destructive action';

  @override
  String get confirmPoolBody =>
      'Creating a pool erases the selected disks. Continue?';

  @override
  String get confirmRollbackBody =>
      'Rolling back destroys changes made after this snapshot. Continue?';

  @override
  String get confirmSnapshotDeleteBody =>
      'Delete this snapshot? This cannot be undone.';

  @override
  String get continueAction => 'Continue';

  @override
  String get confirmDuplicateSerialsBody =>
      'The selected disks have duplicate or missing serial numbers. Only continue if you are certain they are the correct disks.';

  @override
  String get confirmVmDeleteBody =>
      'Deleting this VM permanently deletes every virtual disk attached to it.';

  @override
  String get upsConfigured => 'UPS configured';

  @override
  String get upsNotConfigured => 'No UPS configured';

  @override
  String get noUpsConfigured =>
      'Connect a UPS in TrueNAS to monitor power events.';

  @override
  String get statusOnline => 'Online';

  @override
  String get statusHealthy => 'Healthy';

  @override
  String get statusPassed => 'Passed';

  @override
  String get statusSuccess => 'Success';

  @override
  String get statusDegraded => 'Degraded';

  @override
  String get statusWarning => 'Warning';

  @override
  String get statusPaused => 'Paused';

  @override
  String get statusCritical => 'Critical';

  @override
  String get statusError => 'Error';

  @override
  String get statusFaulted => 'Faulted';

  @override
  String get statusOffline => 'Offline';

  @override
  String get statusInfo => 'Info';

  @override
  String get statusStopped => 'Stopped';
}
