// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Prune';

  @override
  String get appTagline => 'TrueNAS без лишней сложности';

  @override
  String get navDashboard => 'Панель';

  @override
  String get navStorage => 'Хранилище';

  @override
  String get navFolders => 'Папки';

  @override
  String get navFiles => 'Файлы';

  @override
  String get navSnapshots => 'Снимки';

  @override
  String get navBackups => 'Резервные копии';

  @override
  String get navApps => 'Приложения';

  @override
  String get navVms => 'ВМ';

  @override
  String get navActivity => 'Активность';

  @override
  String get navHealth => 'Состояние';

  @override
  String get navSettings => 'Настройки';

  @override
  String get noDataTitle => 'Пока ничего нет';

  @override
  String get noDataMessage =>
      'Подключитесь к TrueNAS или обновите состояние сервера.';

  @override
  String get activeAlerts => 'активных оповещений';

  @override
  String get view => 'Открыть';

  @override
  String get storagePools => 'Пулы хранения';

  @override
  String get healthy => 'исправно';

  @override
  String get totalStorage => 'Всего места';

  @override
  String get used => 'использовано';

  @override
  String get shares => 'Общие папки';

  @override
  String get appsLower => 'приложений';

  @override
  String get uptime => 'Время работы';

  @override
  String get noJobsRunning => 'Нет активных задач';

  @override
  String get runningJobs => 'задач выполняется';

  @override
  String get system => 'Система';

  @override
  String get cpu => 'ЦП';

  @override
  String get memory => 'Память';

  @override
  String get cores => 'ядер';

  @override
  String get storage => 'Хранилище';

  @override
  String get free => 'свободно';

  @override
  String get disks => 'Диски';

  @override
  String get installed => 'Установлено';

  @override
  String get inPools => 'В пулах';

  @override
  String get needsAttention => 'Требует внимания';

  @override
  String get storageSubtitle => 'Пулы, диски, состояние и ёмкость';

  @override
  String get createPool => 'Создать пул';

  @override
  String get name => 'Имя';

  @override
  String get raidLayout => 'Схема RAID';

  @override
  String get pools => 'Пулы';

  @override
  String get capacity => 'Ёмкость';

  @override
  String get lastScrub => 'Последняя проверка';

  @override
  String get scrubNow => 'Проверить сейчас';

  @override
  String get expandPool => 'Расширить пул';

  @override
  String get replaceDrive => 'Заменить диск';

  @override
  String get encryption => 'Шифрование';

  @override
  String get errors => 'Ошибки';

  @override
  String get enabled => 'Включено';

  @override
  String get disabled => 'Выключено';

  @override
  String get unused => 'Не используется';

  @override
  String get pool => 'Пул';

  @override
  String get foldersSubtitle => 'Общие папки, пользователи и доступ';

  @override
  String get newUser => 'Новый пользователь';

  @override
  String get newFolder => 'Новая папка';

  @override
  String get noFoldersTitle => 'Папок пока нет';

  @override
  String get noFoldersMessage =>
      'Создайте папку, чтобы делиться файлами с людьми и устройствами в сети.';

  @override
  String get publicFolder => 'Общедоступная папка';

  @override
  String get privateFolder => 'Личная папка';

  @override
  String get timeMachine => 'Time Machine';

  @override
  String get quota => 'Квота';

  @override
  String get path => 'Путь';

  @override
  String get permissions => 'Разрешения';

  @override
  String get readAccess => 'Чтение';

  @override
  String get writeAccess => 'Запись';

  @override
  String get edit => 'Изменить';

  @override
  String get browse => 'Открыть';

  @override
  String get downloadFromUrl => 'Скачать по ссылке';

  @override
  String get uploadFile => 'Загрузить файл';

  @override
  String get size => 'Размер';

  @override
  String get modified => 'Изменён';

  @override
  String get localImport => 'Импорт локальных файлов';

  @override
  String get connectInstructions => 'Инструкции подключения';

  @override
  String get url => 'Ссылка';

  @override
  String get snapshotsSubtitle =>
      'Восстановление наборов данных на момент времени';

  @override
  String get createSnapshot => 'Создать снимок';

  @override
  String get dataset => 'Набор данных';

  @override
  String get retention => 'Хранение';

  @override
  String get noSnapshotsTitle => 'Снимков пока нет';

  @override
  String get noSnapshotsMessage =>
      'Создавайте снимки, чтобы ошибки и вредоносные программы не стали постоянными.';

  @override
  String get recursive => 'Рекурсивный';

  @override
  String get rollback => 'Откатить';

  @override
  String get delete => 'Удалить';

  @override
  String get backupsSubtitle => 'Репликация и точки восстановления';

  @override
  String get newReplication => 'Новая репликация';

  @override
  String get noBackupsTitle => 'Задач резервного копирования нет';

  @override
  String get noBackupsMessage =>
      'Создайте задачу репликации для копирования важных данных в другой пул или на другой сервер.';

  @override
  String get source => 'Источник';

  @override
  String get target => 'Назначение';

  @override
  String get direction => 'Направление';

  @override
  String get transport => 'Транспорт';

  @override
  String get lastRun => 'Последний запуск';

  @override
  String get nextRun => 'Следующий запуск';

  @override
  String get restore => 'Восстановить';

  @override
  String get start => 'Запустить';

  @override
  String get appsSubtitle => 'Установка и управление приложениями';

  @override
  String get installApp => 'Установить приложение';

  @override
  String get noAppsTitle => 'Приложения не установлены';

  @override
  String get noAppsMessage =>
      'Устанавливайте приложения из каталога TrueNAS без ручной настройки портов, наборов данных и разрешений.';

  @override
  String get updateAvailableShort => 'Есть обновление';

  @override
  String get openWebUi => 'Открыть веб-интерфейс';

  @override
  String get stop => 'Остановить';

  @override
  String get updateApp => 'Обновить приложение';

  @override
  String get logs => 'Журналы';

  @override
  String get vmsSubtitle => 'Виртуальные машины на сервере';

  @override
  String get createVm => 'Создать ВМ';

  @override
  String get operatingSystem => 'Операционная система';

  @override
  String get cpus => 'Процессоры';

  @override
  String get noVmsTitle => 'Нет виртуальных машин';

  @override
  String get noVmsMessage =>
      'Создайте виртуальную машину для запуска другой операционной системы на этом сервере.';

  @override
  String get disk => 'Диск';

  @override
  String get autostart => 'Автозапуск';

  @override
  String get restart => 'Перезапустить';

  @override
  String get console => 'Консоль';

  @override
  String get clone => 'Клонировать';

  @override
  String get activitySubtitle =>
      'Задачи, оповещения и помощь с восстановлением';

  @override
  String get noActivityTitle => 'Нет активности';

  @override
  String get noActivityMessage =>
      'Задачи и оповещения появятся здесь, когда серверу потребуется внимание.';

  @override
  String get running => 'Выполняется';

  @override
  String get dismiss => 'Скрыть';

  @override
  String get healthSubtitle => 'Оборудование, диски, ИБП и диагностика';

  @override
  String get runDiagnostics => 'Запустить диагностику';

  @override
  String get network => 'Сеть';

  @override
  String get ups => 'ИБП';

  @override
  String get temperatures => 'Температуры';

  @override
  String get advisories => 'Рекомендации';

  @override
  String get noIssues => 'Проблем не найдено';

  @override
  String get settingsSubtitle => 'Параметры, безопасность и обновления';

  @override
  String get preferences => 'Параметры';

  @override
  String get theme => 'Тема';

  @override
  String get systemTheme => 'Системная';

  @override
  String get lightTheme => 'Светлая';

  @override
  String get darkTheme => 'Тёмная';

  @override
  String get oledTheme => 'OLED';

  @override
  String get language => 'Язык';

  @override
  String get systemDefault => 'Как в системе';

  @override
  String get advancedMode => 'Расширенный режим';

  @override
  String get advancedModeDescription =>
      'Показывать точные объекты TrueNAS, технические сведения и элементы восстановления.';

  @override
  String get server => 'Сервер';

  @override
  String get trueNasConnection => 'Подключение TrueNAS';

  @override
  String get serverAddress => 'Адрес сервера';

  @override
  String get pruneVersion => 'Версия Prune';

  @override
  String get unknown => 'Неизвестно';

  @override
  String get osUpdates => 'Обновления операционной системы';

  @override
  String get checkNow => 'Проверить';

  @override
  String get osUpdatesDescription =>
      'Prune проверяет поддерживаемый канал обновлений TrueNAS и предупреждает перед серьёзными обновлениями.';

  @override
  String get notifications => 'Уведомления';

  @override
  String get emailNotifications => 'Уведомления по почте';

  @override
  String get emailNotificationsDescription =>
      'Отправлять важные оповещения и завершённые задачи по электронной почте.';

  @override
  String get webhookNotifications => 'Уведомления через webhook';

  @override
  String get webhookNotificationsDescription =>
      'Отправлять оповещения в Discord, Slack, системы автоматизации или другой webhook.';

  @override
  String get configure => 'Настроить';

  @override
  String get pruneUpdates => 'Обновления Prune';

  @override
  String get checkForUpdates => 'Проверить обновления';

  @override
  String get updateNotChecked => 'Обновления ещё не проверялись.';

  @override
  String get updateCheckFailed => 'Не удалось проверить обновления.';

  @override
  String get upToDate => 'Актуальная версия';

  @override
  String get updateAvailable => 'Доступно обновление';

  @override
  String get viewRelease => 'Открыть выпуск';

  @override
  String get allReleases => 'Все выпуски';

  @override
  String get security => 'Безопасность';

  @override
  String get changePassword => 'Сменить пароль';

  @override
  String get enableMfa => 'Включить MFA';

  @override
  String get mfaDescription => 'Требовать временный код при входе.';

  @override
  String get setupTitle => 'Настройка Prune';

  @override
  String get setupIntro =>
      'Более простой центр управления для сервера TrueNAS.';

  @override
  String get connectTrueNAS => 'Подключение к TrueNAS';

  @override
  String get bootstrapExplanation =>
      'Введите данные администратора TrueNAS один раз. Prune использует их для создания собственного ограниченного подключения и не хранит пароль администратора.';

  @override
  String get certificateWarningTitle => 'Проверьте сертификат TrueNAS';

  @override
  String get certificateWarningBody =>
      'Prune не доверяет этому сертификату автоматически. Сравните отпечаток с данными сертификата в TrueNAS, прежде чем доверять ему.';

  @override
  String get certificateFingerprint => 'Отпечаток сертификата';

  @override
  String get trustCertificate =>
      'Я проверил отпечаток и доверяю этому сертификату';

  @override
  String get adminUser => 'Администратор';

  @override
  String get adminPassword => 'Пароль администратора';

  @override
  String get otpToken => 'Одноразовый пароль (если требуется)';

  @override
  String get connectionFailed =>
      'Не удалось подключиться. Проверьте адрес и учётные данные. Возможно, в адресе сервера нужно использовать https://.';

  @override
  String get validating => 'Проверка подключения';

  @override
  String get continueLabel => 'Продолжить';

  @override
  String get cancel => 'Отмена';

  @override
  String get save => 'Сохранить';

  @override
  String get username => 'Имя пользователя';

  @override
  String get password => 'Пароль';

  @override
  String get refresh => 'Обновить';

  @override
  String get signInTitle => 'Войти в Prune';

  @override
  String get signInIntro => 'Используйте локальную учётную запись Prune.';

  @override
  String get signIn => 'Войти';

  @override
  String get signInFailed => 'Неверное имя пользователя, пароль или код.';

  @override
  String get signOut => 'Выйти';

  @override
  String get currentPassword => 'Текущий пароль';

  @override
  String get newPassword => 'Новый пароль';

  @override
  String get mfaSetup => 'Настроить двухфакторный вход';

  @override
  String get mfaSecret =>
      'Добавьте этот секрет в приложение проверки и введите текущий код.';

  @override
  String get authenticationCode => 'Код проверки';

  @override
  String get enable => 'Включить';

  @override
  String get disableMfa => 'Отключить MFA';

  @override
  String get emailRecipient => 'Получатель email';

  @override
  String get webhookUrl => 'URL webhook';

  @override
  String get test => 'Проверить';

  @override
  String get confirmDestructiveTitle => 'Подтвердите разрушающее действие';

  @override
  String get confirmPoolBody =>
      'Создание пула сотрёт данные на выбранных дисках. Продолжить?';

  @override
  String get confirmRollbackBody =>
      'Откат уничтожит изменения, сделанные после этого снимка. Продолжить?';

  @override
  String get confirmSnapshotDeleteBody =>
      'Удалить этот снимок? Это действие нельзя отменить.';

  @override
  String get continueAction => 'Продолжить';

  @override
  String get confirmDuplicateSerialsBody =>
      'У выбранных дисков повторяются или отсутствуют серийные номера. Продолжайте, только если уверены, что выбраны правильные диски.';

  @override
  String get confirmVmDeleteBody =>
      'Удаление этой ВМ навсегда удалит все подключённые к ней виртуальные диски.';

  @override
  String get upsConfigured => 'ИБП настроен';

  @override
  String get upsNotConfigured => 'ИБП не настроен';

  @override
  String get noUpsConfigured =>
      'Подключите ИБП в TrueNAS, чтобы отслеживать события питания.';

  @override
  String get statusOnline => 'В сети';

  @override
  String get statusHealthy => 'Исправно';

  @override
  String get statusPassed => 'Пройдено';

  @override
  String get statusSuccess => 'Успешно';

  @override
  String get statusDegraded => 'Деградация';

  @override
  String get statusWarning => 'Предупреждение';

  @override
  String get statusPaused => 'Пауза';

  @override
  String get statusCritical => 'Критично';

  @override
  String get statusError => 'Ошибка';

  @override
  String get statusFaulted => 'Сбой';

  @override
  String get statusOffline => 'Не в сети';

  @override
  String get statusInfo => 'Информация';

  @override
  String get statusStopped => 'Остановлено';
}
