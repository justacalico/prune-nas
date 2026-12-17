import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ga.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('en', 'GB'),
    Locale('ga'),
    Locale('ru'),
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en_GB, this message translates to:
  /// **'Prune'**
  String get appTitle;

  /// No description provided for @appTagline.
  ///
  /// In en_GB, this message translates to:
  /// **'TrueNAS, made simple'**
  String get appTagline;

  /// No description provided for @navDashboard.
  ///
  /// In en_GB, this message translates to:
  /// **'Dashboard'**
  String get navDashboard;

  /// No description provided for @navStorage.
  ///
  /// In en_GB, this message translates to:
  /// **'Storage'**
  String get navStorage;

  /// No description provided for @navFolders.
  ///
  /// In en_GB, this message translates to:
  /// **'Folders'**
  String get navFolders;

  /// No description provided for @navFiles.
  ///
  /// In en_GB, this message translates to:
  /// **'Files'**
  String get navFiles;

  /// No description provided for @navSnapshots.
  ///
  /// In en_GB, this message translates to:
  /// **'Snapshots'**
  String get navSnapshots;

  /// No description provided for @navBackups.
  ///
  /// In en_GB, this message translates to:
  /// **'Backups'**
  String get navBackups;

  /// No description provided for @navApps.
  ///
  /// In en_GB, this message translates to:
  /// **'Apps'**
  String get navApps;

  /// No description provided for @navVms.
  ///
  /// In en_GB, this message translates to:
  /// **'VMs'**
  String get navVms;

  /// No description provided for @navActivity.
  ///
  /// In en_GB, this message translates to:
  /// **'Activity'**
  String get navActivity;

  /// No description provided for @navHealth.
  ///
  /// In en_GB, this message translates to:
  /// **'Health'**
  String get navHealth;

  /// No description provided for @navSettings.
  ///
  /// In en_GB, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @noDataTitle.
  ///
  /// In en_GB, this message translates to:
  /// **'Nothing to show yet'**
  String get noDataTitle;

  /// No description provided for @noDataMessage.
  ///
  /// In en_GB, this message translates to:
  /// **'Connect to TrueNAS or refresh to load the server state.'**
  String get noDataMessage;

  /// No description provided for @activeAlerts.
  ///
  /// In en_GB, this message translates to:
  /// **'active alerts'**
  String get activeAlerts;

  /// No description provided for @view.
  ///
  /// In en_GB, this message translates to:
  /// **'View'**
  String get view;

  /// No description provided for @storagePools.
  ///
  /// In en_GB, this message translates to:
  /// **'Storage pools'**
  String get storagePools;

  /// No description provided for @healthy.
  ///
  /// In en_GB, this message translates to:
  /// **'healthy'**
  String get healthy;

  /// No description provided for @totalStorage.
  ///
  /// In en_GB, this message translates to:
  /// **'Total storage'**
  String get totalStorage;

  /// No description provided for @used.
  ///
  /// In en_GB, this message translates to:
  /// **'used'**
  String get used;

  /// No description provided for @shares.
  ///
  /// In en_GB, this message translates to:
  /// **'Shares'**
  String get shares;

  /// No description provided for @appsLower.
  ///
  /// In en_GB, this message translates to:
  /// **'apps'**
  String get appsLower;

  /// No description provided for @uptime.
  ///
  /// In en_GB, this message translates to:
  /// **'Uptime'**
  String get uptime;

  /// No description provided for @noJobsRunning.
  ///
  /// In en_GB, this message translates to:
  /// **'No jobs running'**
  String get noJobsRunning;

  /// No description provided for @runningJobs.
  ///
  /// In en_GB, this message translates to:
  /// **'jobs running'**
  String get runningJobs;

  /// No description provided for @system.
  ///
  /// In en_GB, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @cpu.
  ///
  /// In en_GB, this message translates to:
  /// **'CPU'**
  String get cpu;

  /// No description provided for @memory.
  ///
  /// In en_GB, this message translates to:
  /// **'Memory'**
  String get memory;

  /// No description provided for @cores.
  ///
  /// In en_GB, this message translates to:
  /// **'cores'**
  String get cores;

  /// No description provided for @storage.
  ///
  /// In en_GB, this message translates to:
  /// **'Storage'**
  String get storage;

  /// No description provided for @free.
  ///
  /// In en_GB, this message translates to:
  /// **'free'**
  String get free;

  /// No description provided for @disks.
  ///
  /// In en_GB, this message translates to:
  /// **'Disks'**
  String get disks;

  /// No description provided for @installed.
  ///
  /// In en_GB, this message translates to:
  /// **'Installed'**
  String get installed;

  /// No description provided for @inPools.
  ///
  /// In en_GB, this message translates to:
  /// **'In pools'**
  String get inPools;

  /// No description provided for @needsAttention.
  ///
  /// In en_GB, this message translates to:
  /// **'Needs attention'**
  String get needsAttention;

  /// No description provided for @storageSubtitle.
  ///
  /// In en_GB, this message translates to:
  /// **'Pools, disks, health and capacity'**
  String get storageSubtitle;

  /// No description provided for @createPool.
  ///
  /// In en_GB, this message translates to:
  /// **'Create pool'**
  String get createPool;

  /// No description provided for @name.
  ///
  /// In en_GB, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @raidLayout.
  ///
  /// In en_GB, this message translates to:
  /// **'RAID layout'**
  String get raidLayout;

  /// No description provided for @pools.
  ///
  /// In en_GB, this message translates to:
  /// **'Pools'**
  String get pools;

  /// No description provided for @capacity.
  ///
  /// In en_GB, this message translates to:
  /// **'Capacity'**
  String get capacity;

  /// No description provided for @lastScrub.
  ///
  /// In en_GB, this message translates to:
  /// **'Last scrub'**
  String get lastScrub;

  /// No description provided for @scrubNow.
  ///
  /// In en_GB, this message translates to:
  /// **'Scrub now'**
  String get scrubNow;

  /// No description provided for @expandPool.
  ///
  /// In en_GB, this message translates to:
  /// **'Expand pool'**
  String get expandPool;

  /// No description provided for @replaceDrive.
  ///
  /// In en_GB, this message translates to:
  /// **'Replace drive'**
  String get replaceDrive;

  /// No description provided for @encryption.
  ///
  /// In en_GB, this message translates to:
  /// **'Encryption'**
  String get encryption;

  /// No description provided for @errors.
  ///
  /// In en_GB, this message translates to:
  /// **'Errors'**
  String get errors;

  /// No description provided for @enabled.
  ///
  /// In en_GB, this message translates to:
  /// **'Enabled'**
  String get enabled;

  /// No description provided for @disabled.
  ///
  /// In en_GB, this message translates to:
  /// **'Disabled'**
  String get disabled;

  /// No description provided for @unused.
  ///
  /// In en_GB, this message translates to:
  /// **'Unused'**
  String get unused;

  /// No description provided for @pool.
  ///
  /// In en_GB, this message translates to:
  /// **'Pool'**
  String get pool;

  /// No description provided for @foldersSubtitle.
  ///
  /// In en_GB, this message translates to:
  /// **'Shared folders, users and access'**
  String get foldersSubtitle;

  /// No description provided for @newUser.
  ///
  /// In en_GB, this message translates to:
  /// **'New user'**
  String get newUser;

  /// No description provided for @newFolder.
  ///
  /// In en_GB, this message translates to:
  /// **'New folder'**
  String get newFolder;

  /// No description provided for @noFoldersTitle.
  ///
  /// In en_GB, this message translates to:
  /// **'No folders yet'**
  String get noFoldersTitle;

  /// No description provided for @noFoldersMessage.
  ///
  /// In en_GB, this message translates to:
  /// **'Create a folder to share files with people and devices on your network.'**
  String get noFoldersMessage;

  /// No description provided for @publicFolder.
  ///
  /// In en_GB, this message translates to:
  /// **'Public folder'**
  String get publicFolder;

  /// No description provided for @privateFolder.
  ///
  /// In en_GB, this message translates to:
  /// **'Private folder'**
  String get privateFolder;

  /// No description provided for @timeMachine.
  ///
  /// In en_GB, this message translates to:
  /// **'Time Machine'**
  String get timeMachine;

  /// No description provided for @quota.
  ///
  /// In en_GB, this message translates to:
  /// **'Quota'**
  String get quota;

  /// No description provided for @path.
  ///
  /// In en_GB, this message translates to:
  /// **'Path'**
  String get path;

  /// No description provided for @permissions.
  ///
  /// In en_GB, this message translates to:
  /// **'Permissions'**
  String get permissions;

  /// No description provided for @readAccess.
  ///
  /// In en_GB, this message translates to:
  /// **'Read access'**
  String get readAccess;

  /// No description provided for @writeAccess.
  ///
  /// In en_GB, this message translates to:
  /// **'Write access'**
  String get writeAccess;

  /// No description provided for @edit.
  ///
  /// In en_GB, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @browse.
  ///
  /// In en_GB, this message translates to:
  /// **'Browse'**
  String get browse;

  /// No description provided for @downloadFromUrl.
  ///
  /// In en_GB, this message translates to:
  /// **'Download from URL'**
  String get downloadFromUrl;

  /// No description provided for @uploadFile.
  ///
  /// In en_GB, this message translates to:
  /// **'Upload file'**
  String get uploadFile;

  /// No description provided for @size.
  ///
  /// In en_GB, this message translates to:
  /// **'Size'**
  String get size;

  /// No description provided for @modified.
  ///
  /// In en_GB, this message translates to:
  /// **'Modified'**
  String get modified;

  /// No description provided for @localImport.
  ///
  /// In en_GB, this message translates to:
  /// **'Import local files'**
  String get localImport;

  /// No description provided for @connectInstructions.
  ///
  /// In en_GB, this message translates to:
  /// **'Connect instructions'**
  String get connectInstructions;

  /// No description provided for @url.
  ///
  /// In en_GB, this message translates to:
  /// **'URL'**
  String get url;

  /// No description provided for @snapshotsSubtitle.
  ///
  /// In en_GB, this message translates to:
  /// **'Point-in-time recovery for your datasets'**
  String get snapshotsSubtitle;

  /// No description provided for @createSnapshot.
  ///
  /// In en_GB, this message translates to:
  /// **'Create snapshot'**
  String get createSnapshot;

  /// No description provided for @dataset.
  ///
  /// In en_GB, this message translates to:
  /// **'Dataset'**
  String get dataset;

  /// No description provided for @retention.
  ///
  /// In en_GB, this message translates to:
  /// **'Retention'**
  String get retention;

  /// No description provided for @noSnapshotsTitle.
  ///
  /// In en_GB, this message translates to:
  /// **'No snapshots yet'**
  String get noSnapshotsTitle;

  /// No description provided for @noSnapshotsMessage.
  ///
  /// In en_GB, this message translates to:
  /// **'Create snapshots so mistakes and ransomware do not become permanent.'**
  String get noSnapshotsMessage;

  /// No description provided for @recursive.
  ///
  /// In en_GB, this message translates to:
  /// **'Recursive'**
  String get recursive;

  /// No description provided for @rollback.
  ///
  /// In en_GB, this message translates to:
  /// **'Rollback'**
  String get rollback;

  /// No description provided for @delete.
  ///
  /// In en_GB, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @backupsSubtitle.
  ///
  /// In en_GB, this message translates to:
  /// **'Replication and restore points'**
  String get backupsSubtitle;

  /// No description provided for @newReplication.
  ///
  /// In en_GB, this message translates to:
  /// **'New replication'**
  String get newReplication;

  /// No description provided for @noBackupsTitle.
  ///
  /// In en_GB, this message translates to:
  /// **'No backup jobs yet'**
  String get noBackupsTitle;

  /// No description provided for @noBackupsMessage.
  ///
  /// In en_GB, this message translates to:
  /// **'Create a replication job to copy important datasets to another pool or server.'**
  String get noBackupsMessage;

  /// No description provided for @source.
  ///
  /// In en_GB, this message translates to:
  /// **'Source'**
  String get source;

  /// No description provided for @target.
  ///
  /// In en_GB, this message translates to:
  /// **'Target'**
  String get target;

  /// No description provided for @direction.
  ///
  /// In en_GB, this message translates to:
  /// **'Direction'**
  String get direction;

  /// No description provided for @transport.
  ///
  /// In en_GB, this message translates to:
  /// **'Transport'**
  String get transport;

  /// No description provided for @lastRun.
  ///
  /// In en_GB, this message translates to:
  /// **'Last run'**
  String get lastRun;

  /// No description provided for @nextRun.
  ///
  /// In en_GB, this message translates to:
  /// **'Next run'**
  String get nextRun;

  /// No description provided for @restore.
  ///
  /// In en_GB, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @start.
  ///
  /// In en_GB, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @appsSubtitle.
  ///
  /// In en_GB, this message translates to:
  /// **'Install and manage applications'**
  String get appsSubtitle;

  /// No description provided for @installApp.
  ///
  /// In en_GB, this message translates to:
  /// **'Install app'**
  String get installApp;

  /// No description provided for @noAppsTitle.
  ///
  /// In en_GB, this message translates to:
  /// **'No apps installed'**
  String get noAppsTitle;

  /// No description provided for @noAppsMessage.
  ///
  /// In en_GB, this message translates to:
  /// **'Install apps from the TrueNAS catalog without working out every port, dataset and permission yourself.'**
  String get noAppsMessage;

  /// No description provided for @updateAvailableShort.
  ///
  /// In en_GB, this message translates to:
  /// **'Update available'**
  String get updateAvailableShort;

  /// No description provided for @openWebUi.
  ///
  /// In en_GB, this message translates to:
  /// **'Open web UI'**
  String get openWebUi;

  /// No description provided for @stop.
  ///
  /// In en_GB, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @updateApp.
  ///
  /// In en_GB, this message translates to:
  /// **'Update app'**
  String get updateApp;

  /// No description provided for @logs.
  ///
  /// In en_GB, this message translates to:
  /// **'Logs'**
  String get logs;

  /// No description provided for @vmsSubtitle.
  ///
  /// In en_GB, this message translates to:
  /// **'Virtual machines on your server'**
  String get vmsSubtitle;

  /// No description provided for @createVm.
  ///
  /// In en_GB, this message translates to:
  /// **'Create VM'**
  String get createVm;

  /// No description provided for @operatingSystem.
  ///
  /// In en_GB, this message translates to:
  /// **'Operating system'**
  String get operatingSystem;

  /// No description provided for @cpus.
  ///
  /// In en_GB, this message translates to:
  /// **'CPUs'**
  String get cpus;

  /// No description provided for @noVmsTitle.
  ///
  /// In en_GB, this message translates to:
  /// **'No virtual machines'**
  String get noVmsTitle;

  /// No description provided for @noVmsMessage.
  ///
  /// In en_GB, this message translates to:
  /// **'Create a virtual machine to run another operating system on this server.'**
  String get noVmsMessage;

  /// No description provided for @disk.
  ///
  /// In en_GB, this message translates to:
  /// **'Disk'**
  String get disk;

  /// No description provided for @autostart.
  ///
  /// In en_GB, this message translates to:
  /// **'Autostart'**
  String get autostart;

  /// No description provided for @restart.
  ///
  /// In en_GB, this message translates to:
  /// **'Restart'**
  String get restart;

  /// No description provided for @console.
  ///
  /// In en_GB, this message translates to:
  /// **'Console'**
  String get console;

  /// No description provided for @clone.
  ///
  /// In en_GB, this message translates to:
  /// **'Clone'**
  String get clone;

  /// No description provided for @activitySubtitle.
  ///
  /// In en_GB, this message translates to:
  /// **'Jobs, alerts and recovery guidance'**
  String get activitySubtitle;

  /// No description provided for @noActivityTitle.
  ///
  /// In en_GB, this message translates to:
  /// **'No activity'**
  String get noActivityTitle;

  /// No description provided for @noActivityMessage.
  ///
  /// In en_GB, this message translates to:
  /// **'Jobs and alerts will appear here when the server needs your attention.'**
  String get noActivityMessage;

  /// No description provided for @running.
  ///
  /// In en_GB, this message translates to:
  /// **'Running'**
  String get running;

  /// No description provided for @dismiss.
  ///
  /// In en_GB, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @healthSubtitle.
  ///
  /// In en_GB, this message translates to:
  /// **'Hardware, drives, UPS and diagnostics'**
  String get healthSubtitle;

  /// No description provided for @runDiagnostics.
  ///
  /// In en_GB, this message translates to:
  /// **'Run diagnostics'**
  String get runDiagnostics;

  /// No description provided for @network.
  ///
  /// In en_GB, this message translates to:
  /// **'Network'**
  String get network;

  /// No description provided for @ups.
  ///
  /// In en_GB, this message translates to:
  /// **'UPS'**
  String get ups;

  /// No description provided for @temperatures.
  ///
  /// In en_GB, this message translates to:
  /// **'Temperatures'**
  String get temperatures;

  /// No description provided for @advisories.
  ///
  /// In en_GB, this message translates to:
  /// **'Advisories'**
  String get advisories;

  /// No description provided for @noIssues.
  ///
  /// In en_GB, this message translates to:
  /// **'No issues found'**
  String get noIssues;

  /// No description provided for @settingsSubtitle.
  ///
  /// In en_GB, this message translates to:
  /// **'Preferences, security and updates'**
  String get settingsSubtitle;

  /// No description provided for @preferences.
  ///
  /// In en_GB, this message translates to:
  /// **'Preferences'**
  String get preferences;

  /// No description provided for @theme.
  ///
  /// In en_GB, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @systemTheme.
  ///
  /// In en_GB, this message translates to:
  /// **'System'**
  String get systemTheme;

  /// No description provided for @lightTheme.
  ///
  /// In en_GB, this message translates to:
  /// **'Light'**
  String get lightTheme;

  /// No description provided for @darkTheme.
  ///
  /// In en_GB, this message translates to:
  /// **'Dark'**
  String get darkTheme;

  /// No description provided for @oledTheme.
  ///
  /// In en_GB, this message translates to:
  /// **'OLED'**
  String get oledTheme;

  /// No description provided for @language.
  ///
  /// In en_GB, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @systemDefault.
  ///
  /// In en_GB, this message translates to:
  /// **'System default'**
  String get systemDefault;

  /// No description provided for @advancedMode.
  ///
  /// In en_GB, this message translates to:
  /// **'Advanced mode'**
  String get advancedMode;

  /// No description provided for @advancedModeDescription.
  ///
  /// In en_GB, this message translates to:
  /// **'Show exact TrueNAS objects, technical details and recovery controls.'**
  String get advancedModeDescription;

  /// No description provided for @server.
  ///
  /// In en_GB, this message translates to:
  /// **'Server'**
  String get server;

  /// No description provided for @trueNasConnection.
  ///
  /// In en_GB, this message translates to:
  /// **'TrueNAS connection'**
  String get trueNasConnection;

  /// No description provided for @serverAddress.
  ///
  /// In en_GB, this message translates to:
  /// **'Server address'**
  String get serverAddress;

  /// No description provided for @pruneVersion.
  ///
  /// In en_GB, this message translates to:
  /// **'Prune version'**
  String get pruneVersion;

  /// No description provided for @unknown.
  ///
  /// In en_GB, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// No description provided for @osUpdates.
  ///
  /// In en_GB, this message translates to:
  /// **'Operating system updates'**
  String get osUpdates;

  /// No description provided for @checkNow.
  ///
  /// In en_GB, this message translates to:
  /// **'Check now'**
  String get checkNow;

  /// No description provided for @osUpdatesDescription.
  ///
  /// In en_GB, this message translates to:
  /// **'Prune checks the supported TrueNAS update train and warns before disruptive upgrades.'**
  String get osUpdatesDescription;

  /// No description provided for @notifications.
  ///
  /// In en_GB, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @emailNotifications.
  ///
  /// In en_GB, this message translates to:
  /// **'Email notifications'**
  String get emailNotifications;

  /// No description provided for @emailNotificationsDescription.
  ///
  /// In en_GB, this message translates to:
  /// **'Send critical alerts and completed jobs by email.'**
  String get emailNotificationsDescription;

  /// No description provided for @webhookNotifications.
  ///
  /// In en_GB, this message translates to:
  /// **'Webhook notifications'**
  String get webhookNotifications;

  /// No description provided for @webhookNotificationsDescription.
  ///
  /// In en_GB, this message translates to:
  /// **'Post alerts to Discord, Slack, automation systems or another webhook.'**
  String get webhookNotificationsDescription;

  /// No description provided for @configure.
  ///
  /// In en_GB, this message translates to:
  /// **'Configure'**
  String get configure;

  /// No description provided for @pruneUpdates.
  ///
  /// In en_GB, this message translates to:
  /// **'Prune updates'**
  String get pruneUpdates;

  /// No description provided for @checkForUpdates.
  ///
  /// In en_GB, this message translates to:
  /// **'Check for updates'**
  String get checkForUpdates;

  /// No description provided for @updateNotChecked.
  ///
  /// In en_GB, this message translates to:
  /// **'Updates have not been checked yet.'**
  String get updateNotChecked;

  /// No description provided for @updateCheckFailed.
  ///
  /// In en_GB, this message translates to:
  /// **'The update check failed.'**
  String get updateCheckFailed;

  /// No description provided for @upToDate.
  ///
  /// In en_GB, this message translates to:
  /// **'Up to date'**
  String get upToDate;

  /// No description provided for @updateAvailable.
  ///
  /// In en_GB, this message translates to:
  /// **'Update available'**
  String get updateAvailable;

  /// No description provided for @viewRelease.
  ///
  /// In en_GB, this message translates to:
  /// **'View release'**
  String get viewRelease;

  /// No description provided for @allReleases.
  ///
  /// In en_GB, this message translates to:
  /// **'All releases'**
  String get allReleases;

  /// No description provided for @security.
  ///
  /// In en_GB, this message translates to:
  /// **'Security'**
  String get security;

  /// No description provided for @changePassword.
  ///
  /// In en_GB, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @enableMfa.
  ///
  /// In en_GB, this message translates to:
  /// **'Enable MFA'**
  String get enableMfa;

  /// No description provided for @mfaDescription.
  ///
  /// In en_GB, this message translates to:
  /// **'Require a time-based code when signing in.'**
  String get mfaDescription;

  /// No description provided for @setupTitle.
  ///
  /// In en_GB, this message translates to:
  /// **'Set up Prune'**
  String get setupTitle;

  /// No description provided for @setupIntro.
  ///
  /// In en_GB, this message translates to:
  /// **'A simpler command deck for your TrueNAS server.'**
  String get setupIntro;

  /// No description provided for @connectTrueNAS.
  ///
  /// In en_GB, this message translates to:
  /// **'Connect to TrueNAS'**
  String get connectTrueNAS;

  /// No description provided for @bootstrapExplanation.
  ///
  /// In en_GB, this message translates to:
  /// **'Enter the TrueNAS administrator details once. Prune uses them to create its own limited connection and does not keep your admin password.'**
  String get bootstrapExplanation;

  /// No description provided for @certificateWarningTitle.
  ///
  /// In en_GB, this message translates to:
  /// **'Check the TrueNAS certificate'**
  String get certificateWarningTitle;

  /// No description provided for @certificateWarningBody.
  ///
  /// In en_GB, this message translates to:
  /// **'Prune does not trust this certificate automatically. Compare the fingerprint with the certificate details in TrueNAS before trusting it.'**
  String get certificateWarningBody;

  /// No description provided for @certificateFingerprint.
  ///
  /// In en_GB, this message translates to:
  /// **'Certificate fingerprint'**
  String get certificateFingerprint;

  /// No description provided for @trustCertificate.
  ///
  /// In en_GB, this message translates to:
  /// **'I checked the fingerprint and trust this certificate'**
  String get trustCertificate;

  /// No description provided for @adminUser.
  ///
  /// In en_GB, this message translates to:
  /// **'Administrator user'**
  String get adminUser;

  /// No description provided for @adminPassword.
  ///
  /// In en_GB, this message translates to:
  /// **'Administrator password'**
  String get adminPassword;

  /// No description provided for @otpToken.
  ///
  /// In en_GB, this message translates to:
  /// **'One-time passcode (if required)'**
  String get otpToken;

  /// No description provided for @connectionFailed.
  ///
  /// In en_GB, this message translates to:
  /// **'Could not connect. Check the address and credentials. You may need to use https:// in the server address.'**
  String get connectionFailed;

  /// No description provided for @validating.
  ///
  /// In en_GB, this message translates to:
  /// **'Checking connection'**
  String get validating;

  /// No description provided for @continueLabel.
  ///
  /// In en_GB, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @cancel.
  ///
  /// In en_GB, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en_GB, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @username.
  ///
  /// In en_GB, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @password.
  ///
  /// In en_GB, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @refresh.
  ///
  /// In en_GB, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @signInTitle.
  ///
  /// In en_GB, this message translates to:
  /// **'Sign in to Prune'**
  String get signInTitle;

  /// No description provided for @signInIntro.
  ///
  /// In en_GB, this message translates to:
  /// **'Use your local Prune account.'**
  String get signInIntro;

  /// No description provided for @signIn.
  ///
  /// In en_GB, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signInFailed.
  ///
  /// In en_GB, this message translates to:
  /// **'Incorrect username, password or code.'**
  String get signInFailed;

  /// No description provided for @signOut.
  ///
  /// In en_GB, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @currentPassword.
  ///
  /// In en_GB, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In en_GB, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @mfaSetup.
  ///
  /// In en_GB, this message translates to:
  /// **'Set up two-factor sign-in'**
  String get mfaSetup;

  /// No description provided for @mfaSecret.
  ///
  /// In en_GB, this message translates to:
  /// **'Add this secret to your authenticator app, then enter the current code.'**
  String get mfaSecret;

  /// No description provided for @authenticationCode.
  ///
  /// In en_GB, this message translates to:
  /// **'Authentication code'**
  String get authenticationCode;

  /// No description provided for @enable.
  ///
  /// In en_GB, this message translates to:
  /// **'Enable'**
  String get enable;

  /// No description provided for @disableMfa.
  ///
  /// In en_GB, this message translates to:
  /// **'Disable MFA'**
  String get disableMfa;

  /// No description provided for @emailRecipient.
  ///
  /// In en_GB, this message translates to:
  /// **'Email recipient'**
  String get emailRecipient;

  /// No description provided for @webhookUrl.
  ///
  /// In en_GB, this message translates to:
  /// **'Webhook URL'**
  String get webhookUrl;

  /// No description provided for @test.
  ///
  /// In en_GB, this message translates to:
  /// **'Test'**
  String get test;

  /// No description provided for @confirmDestructiveTitle.
  ///
  /// In en_GB, this message translates to:
  /// **'Confirm destructive action'**
  String get confirmDestructiveTitle;

  /// No description provided for @confirmPoolBody.
  ///
  /// In en_GB, this message translates to:
  /// **'Creating a pool erases the selected disks. Continue?'**
  String get confirmPoolBody;

  /// No description provided for @confirmRollbackBody.
  ///
  /// In en_GB, this message translates to:
  /// **'Rolling back destroys changes made after this snapshot. Continue?'**
  String get confirmRollbackBody;

  /// No description provided for @confirmSnapshotDeleteBody.
  ///
  /// In en_GB, this message translates to:
  /// **'Delete this snapshot? This cannot be undone.'**
  String get confirmSnapshotDeleteBody;

  /// No description provided for @continueAction.
  ///
  /// In en_GB, this message translates to:
  /// **'Continue'**
  String get continueAction;

  /// No description provided for @confirmDuplicateSerialsBody.
  ///
  /// In en_GB, this message translates to:
  /// **'The selected disks have duplicate or missing serial numbers. Only continue if you are certain they are the correct disks.'**
  String get confirmDuplicateSerialsBody;

  /// No description provided for @confirmVmDeleteBody.
  ///
  /// In en_GB, this message translates to:
  /// **'Deleting this VM permanently deletes every virtual disk attached to it.'**
  String get confirmVmDeleteBody;

  /// No description provided for @upsConfigured.
  ///
  /// In en_GB, this message translates to:
  /// **'UPS configured'**
  String get upsConfigured;

  /// No description provided for @upsNotConfigured.
  ///
  /// In en_GB, this message translates to:
  /// **'No UPS configured'**
  String get upsNotConfigured;

  /// No description provided for @noUpsConfigured.
  ///
  /// In en_GB, this message translates to:
  /// **'Connect a UPS in TrueNAS to monitor power events.'**
  String get noUpsConfigured;

  /// No description provided for @statusOnline.
  ///
  /// In en_GB, this message translates to:
  /// **'Online'**
  String get statusOnline;

  /// No description provided for @statusHealthy.
  ///
  /// In en_GB, this message translates to:
  /// **'Healthy'**
  String get statusHealthy;

  /// No description provided for @statusPassed.
  ///
  /// In en_GB, this message translates to:
  /// **'Passed'**
  String get statusPassed;

  /// No description provided for @statusSuccess.
  ///
  /// In en_GB, this message translates to:
  /// **'Success'**
  String get statusSuccess;

  /// No description provided for @statusDegraded.
  ///
  /// In en_GB, this message translates to:
  /// **'Degraded'**
  String get statusDegraded;

  /// No description provided for @statusWarning.
  ///
  /// In en_GB, this message translates to:
  /// **'Warning'**
  String get statusWarning;

  /// No description provided for @statusPaused.
  ///
  /// In en_GB, this message translates to:
  /// **'Paused'**
  String get statusPaused;

  /// No description provided for @statusCritical.
  ///
  /// In en_GB, this message translates to:
  /// **'Critical'**
  String get statusCritical;

  /// No description provided for @statusError.
  ///
  /// In en_GB, this message translates to:
  /// **'Error'**
  String get statusError;

  /// No description provided for @statusFaulted.
  ///
  /// In en_GB, this message translates to:
  /// **'Faulted'**
  String get statusFaulted;

  /// No description provided for @statusOffline.
  ///
  /// In en_GB, this message translates to:
  /// **'Offline'**
  String get statusOffline;

  /// No description provided for @statusInfo.
  ///
  /// In en_GB, this message translates to:
  /// **'Info'**
  String get statusInfo;

  /// No description provided for @statusStopped.
  ///
  /// In en_GB, this message translates to:
  /// **'Stopped'**
  String get statusStopped;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ga', 'ru', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'en':
      {
        switch (locale.countryCode) {
          case 'GB':
            return AppLocalizationsEnGb();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ga':
      return AppLocalizationsGa();
    case 'ru':
      return AppLocalizationsRu();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
