import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart';
import 'package:pdf_manipulator/io.dart';

import '../../core/services/document_storage_service.dart';
import '../../core/theme/app_colors.dart';

class MergePdfScreen extends StatefulWidget {
  const MergePdfScreen({super.key});

  @override
  State<MergePdfScreen> createState() => _MergePdfScreenState();
}

class _MergePdfScreenState extends State<MergePdfScreen> {
  final List<File> _selectedFiles = [];

  final TextEditingController _nameController = TextEditingController(
    text: 'Merged_Document',
  );

  bool _isMerging = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // SELECT PDF FILES
  // --------------------------------------------------

  Future<void> _pickPdfFiles() async {
    if (_isMerging) return;

    try {
      final pickedFiles = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (pickedFiles.isEmpty) return;

      final newFiles = <File>[];

      for (final picked in pickedFiles) {
        final path = picked.path;

        if (path == null || path.isEmpty) continue;

        final file = File(path);

        if (!await file.exists()) continue;

        if (!await _isValidPdf(file)) continue;

        final alreadyAdded = _selectedFiles.any(
          (existing) => existing.path == file.path,
        );

        final addedInThisSelection = newFiles.any(
          (existing) => existing.path == file.path,
        );

        if (!alreadyAdded && !addedInThisSelection) {
          newFiles.add(file);
        }
      }

      if (!mounted) return;

      setState(() {
        _selectedFiles.addAll(newFiles);
      });

      if (newFiles.isEmpty) {
        _showMessage('No new valid PDF documents were selected.');
      } else {
        _showMessage('${newFiles.length} PDF(s) added.');
      }
    } catch (e) {
      _showMessage('Unable to select PDFs: $e');
    }
  }

  // --------------------------------------------------
  // VALIDATE PDF
  // --------------------------------------------------

  Future<bool> _isValidPdf(File file) async {
    try {
      if (await file.length() < 5) return false;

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
  // REMOVE PDF
  // --------------------------------------------------

  void _removeFile(int index) {
    setState(() {
      _selectedFiles.removeAt(index);
    });
  }

  // --------------------------------------------------
  // REORDER PDFS
  // --------------------------------------------------

  void _reorderFiles(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) {
        newIndex -= 1;
      }

      final file = _selectedFiles.removeAt(oldIndex);
      _selectedFiles.insert(newIndex, file);
    });
  }

  // --------------------------------------------------
  // MERGE PDFS
  // --------------------------------------------------

  Future<void> _mergePdfs() async {
    if (_isMerging) return;

    if (_selectedFiles.length < 2) {
      _showMessage('Please select at least two PDF documents.');
      return;
    }

    final enteredName = _nameController.text.trim();

    if (enteredName.isEmpty) {
      _showMessage('Please enter a name for the merged PDF.');
      return;
    }

    setState(() {
      _isMerging = true;
    });

    File? outputFile;
    FileSink? outputSink;
    Pdf? pdf;

    try {
      for (final file in _selectedFiles) {
        if (!await file.exists()) {
          throw Exception(
            '${file.uri.pathSegments.last} no longer exists.',
          );
        }
      }

      final directory = await DocumentStorageService.getDirectory();

      final safeName = _sanitizeFileName(enteredName);
      final uniqueName = await _getUniqueFileName(
        directory,
        '$safeName.pdf',
      );

      outputFile = File('${directory.path}/$uniqueName');

      final inputs = _selectedFiles.map((file) => PdfFile(file)).toList();

      pdf = Pdf();

      outputSink = await FileSink.open(outputFile);

      await pdf.merge(inputs, outputSink);

      await outputSink.close();
      outputSink = null;

      await pdf.dispose();
      pdf = null;

      if (!mounted) return;

      setState(() {
        _isMerging = false;
      });

      _showSuccessDialog(uniqueName);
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
        _isMerging = false;
      });

      _showMessage('Unable to merge PDFs: $e');
    }
  }

  // --------------------------------------------------
  // FILE NAME HELPERS
  // --------------------------------------------------

  String _sanitizeFileName(String name) {
    final cleaned = name.trim().replaceAll(
      RegExp(r'[\\/:*?"<>|]'),
      '_',
    );

    return cleaned.isEmpty ? 'Merged_Document' : cleaned;
  }

  Future<String> _getUniqueFileName(
    Directory directory,
    String originalName,
  ) async {
    final dotIndex = originalName.lastIndexOf('.');

    final baseName = originalName.substring(0, dotIndex);
    const extension = '.pdf';

    var candidate = originalName;
    var counter = 1;

    while (await File('${directory.path}/$candidate').exists()) {
      candidate = '$baseName ($counter)$extension';
      counter++;
    }

    return candidate;
  }

  // --------------------------------------------------
  // SUCCESS DIALOG
  // --------------------------------------------------

  void _showSuccessDialog(String fileName) {
    final colors = Theme.of(context).colorScheme;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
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
                  color: colors.primary.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  color: colors.primary,
                  size: 40,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'PDFs merged successfully!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                fileName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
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
  // MESSAGE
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
  // FILE SIZE
  // --------------------------------------------------

  String _formatSize(File file) {
    final bytes = file.lengthSync();

    if (bytes < 1024) {
      return '$bytes B';
    }

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  // --------------------------------------------------
  // BUILD SCREEN
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Merge PDF',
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

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Selected documents',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                        Text(
                          '${_selectedFiles.length} files',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 7),

                    Text(
                      'Drag documents to change their order.',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),

                    const SizedBox(height: 15),

                    if (_selectedFiles.isEmpty)
                      _buildEmptyState()
                    else
                      ReorderableListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        buildDefaultDragHandles: false,
                        itemCount: _selectedFiles.length,
                        onReorderItem: _reorderFiles,
                        itemBuilder: (context, index) {
                          final file = _selectedFiles[index];

                          return _buildFileCard(
                            file,
                            index,
                            key: ValueKey(file.path),
                          );
                        },
                      ),

                    const SizedBox(height: 18),

                    OutlinedButton.icon(
                      onPressed: _isMerging ? null : _pickPdfFiles,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add PDF Documents'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colors.primary,
                        minimumSize: const Size(double.infinity, 50),
                        side: BorderSide(color: colors.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                    ),

                    const SizedBox(height: 25),

                    Text(
                      'Output file name',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: colors.onSurface,
                      ),
                    ),

                    const SizedBox(height: 10),

                    TextField(
                      controller: _nameController,
                      enabled: !_isMerging,
                      decoration: InputDecoration(
                        hintText: 'Enter document name',
                        suffixText: '.pdf',
                        filled: true,
                        fillColor: colors.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 15,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: BorderSide(color: colors.outline),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: BorderSide(color: colors.outline),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: BorderSide(
                            color: colors.primary,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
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
              Icons.merge_type_rounded,
              color: Colors.white,
              size: 29,
            ),
          ),
          const SizedBox(height: 17),
          const Text(
            'Combine your PDFs',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Bring multiple documents together into one '
            'organized PDF. Choose their order before merging.',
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
  // EMPTY STATE
  // --------------------------------------------------

  Widget _buildEmptyState() {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 30,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: colors.outline),
      ),
      child: Column(
        children: [
          Container(
            height: 75,
            width: 75,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.09),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.picture_as_pdf_outlined,
              size: 37,
              color: colors.primary,
            ),
          ),
          const SizedBox(height: 15),
          Text(
            'No PDFs selected yet',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Add at least two PDF documents to combine them.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // FILE CARD
  // --------------------------------------------------

  Widget _buildFileCard(
    File file,
    int index, {
    required Key key,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      key: key,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: colors.outline),
      ),
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: index,
            child: Icon(
              Icons.drag_indicator_rounded,
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 10),
          Container(
            height: 43,
            width: 43,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              Icons.picture_as_pdf_rounded,
              color: colors.primary,
              size: 25,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.uri.pathSegments.last,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'PDF document • ${_formatSize(file)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove document',
            onPressed: _isMerging ? null : () => _removeFile(index),
            icon: const Icon(
              Icons.close_rounded,
              color: Colors.redAccent,
              size: 21,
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
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 13, 20, 18),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(color: colors.outline),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 53,
          child: ElevatedButton.icon(
            onPressed: _isMerging ? null : _mergePdfs,
            icon: _isMerging
                ? const SizedBox(
                    height: 19,
                    width: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.merge_type_rounded),
            label: Text(
              _isMerging ? 'Merging PDFs...' : 'Merge Documents',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
              disabledBackgroundColor: colors.primary,
              disabledForegroundColor: colors.onPrimary,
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