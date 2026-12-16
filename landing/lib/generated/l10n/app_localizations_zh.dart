// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get tagline => '更安静地管理 TrueNAS';

  @override
  String get intro => 'Prune 把存储、共享、文件、快照、应用和虚拟机放进一个清晰的本地界面。';

  @override
  String get getStarted => '开始使用';

  @override
  String get openDemo => '打开演示';

  @override
  String get download => '下载';

  @override
  String get source => '源代码';

  @override
  String get storageTitle => '存储不再神秘';

  @override
  String get storageBody => '存储池、磁盘、 scrub 和快照都用普通语言显示，准确的 TrueNAS 细节也始终在手边。';

  @override
  String get filesTitle => '容易理解的文件和共享';

  @override
  String get filesBody => '创建文件夹，选择谁可以写入，通过 SMB 共享，并在浏览器中移动文件。';

  @override
  String get appsTitle => '应用和虚拟机';

  @override
  String get appsBody => '安装目录应用，查看状态，打开界面，并在同一个控制台管理虚拟机。';

  @override
  String get localTitle => '本地优先';

  @override
  String get localBody => '不需要 Prune 账户、许可证检查或云端控制平面。服务器始终属于你。';

  @override
  String get releaseNotes => '发布版本';

  @override
  String get theme => '主题';

  @override
  String get language => '语言';

  @override
  String get system => '跟随系统';

  @override
  String get light => '浅色';

  @override
  String get dark => '深色';

  @override
  String get oled => 'OLED';

  @override
  String get english => 'English';

  @override
  String get traditionalEnglish => 'Traditional English';

  @override
  String get chinese => '简体中文';

  @override
  String get russian => 'Русский';

  @override
  String get irish => 'Gaeilge';

  @override
  String get heroPool => '存储池健康';

  @override
  String get heroStorage => '18.4 TB 可用';

  @override
  String get heroSnapshots => '快照已更新';

  @override
  String get heroApps => '7 个应用运行中';

  @override
  String get loadingReleases => '正在加载发布版本';

  @override
  String get noReleases => '还没有可用的发布版本。';
}
