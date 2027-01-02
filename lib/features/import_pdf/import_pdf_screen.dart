
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/services/document_storage_service.dart';
import '../../core/theme/app_colors.dart';

class ImportPdfScreen extends StatefulWidget {
  const ImportPdfScreen({super.key});

  @override
  State<ImportPdfScreen> createState() => _ImportPdfScreenState();
}

class _ImportPdfScreenState extends State<ImportPdfScreen> {
  bool _isImporting = false;
  String? _lastImportedFile;

  // --------------------------------------------------
  // PICK AND IMPORT PDF
  // --------------------------------------------------

  Future<void> _pickAndImportPdf() async {
    if (_isImporting) return;

    setState(() {
      _isImporting = true;
    });

    try {
      final pickedFile = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (pickedFile == null) return;

      final filePath = pickedFile.path;

      if (filePath == null || filePath.isEmpty) {
        _showMessage('Unable to access the selected PDF.');
        return;
      }

      final sourceFile = File(filePath);

      if (!await sourceFile.exists()) {
        _showMessage('Selected document could not be found.');
        return;
      }

      if (!pickedFile.name.toLowerCase().endsWith('.pdf')) {
        _showMessage('Please select a valid PDF document.');
        return;
      }

      final isValidPdf = await _isValidPdf(sourceFile);

      if (!isValidPdf) {
        _showMessage('The selected file is not a valid PDF.');
        return;
      }

      final directory = await DocumentStorageService.getDirectory();

      final safeName = _sanitizeFileName(pickedFile.name);

      final uniqueName = await _getUniqueFileName(
        directory,
        safeName,
      );

      final destinationFile = File(
        '${directory.path}/$uniqueName',
      );

      await sourceFile.copy(destinationFile.path);

      if (!mounted) return;

      setState(() {
        _lastImportedFile = uniqueName;
      });

      _showMessage('PDF imported successfully.');
    } catch (e) {
      _showMessage('Unable to import PDF: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isImporting = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // VALIDATE PDF
  // --------------------------------------------------

  Future<bool> _isValidPdf(File file) async {
    try {
      if (await file.length() < 5) {
        return false;
      }

      final handle = await file.open(mode: FileMode.read);

      List<int> header;

      try {
        header = await handle.read(1024);
      } finally {
        await handle.close();
      }

      final headerText = String.fromCharCodes(header);

      return headerText.contains('%PDF-');
    } catch (_) {
      return false;
    }
  }

  // --------------------------------------------------
  // SANITIZE FILE NAME
  // --------------------------------------------------

  String _sanitizeFileName(String name) {
    final cleaned = name.trim().replaceAll(
      RegExp(r'[\\/:*?"<>|]'),
      '_',
    );

    if (cleaned.isEmpty) {
      return 'Imported_Document.pdf';
    }

    if (!cleaned.toLowerCase().endsWith('.pdf')) {
      return '$cleaned.pdf';
    }

    return cleaned;
  }

  // --------------------------------------------------
  // GENERATE UNIQUE FILE NAME
  // --------------------------------------------------

  Future<String> _getUniqueFileName(
    Directory directory,
    String originalName,
  ) async {
    final dotIndex = originalName.lastIndexOf('.');

    final baseName = dotIndex > 0
        ? originalName.substring(0, dotIndex)
        : originalName;

    final extension = dotIndex > 0
        ? originalName.substring(dotIndex)
        : '.pdf';

    String candidate = originalName;
    int counter = 1;

    while (await File('${directory.path}/$candidate').exists()) {
      candidate = '$baseName ($counter)$extension';
      counter++;
    }

    return candidate;
  }

  // --------------------------------------------------
  // SHOW MESSAGE
  // --------------------------------------------------

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // --------------------------------------------------
  // BUILD SCREEN
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surfaceContainerLowest,
      appBar: AppBar(
        title: const Text(
          'Import PDF',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // INTRODUCTION CARD

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: colors.outline),
                ),
                child: Column(
                  children: [
                    Container(
                      height: 88,
                      width: 88,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Icon(
                        Icons.picture_as_pdf_rounded,
                        size: 48,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Bring your PDFs into DocuFlow',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      'Select an existing PDF document from '
                      'your device and save it to your '
                      'DocuFlow document library.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              Text(
                'How it works',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: colors.onSurface,
                ),
              ),

              const SizedBox(height: 15),

              _buildInfoTile(
                Icons.folder_open_rounded,
                'Choose a PDF',
                'Browse documents stored on your device.',
              ),

              _buildInfoTile(
                Icons.verified_outlined,
                'Validate document',
                'Check that the selected file is a PDF.',
              ),

              _buildInfoTile(
                Icons.save_alt_rounded,
                'Save to DocuFlow',
                'Keep your imported document in My Documents.',
              ),

              const SizedBox(height: 15),

              if (_lastImportedFile != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.30),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Imported: $_lastImportedFile',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const Spacer(),

              // IMPORT BUTTON

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _isImporting
                      ? null
                      : _pickAndImportPdf,
                  icon: _isImporting
                      ? const SizedBox(
                          height: 19,
                          width: 19,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.file_open_rounded),
                  label: Text(
                    _isImporting
                        ? 'Importing PDF...'
                        : 'Choose PDF to Import',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                        AppColors.primary.withValues(alpha: 0.55),
                    disabledForegroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              Center(
                child: Text(
                  'Your original document will remain on your device.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // INFORMATION TILE
  // --------------------------------------------------

  Widget _buildInfoTile(
    IconData icon,
    String title,
    String subtitle,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.outline),
            ),
            child: Icon(
              icon,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
