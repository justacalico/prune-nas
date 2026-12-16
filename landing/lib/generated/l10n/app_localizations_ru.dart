// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get tagline => 'Более спокойный способ управлять TrueNAS';

  @override
  String get intro =>
      'Prune объединяет хранилище, общие папки, файлы, снимки, приложения и виртуальные машины в одном понятном локальном интерфейсе.';

  @override
  String get getStarted => 'Начать';

  @override
  String get openDemo => 'Открыть демо';

  @override
  String get download => 'Скачать';

  @override
  String get source => 'Исходный код';

  @override
  String get storageTitle => 'Хранилище без тайн';

  @override
  String get storageBody =>
      'Пулы, диски, проверки и снимки описаны обычным языком, а точные данные TrueNAS остаются рядом.';

  @override
  String get filesTitle => 'Понятные файлы и общие папки';

  @override
  String get filesBody =>
      'Создавайте папки, выбирайте права записи, открывайте доступ по SMB и перемещайте файлы в браузере.';

  @override
  String get appsTitle => 'Приложения и виртуальные машины';

  @override
  String get appsBody =>
      'Устанавливайте приложения каталога, следите за состоянием, открывайте интерфейсы и управляйте виртуальными машинами.';

  @override
  String get localTitle => 'Сначала локально';

  @override
  String get localBody =>
      'Никакой учётной записи Prune, проверки лицензии или облачного управления. Сервер остаётся вашим.';

  @override
  String get releaseNotes => 'Выпуски';

  @override
  String get theme => 'Тема';

  @override
  String get language => 'Язык';

  @override
  String get system => 'Системная';

  @override
  String get light => 'Светлая';

  @override
  String get dark => 'Тёмная';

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
  String get heroPool => 'Пул исправен';

  @override
  String get heroStorage => '18.4 ТБ свободно';

  @override
  String get heroSnapshots => 'Снимки актуальны';

  @override
  String get heroApps => '7 приложений работают';

  @override
  String get loadingReleases => 'Загрузка выпусков';

  @override
  String get noReleases => 'Выпуски пока недоступны.';
}
