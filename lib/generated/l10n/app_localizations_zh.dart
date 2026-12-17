// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Prune';

  @override
  String get appTagline => '让 TrueNAS 更简单';

  @override
  String get navDashboard => '仪表盘';

  @override
  String get navStorage => '存储';

  @override
  String get navFolders => '文件夹';

  @override
  String get navFiles => '文件';

  @override
  String get navSnapshots => '快照';

  @override
  String get navBackups => '备份';

  @override
  String get navApps => '应用';

  @override
  String get navVms => '虚拟机';

  @override
  String get navActivity => '活动';

  @override
  String get navHealth => '健康';

  @override
  String get navSettings => '设置';

  @override
  String get noDataTitle => '还没有内容';

  @override
  String get noDataMessage => '连接 TrueNAS 或刷新以加载服务器状态。';

  @override
  String get activeAlerts => '个活动警报';

  @override
  String get view => '查看';

  @override
  String get storagePools => '存储池';

  @override
  String get healthy => '健康';

  @override
  String get totalStorage => '总存储';

  @override
  String get used => '已用';

  @override
  String get shares => '共享';

  @override
  String get appsLower => '应用';

  @override
  String get uptime => '运行时间';

  @override
  String get noJobsRunning => '没有正在运行的任务';

  @override
  String get runningJobs => '个任务正在运行';

  @override
  String get system => '系统';

  @override
  String get cpu => 'CPU';

  @override
  String get memory => '内存';

  @override
  String get cores => '核心';

  @override
  String get storage => '存储';

  @override
  String get free => '可用';

  @override
  String get disks => '磁盘';

  @override
  String get installed => '已安装';

  @override
  String get inPools => '在池中';

  @override
  String get needsAttention => '需要注意';

  @override
  String get storageSubtitle => '存储池、磁盘、健康状态和容量';

  @override
  String get createPool => '创建存储池';

  @override
  String get name => '名称';

  @override
  String get raidLayout => 'RAID 布局';

  @override
  String get pools => '存储池';

  @override
  String get capacity => '容量';

  @override
  String get lastScrub => '上次擦洗';

  @override
  String get scrubNow => '立即擦洗';

  @override
  String get expandPool => '扩展存储池';

  @override
  String get replaceDrive => '更换磁盘';

  @override
  String get encryption => '加密';

  @override
  String get errors => '错误';

  @override
  String get enabled => '已启用';

  @override
  String get disabled => '已禁用';

  @override
  String get unused => '未使用';

  @override
  String get pool => '存储池';

  @override
  String get foldersSubtitle => '共享文件夹、用户和访问权限';

  @override
  String get newUser => '新建用户';

  @override
  String get newFolder => '新建文件夹';

  @override
  String get noFoldersTitle => '还没有文件夹';

  @override
  String get noFoldersMessage => '创建文件夹以与网络上的用户和设备共享文件。';

  @override
  String get publicFolder => '公共文件夹';

  @override
  String get privateFolder => '私有文件夹';

  @override
  String get timeMachine => '时间机器';

  @override
  String get quota => '配额';

  @override
  String get path => '路径';

  @override
  String get permissions => '权限';

  @override
  String get readAccess => '读取权限';

  @override
  String get writeAccess => '写入权限';

  @override
  String get edit => '编辑';

  @override
  String get browse => '浏览';

  @override
  String get downloadFromUrl => '从链接下载';

  @override
  String get uploadFile => '上传文件';

  @override
  String get size => '大小';

  @override
  String get modified => '修改时间';

  @override
  String get localImport => '导入本地文件';

  @override
  String get connectInstructions => '连接说明';

  @override
  String get url => '链接';

  @override
  String get snapshotsSubtitle => '数据集的时间点恢复';

  @override
  String get createSnapshot => '创建快照';

  @override
  String get dataset => '数据集';

  @override
  String get retention => '保留时间';

  @override
  String get noSnapshotsTitle => '还没有快照';

  @override
  String get noSnapshotsMessage => '创建快照，避免误操作和勒索软件造成永久损失。';

  @override
  String get recursive => '递归';

  @override
  String get rollback => '回滚';

  @override
  String get delete => '删除';

  @override
  String get backupsSubtitle => '复制和还原点';

  @override
  String get newReplication => '新建复制';

  @override
  String get noBackupsTitle => '还没有备份任务';

  @override
  String get noBackupsMessage => '创建复制任务，将重要数据集复制到另一个存储池或服务器。';

  @override
  String get source => '来源';

  @override
  String get target => '目标';

  @override
  String get direction => '方向';

  @override
  String get transport => '传输方式';

  @override
  String get lastRun => '上次运行';

  @override
  String get nextRun => '下次运行';

  @override
  String get restore => '还原';

  @override
  String get start => '启动';

  @override
  String get appsSubtitle => '安装和管理应用';

  @override
  String get installApp => '安装应用';

  @override
  String get noAppsTitle => '没有已安装的应用';

  @override
  String get noAppsMessage => '从 TrueNAS 目录安装应用，无需自己处理每个端口、数据集和权限。';

  @override
  String get updateAvailableShort => '有更新';

  @override
  String get openWebUi => '打开网页界面';

  @override
  String get stop => '停止';

  @override
  String get updateApp => '更新应用';

  @override
  String get logs => '日志';

  @override
  String get vmsSubtitle => '服务器上的虚拟机';

  @override
  String get createVm => '创建虚拟机';

  @override
  String get operatingSystem => '操作系统';

  @override
  String get cpus => 'CPU 数量';

  @override
  String get noVmsTitle => '没有虚拟机';

  @override
  String get noVmsMessage => '创建虚拟机，在此服务器上运行另一个操作系统。';

  @override
  String get disk => '磁盘';

  @override
  String get autostart => '自动启动';

  @override
  String get restart => '重启';

  @override
  String get console => '控制台';

  @override
  String get clone => '克隆';

  @override
  String get activitySubtitle => '任务、警报和恢复指导';

  @override
  String get noActivityTitle => '没有活动';

  @override
  String get noActivityMessage => '当服务器需要注意时，任务和警报会显示在这里。';

  @override
  String get running => '运行中';

  @override
  String get dismiss => '忽略';

  @override
  String get healthSubtitle => '硬件、驱动器、UPS 和诊断';

  @override
  String get runDiagnostics => '运行诊断';

  @override
  String get network => '网络';

  @override
  String get ups => 'UPS';

  @override
  String get temperatures => '温度';

  @override
  String get advisories => '建议';

  @override
  String get noIssues => '未发现问题';

  @override
  String get settingsSubtitle => '偏好设置、安全和更新';

  @override
  String get preferences => '偏好设置';

  @override
  String get theme => '主题';

  @override
  String get systemTheme => '跟随系统';

  @override
  String get lightTheme => '浅色';

  @override
  String get darkTheme => '深色';

  @override
  String get oledTheme => 'OLED';

  @override
  String get language => '语言';

  @override
  String get systemDefault => '系统默认';

  @override
  String get advancedMode => '高级模式';

  @override
  String get advancedModeDescription => '显示确切的 TrueNAS 对象、技术详情和恢复控制。';

  @override
  String get server => '服务器';

  @override
  String get trueNasConnection => 'TrueNAS 连接';

  @override
  String get serverAddress => '服务器地址';

  @override
  String get pruneVersion => 'Prune 版本';

  @override
  String get unknown => '未知';

  @override
  String get osUpdates => '操作系统更新';

  @override
  String get checkNow => '立即检查';

  @override
  String get osUpdatesDescription => 'Prune 会检查受支持的 TrueNAS 更新通道，并在有影响的升级前提醒你。';

  @override
  String get notifications => '通知';

  @override
  String get emailNotifications => '电子邮件通知';

  @override
  String get emailNotificationsDescription => '通过电子邮件发送严重警报和已完成的任务。';

  @override
  String get webhookNotifications => 'Webhook 通知';

  @override
  String get webhookNotificationsDescription =>
      '将警报发布到 Discord、Slack、自动化系统或其他 Webhook。';

  @override
  String get configure => '配置';

  @override
  String get pruneUpdates => 'Prune 更新';

  @override
  String get checkForUpdates => '检查更新';

  @override
  String get updateNotChecked => '尚未检查更新。';

  @override
  String get updateCheckFailed => '更新检查失败。';

  @override
  String get upToDate => '已是最新';

  @override
  String get updateAvailable => '有可用更新';

  @override
  String get viewRelease => '查看版本';

  @override
  String get allReleases => '所有版本';

  @override
  String get security => '安全';

  @override
  String get changePassword => '修改密码';

  @override
  String get enableMfa => '启用 MFA';

  @override
  String get mfaDescription => '登录时要求输入基于时间的验证码。';

  @override
  String get setupTitle => '设置 Prune';

  @override
  String get setupIntro => '为你的 TrueNAS 服务器提供更简单的控制台。';

  @override
  String get connectTrueNAS => '连接 TrueNAS';

  @override
  String get bootstrapExplanation =>
      '只需输入一次 TrueNAS 管理员信息。Prune 会用它创建自己的受限连接，不会保留你的管理员密码。';

  @override
  String get certificateWarningTitle => '检查 TrueNAS 证书';

  @override
  String get certificateWarningBody =>
      'Prune 不会自动信任此证书。请先在 TrueNAS 的证书详情中核对此指纹。';

  @override
  String get certificateFingerprint => '证书指纹';

  @override
  String get trustCertificate => '我已核对指纹并信任此证书';

  @override
  String get adminUser => '管理员用户';

  @override
  String get adminPassword => '管理员密码';

  @override
  String get otpToken => '一次性密码（如需要）';

  @override
  String get connectionFailed => '无法连接。请检查地址和凭据。服务器地址可能需要使用 https://。';

  @override
  String get validating => '正在检查连接';

  @override
  String get continueLabel => '继续';

  @override
  String get cancel => '取消';

  @override
  String get save => '保存';

  @override
  String get username => '用户名';

  @override
  String get password => '密码';

  @override
  String get refresh => '刷新';

  @override
  String get signInTitle => '登录 Prune';

  @override
  String get signInIntro => '使用本地 Prune 账户。';

  @override
  String get signIn => '登录';

  @override
  String get signInFailed => '用户名、密码或验证码不正确。';

  @override
  String get signOut => '退出登录';

  @override
  String get currentPassword => '当前密码';

  @override
  String get newPassword => '新密码';

  @override
  String get mfaSetup => '设置两步登录';

  @override
  String get mfaSecret => '把这个密钥添加到验证器应用，然后输入当前验证码。';

  @override
  String get authenticationCode => '验证码';

  @override
  String get enable => '启用';

  @override
  String get disableMfa => '停用 MFA';

  @override
  String get emailRecipient => '电子邮件收件人';

  @override
  String get webhookUrl => 'Webhook 地址';

  @override
  String get test => '测试';

  @override
  String get confirmDestructiveTitle => '确认破坏性操作';

  @override
  String get confirmPoolBody => '创建存储池会擦除所选磁盘。继续吗？';

  @override
  String get confirmRollbackBody => '回滚会销毁此快照之后的更改。继续吗？';

  @override
  String get confirmSnapshotDeleteBody => '删除此快照吗？此操作无法撤销。';

  @override
  String get continueAction => '继续';

  @override
  String get confirmDuplicateSerialsBody => '所选磁盘的序列号重复或缺失。只有确认这些磁盘正确无误时才继续。';

  @override
  String get confirmVmDeleteBody => '删除此虚拟机会永久删除连接到它的每个虚拟磁盘。';

  @override
  String get upsConfigured => '已配置 UPS';

  @override
  String get upsNotConfigured => '未配置 UPS';

  @override
  String get noUpsConfigured => '在 TrueNAS 中连接 UPS 后即可监控电源事件。';

  @override
  String get statusOnline => '在线';

  @override
  String get statusHealthy => '健康';

  @override
  String get statusPassed => '已通过';

  @override
  String get statusSuccess => '成功';

  @override
  String get statusDegraded => '降级';

  @override
  String get statusWarning => '警告';

  @override
  String get statusPaused => '已暂停';

  @override
  String get statusCritical => '严重';

  @override
  String get statusError => '错误';

  @override
  String get statusFaulted => '故障';

  @override
  String get statusOffline => '离线';

  @override
  String get statusInfo => '信息';

  @override
  String get statusStopped => '已停止';
}
