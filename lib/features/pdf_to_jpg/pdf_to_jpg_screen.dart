import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:pdfx/pdfx.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/services/document_storage_service.dart';

class PdfToJpgScreen extends StatefulWidget {
  const PdfToJpgScreen({super.key});

  @override
  State<PdfToJpgScreen> createState() => _PdfToJpgScreenState();
}

class _PdfToJpgScreenState extends State<PdfToJpgScreen> {
  File? _selectedPdf;
  List<File> _convertedImages = [];

  bool _isConverting = false;
  int _currentPage = 0;
  int _totalPages = 0;

  Future<void> _pickPdf() async {
    try {
      final pickedFile = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (pickedFile == null || pickedFile.path == null) return;

      if (!mounted) return;

      setState(() {
        _selectedPdf = File(pickedFile.path!);
        _convertedImages = [];
        _currentPage = 0;
        _totalPages = 0;
      });
    } catch (e) {
      _showMessage('Unable to select PDF: $e');
    }
  }

  Future<void> _convertPdf() async {
    if (_selectedPdf == null || _isConverting) return;

    PdfDocument? document;
    final List<File> generatedFiles = [];

    setState(() {
      _isConverting = true;
      _convertedImages = [];
      _currentPage = 0;
      _totalPages = 0;
    });

    try {
      document = await PdfDocument.openFile(_selectedPdf!.path);

      final pageCount = document.pagesCount;

      if (pageCount <= 0) {
        throw Exception('This PDF does not contain any pages.');
      }

      if (!mounted) return;

      setState(() {
        _totalPages = pageCount;
      });

      final baseDirectory = await DocumentStorageService.getDirectory();

      final outputDirectory = Directory(
        '${baseDirectory.path}/PDF_to_JPG',
      );

      if (!await outputDirectory.exists()) {
        await outputDirectory.create(recursive: true);
      }

      final originalName = _selectedPdf!.uri.pathSegments.last
          .replaceFirst(
            RegExp(r'\.pdf$', caseSensitive: false),
            '',
          )
          .replaceAll(RegExp(r'[^\w-]'), '_');

      final uniqueName =
          '${originalName}_${DateTime.now().millisecondsSinceEpoch}';

      for (int pageNumber = 1; pageNumber <= pageCount; pageNumber++) {
        if (!mounted) return;

        setState(() {
          _currentPage = pageNumber;
        });

        final page = await document.getPage(pageNumber);

        try {
          final scale = min(
            2.0,
            1800 / max(page.width, page.height),
          );

          final imageWidth = (page.width * scale).round().clamp(1, 2400);
          final imageHeight = (page.height * scale).round().clamp(1, 2400);

          final pageImage = await page.render(
            width: imageWidth.toDouble(),
            height: imageHeight.toDouble(),
            format: PdfPageImageFormat.jpeg,
            backgroundColor: '#FFFFFF',
          );

          if (pageImage == null) {
            throw Exception('Unable to render page $pageNumber.');
          }

          final imageFile = File(
            '${outputDirectory.path}/'
            '${uniqueName}_page_$pageNumber.jpg',
          );

          await imageFile.writeAsBytes(
            pageImage.bytes,
            flush: true,
          );

          generatedFiles.add(imageFile);
        } finally {
          await page.close();
        }
      }

      if (!mounted) return;

      setState(() {
        _convertedImages = generatedFiles;
      });

      _showSuccessDialog(generatedFiles.length);
    } catch (e) {
      for (final file in generatedFiles) {
        try {
          if (await file.exists()) {
            await file.delete();
          }
        } catch (_) {}
      }

      if (mounted) {
        _showMessage('Conversion failed: $e');
      }
    } finally {
      if (document != null) {
        try {
          await document.close();
        } catch (_) {}
      }

      if (mounted) {
        setState(() {
          _isConverting = false;
        });
      }
    }
  }

  Future<void> _shareImages() async {
    if (_convertedImages.isEmpty) return;

    try {
      await SharePlus.instance.share(
        ShareParams(
          title: 'Converted JPG Images',
          text: 'PDF pages converted to JPG images.',
          files: _convertedImages
              .map((file) => XFile(file.path))
              .toList(),
        ),
      );
    } catch (e) {
      _showMessage('Unable to share images: $e');
    }
  }

  void _showSuccessDialog(int count) {
    final colors = Theme.of(context).colorScheme;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.check_circle,
                color: colors.primary,
                size: 60,
              ),
              const SizedBox(height: 16),
              Text(
                'Conversion Complete!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$count JPG images saved successfully.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'PDF to JPG',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Convert PDF to Images',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Turn every page of your PDF into a high-quality JPG image.',
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 25),

              // PDF selection card

              InkWell(
                onTap: _isConverting ? null : _pickPdf,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: colors.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _selectedPdf == null
                            ? Icons.picture_as_pdf
                            : Icons.check_circle,
                        size: 55,
                        color: _selectedPdf == null
                            ? colors.primary
                            : Colors.green,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _selectedPdf == null
                            ? 'Select PDF File'
                            : 'PDF Selected',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        _selectedPdf?.path.split(
                              Platform.pathSeparator,
                            ).last ??
                            'Tap here to browse your files',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 15),
                      OutlinedButton.icon(
                        onPressed: _isConverting ? null : _pickPdf,
                        icon: const Icon(Icons.folder_open),
                        label: const Text('Browse Files'),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // Conversion progress

              if (_isConverting) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: colors.outline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Converting PDF...',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: _totalPages == 0
                            ? null
                            : _currentPage / _totalPages,
                        color: colors.primary,
                        backgroundColor: colors.outline,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Page $_currentPage of $_totalPages',
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Convert button

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _selectedPdf == null || _isConverting
                      ? null
                      : _convertPdf,
                  icon: _isConverting
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.image),
                  label: Text(
                    _isConverting ? 'Converting...' : 'Convert to JPG',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    disabledBackgroundColor: colors.primary.withValues(
                      alpha: 0.5,
                    ),
                    disabledForegroundColor: colors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 25),

              // Converted image previews

              if (_convertedImages.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Converted Images',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: colors.onSurface,
                      ),
                    ),
                    Text(
                      '${_convertedImages.length} pages',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),

                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _convertedImages.length,
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.78,
                  ),
                  itemBuilder: (context, index) {
                    final file = _convertedImages[index];

                    return Container(
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: colors.outline),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          Expanded(
                            child: Image.file(
                              file,
                              width: double.infinity,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) {
                                return Icon(
                                  Icons.broken_image,
                                  size: 40,
                                  color: colors.onSurfaceVariant,
                                );
                              },
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(9),
                            child: Column(
                              children: [
                                Text(
                                  'Page ${index + 1}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: colors.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _formatFileSize(file.lengthSync()),
                                  style: TextStyle(
                                    color: colors.onSurfaceVariant,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _shareImages,
                    icon: const Icon(Icons.share),
                    label: const Text(
                      'Share JPG Images',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF25845B),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}