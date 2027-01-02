
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart';
import 'package:pdf_manipulator/io.dart';

import '../../core/services/document_storage_service.dart';
import '../../core/theme/app_colors.dart';

enum CompressionLevel { high, medium, low }

class CompressPdfScreen extends StatefulWidget {
  const CompressPdfScreen({super.key});

  @override
  State<CompressPdfScreen> createState() => _CompressPdfScreenState();
}

class _CompressPdfScreenState extends State<CompressPdfScreen> {
  File? _selectedFile;
  CompressionLevel _selectedLevel = CompressionLevel.medium;

  bool _isCompressing = false;

  int? _originalSize;
  int? _compressedSize;
  String? _savedFileName;

  PdfImagePolicy get _imagePolicy {
    switch (_selectedLevel) {
      case CompressionLevel.high:
        return PdfImagePolicy.screen;
      case CompressionLevel.medium:
        return PdfImagePolicy.ebook;
      case CompressionLevel.low:
        return PdfImagePolicy.print;
    }
  }

  // --------------------------------------------------
  // PICK PDF
  // --------------------------------------------------

  Future<void> _pickPdf() async {
    if (_isCompressing) return;

    try {
      final pickedFile = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (pickedFile == null) return;

      final path = pickedFile.path;

      if (path == null || path.isEmpty) {
        _showMessage('Unable to access the selected PDF.');
        return;
      }

      final file = File(path);

      if (!await file.exists()) {
        _showMessage('Selected document no longer exists.');
        return;
      }

      if (!await _isValidPdf(file)) {
        _showMessage('Please select a valid PDF document.');
        return;
      }

      final fileSize = await file.length();

      if (!mounted) return;

      setState(() {
        _selectedFile = file;
        _originalSize = fileSize;
        _compressedSize = null;
        _savedFileName = null;
      });
    } catch (e) {
      _showMessage('Unable to select PDF: $e');
    }
  }

  // --------------------------------------------------
  // VALIDATE PDF
  // --------------------------------------------------

  Future<bool> _isValidPdf(File file) async {
    try {
      if (!await file.exists() || await file.length() < 5) {
        return false;
      }

      final handle = await file.open(mode: FileMode.read);

      List<int> header;

      try {
        header = await handle.read(1024);
      } finally {
        await handle.close();
      }

      return String.fromCharCodes(header).contains('%PDF-');
    } catch (_) {
      return false;
    }
  }

  // --------------------------------------------------
  // COMPRESS PDF
  // --------------------------------------------------

  Future<void> _compressPdf() async {
    final inputFile = _selectedFile;

    if (inputFile == null) {
      _showMessage('Please select a PDF first.');
      return;
    }

    if (_isCompressing) return;

    setState(() {
      _isCompressing = true;
      _savedFileName = null;
      _compressedSize = null;
    });

    Pdf? pdf;
    FileSink? outputSink;
    File? outputFile;

    try {
      if (!await inputFile.exists()) {
        throw Exception('The selected PDF could not be found.');
      }

      final originalSize = await inputFile.length();

      if (originalSize == 0 || !await _isValidPdf(inputFile)) {
        throw Exception('The selected file is not a valid PDF.');
      }

      final directory = await DocumentStorageService.getDirectory();

      final originalName = _sanitizeFileName(
        inputFile.uri.pathSegments.last.replaceFirst(
          RegExp(r'\.pdf$', caseSensitive: false),
          '',
        ),
      );

      // Generate a unique output filename.
      final outputName = await _getUniqueFileName(
        directory,
        '${originalName}_compressed.pdf',
      );

      outputFile = File('${directory.path}/$outputName');

      pdf = Pdf();

      final input = PdfFile(inputFile);

      outputSink = await FileSink.open(outputFile);

      await pdf.compress(
        input,
        outputSink,
        images: _imagePolicy,
      );

      await outputSink.close();
      outputSink = null;

      await pdf.dispose();
      pdf = null;

      // Verify the generated PDF.
      if (!await outputFile.exists()) {
        throw Exception('The compressed PDF was not created.');
      }

      final compressedSize = await outputFile.length();

      if (compressedSize == 0 ||
          !await _isValidPdf(outputFile)) {
        throw Exception('The generated PDF is invalid or empty.');
      }

      if (!mounted) return;

      setState(() {
        _originalSize = originalSize;
        _compressedSize = compressedSize;
        _savedFileName = outputName;
        _isCompressing = false;
      });

      _showSuccessDialog(
        outputName,
        originalSize,
        compressedSize,
      );
    } catch (e) {
      try {
        await outputSink?.close();
      } catch (_) {}

      try {
        await pdf?.dispose();
      } catch (_) {}

      if (outputFile != null && await outputFile.exists()) {
        try {
          await outputFile.delete();
        } catch (_) {}
      }

      if (!mounted) return;

      setState(() {
        _isCompressing = false;
      });

      _showMessage('Compression failed: $e');
    }
  }

  // --------------------------------------------------
  // FILE NAME
  // --------------------------------------------------

  String _sanitizeFileName(String name) {
    final cleaned = name.trim().replaceAll(
      RegExp(r'[\\/:*?"<>|]'),
      '_',
    );

    return cleaned.isEmpty ? 'Document' : cleaned;
  }

  Future<String> _getUniqueFileName(
    Directory directory,
    String originalName,
  ) async {
    final dotIndex = originalName.lastIndexOf('.');

    final baseName = originalName.substring(0, dotIndex);

    var candidate = originalName;
    var counter = 1;

    while (await File('${directory.path}/$candidate').exists()) {
      candidate = '$baseName ($counter).pdf';
      counter++;
    }

    return candidate;
  }

  // --------------------------------------------------
  // COMPRESSION RESULT TEXT
  // --------------------------------------------------

  String _getDifferenceText(int original, int compressed) {
    final difference = original - compressed;

    if (difference > 0) {
      return '${_formatSize(difference)} saved';
    }

    if (difference < 0) {
      return '${_formatSize(difference.abs())} larger';
    }

    return 'No size change';
  }

  // --------------------------------------------------
  // SUCCESS DIALOG
  // --------------------------------------------------

  void _showSuccessDialog(
    String fileName,
    int original,
    int compressed,
  ) {
    final colors = Theme.of(context).colorScheme;
    final difference = original - compressed;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 68,
                width: 68,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primary,
                  size: 40,
                ),
              ),
              const SizedBox(height: 17),
              Text(
                'Compression complete!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                fileName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 17),
              _resultRow('Original size', _formatSize(original)),
              _resultRow('New size', _formatSize(compressed)),
              _resultRow(
                difference > 0
                    ? 'Space saved'
                    : difference < 0
                        ? 'Size increased'
                        : 'Size difference',
                _getDifferenceText(original, compressed),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    Navigator.pop(context, true);
                  },
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --------------------------------------------------
  // RESULT ROW
  // --------------------------------------------------

  Widget _resultRow(String label, String value) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // FORMATTING
  // --------------------------------------------------

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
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

  // --------------------------------------------------
  // BUILD
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surfaceContainerLowest,
      appBar: AppBar(
        title: const Text(
          'Compress PDF',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildIntroCard(),
                    const SizedBox(height: 25),
                    _sectionHeading('Select document'),
                    const SizedBox(height: 13),
                    _buildFileSelector(),
                    const SizedBox(height: 26),
                    _sectionHeading('Compression level'),
                    const SizedBox(height: 7),
                    Text(
                      'Choose the balance between image quality and file size.',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 15),
                    _buildLevelCard(
                      CompressionLevel.high,
                      'High compression',
                      'Smaller files, lower image resolution',
                      Icons.compress_rounded,
                    ),
                    const SizedBox(height: 10),
                    _buildLevelCard(
                      CompressionLevel.medium,
                      'Medium compression',
                      'Balanced quality and file size',
                      Icons.tune_rounded,
                    ),
                    const SizedBox(height: 10),
                    _buildLevelCard(
                      CompressionLevel.low,
                      'Low compression',
                      'Higher image quality, larger files',
                      Icons.high_quality_rounded,
                    ),
                    const SizedBox(height: 24),
                    if (_compressedSize != null)
                      _buildPreviousResult(),
                  ],
                ),
              ),
            ),
            _buildBottomButton(),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeading(String title) {
    final colors = Theme.of(context).colorScheme;

    return Text(
      title,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: colors.onSurface,
      ),
    );
  }

  // --------------------------------------------------
  // INTRO CARD
  // --------------------------------------------------

  Widget _buildIntroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.primaryDark,
            AppColors.primary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(21),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.compress_rounded,
              color: Colors.white,
              size: 29,
            ),
          ),
          const SizedBox(height: 17),
          const Text(
            'Make PDFs smaller',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Optimize your PDF documents while keeping '
            'their content and layout.',
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // FILE SELECTOR
  // --------------------------------------------------

  Widget _buildFileSelector() {
    final file = _selectedFile;
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: _isCompressing ? null : _pickPdf,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: file == null
                ? colors.outline
                : AppColors.primary,
          ),
        ),
        child: Row(
          children: [
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.picture_as_pdf_rounded,
                color: AppColors.primary,
                size: 27,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    file == null
                        ? 'Choose a PDF document'
                        : file.uri.pathSegments.last,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    file == null
                        ? 'Tap to browse your device'
                        : _formatSize(_originalSize ?? 0),
                    style: TextStyle(
                      fontSize: 11,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.folder_open_rounded,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // COMPRESSION LEVEL
  // --------------------------------------------------

  Widget _buildLevelCard(
    CompressionLevel level,
    String title,
    String subtitle,
    IconData icon,
  ) {
    final selected = _selectedLevel == level;
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: _isCompressing
          ? null
          : () {
              setState(() {
                _selectedLevel = level;
                _compressedSize = null;
                _savedFileName = null;
              });
            },
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.10)
              : colors.surface,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : colors.outline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: AppColors.primary,
              size: 25,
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
                      fontWeight: FontWeight.w800,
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
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected
                  ? AppColors.primary
                  : colors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // PREVIOUS RESULT
  // --------------------------------------------------

  Widget _buildPreviousResult() {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: colors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Compression result',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          _resultRow(
            'Original',
            _formatSize(_originalSize ?? 0),
          ),
          _resultRow(
            'Compressed',
            _formatSize(_compressedSize ?? 0),
          ),
          _resultRow(
            'Size difference',
            _getDifferenceText(
              _originalSize ?? 0,
              _compressedSize ?? 0,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _savedFileName ?? '',
            style: TextStyle(
              fontSize: 11,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // BOTTOM BUTTON
  // --------------------------------------------------

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 13, 20, 18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.outline,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 53,
          child: ElevatedButton.icon(
            onPressed: _isCompressing ? null : _compressPdf,
            icon: _isCompressing
                ? const SizedBox(
                    height: 19,
                    width: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.compress_rounded),
            label: Text(
              _isCompressing
                  ? 'Compressing PDF...'
                  : 'Compress PDF',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.primary,
              disabledForegroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
