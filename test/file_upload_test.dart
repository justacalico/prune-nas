import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:file_picker_platform_interface/file_picker_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prune/api/demo_prune_api.dart';
import 'package:prune/api/models.dart';
import 'package:prune/prune_controller.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'test_harness.dart';

base class TestPlatformFile extends PlatformFile {
  TestPlatformFile(this.name, this.bytes);

  @override
  final String name;

  final Uint8List bytes;

  @override
  Uri get uri => Uri.file(name);

  @override
  XFile get xFile => XFile(name);

  @override
  int? lengthSync() => bytes.length;

  @override
  Future<int?> length() async => bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => bytes;

  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);
}

class TestFilePicker extends FilePickerPlatform {
  PlatformFile? file;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => file;
}

class RecordingUploadApi extends DemoPruneApi {
  final uploads = <String>[];

  @override
  Future<OperationResult> uploadFile(
    String path,
    String filename,
    List<int> bytes,
  ) async {
    uploads.add('$path/$filename:${bytes.length}');
    return const OperationResult(true, 'uploaded');
  }
}

void main() {
  test('file picker results become upload bytes', () async {
    final original = FilePickerPlatform.instance;
    final picker = TestFilePicker();
    FilePickerPlatform.instance = picker;
    addTearDown(() => FilePickerPlatform.instance = original);

    expect(await chooseUploadFile(), isNull);
    picker.file = TestPlatformFile('notes.txt', Uint8List.fromList([1, 2, 3]));
    final file = await chooseUploadFile();
    expect(file?.name, 'notes.txt');
    expect(file?.bytes, [1, 2, 3]);
  });

  test('selected files upload into the current directory', () async {
    final api = RecordingUploadApi();
    final controller = PruneController(
      api,
      uploadPicker: () async => PickedUpload('photo.jpg', [1, 2, 3, 4]),
    );
    final result = await controller.uploadSelectedFile();
    expect(result.ok, isTrue);
    expect(api.uploads, ['/mnt/tank/media/photo.jpg:4']);
  });

  test('file downloads use the backend download route', () async {
    final launcher = FakeUrlLauncher();
    UrlLauncherPlatform.instance = launcher;
    final controller = PruneController(const DemoPruneApi());
    await controller.downloadFile('/mnt/tank/media/a file.txt');
    expect(
      launcher.urls.single,
      contains('/api/files/download?path=%2Fmnt%2Ftank%2Fmedia%2Fa+file.txt'),
    );
  });
}
