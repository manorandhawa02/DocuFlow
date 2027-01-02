
import 'dart:io';

import 'package:path_provider/path_provider.dart';

class DocumentStorageService {
  DocumentStorageService._();

  // Keep the existing folder name so previously generated PDFs
  // remain accessible.
  static const String folderName = 'Image to PDF Converter';

  static Future<Directory> getDirectory() async {
    final appDirectory = await getApplicationDocumentsDirectory();

    final directory = Directory('${appDirectory.path}/$folderName');

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    return directory;
  }

  static Future<File> savePdf({
    required String fileName,
    required List<int> bytes,
  }) async {
    final directory = await getDirectory();

    final file = File('${directory.path}/$fileName');

    return file.writeAsBytes(bytes, flush: true);
  }

  // Saves a PDF without overwriting an existing document.
  static Future<File> savePdfWithUniqueName({
    required String fileName,
    required List<int> bytes,
  }) async {
    final directory = await getDirectory();

    final safeName = fileName.replaceAll(
      RegExp(r'[\\/:*?"<>|]'),
      '_',
    );

    final pdfName = safeName.toLowerCase().endsWith('.pdf')
        ? safeName
        : '$safeName.pdf';

    final baseName = pdfName.substring(0, pdfName.length - 4);

    var candidate = File('${directory.path}/$pdfName');
    var counter = 1;

    while (await candidate.exists()) {
      candidate = File(
        '${directory.path}/${baseName}_$counter.pdf',
      );
      counter++;
    }

    return candidate.writeAsBytes(bytes, flush: true);
  }

  static Future<List<File>> getPdfFiles() async {
    final directory = await getDirectory();

    final entities = await directory.list(followLinks: false).toList();

    final files = entities
        .whereType<File>()
        .where((file) => file.path.toLowerCase().endsWith('.pdf'))
        .toList();

    files.sort((a, b) {
      return b.lastModifiedSync().compareTo(a.lastModifiedSync());
    });

    return files;
  }

  static Future<void> deletePdf(File file) async {
    if (await file.exists()) {
      await file.delete();
    }
  }
}
