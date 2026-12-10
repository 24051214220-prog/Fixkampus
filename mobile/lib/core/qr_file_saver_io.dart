import 'dart:io';
import 'dart:typed_data';

Future<String> saveQrPngFile(Uint8List bytes, String fileName) async {
  final downloadDir = Directory('/storage/emulated/0/Download');
  if (Platform.isAndroid && await downloadDir.exists()) {
    final file = File('${downloadDir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return 'Download/$fileName';
  }
  final file = File('${Directory.systemTemp.path}${Platform.pathSeparator}$fileName');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
