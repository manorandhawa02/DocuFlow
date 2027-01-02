
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:open_filex/open_filex.dart';

import '../../core/services/document_storage_service.dart';
import '../../core/theme/app_colors.dart';

class ImageToPdfScreen extends StatefulWidget {
  const ImageToPdfScreen({super.key});

  @override
  State<ImageToPdfScreen> createState() => _ImageToPdfScreenState();
}

class _ImageToPdfScreenState extends State<ImageToPdfScreen> {
  final ImagePicker _picker = ImagePicker();
  final List<XFile> _images = [];

  String _pageSize = 'A4';
  String _orientation = 'Portrait';
  String _margin = 'Medium';

  bool _isGenerating = false;

  // --------------------------------------------------
  // IMAGE PICKER
  // --------------------------------------------------

  Future<void> _pickImages() async {
    if (_isGenerating) return;

    try {
      final selectedImages = await _picker.pickMultiImage(
        imageQuality: 90,
      );

      if (!mounted || selectedImages.isEmpty) return;

      setState(() {
        _images.addAll(selectedImages);
      });
    } catch (e) {
      _showMessage('Unable to select images: $e');
    }
  }

  // --------------------------------------------------
  // CAMERA
  // --------------------------------------------------

  Future<void> _captureImage() async {
    if (_isGenerating) return;

    try {
      final capturedImage = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
      );

      if (!mounted || capturedImage == null) return;

      setState(() {
        _images.add(capturedImage);
      });
    } catch (e) {
      _showMessage('Unable to capture image: $e');
    }
  }

  // --------------------------------------------------
  // REMOVE IMAGE
  // --------------------------------------------------

  void _removeImage(int index) {
    setState(() {
      _images.removeAt(index);
    });
  }

  // --------------------------------------------------
  // PAGE MARGIN
  // --------------------------------------------------

  double get _marginInPoints {
    switch (_margin) {
      case 'None':
        return 0;
      case 'Small':
        return 5 * 72 / 25.4;
      case 'Medium':
        return 12 * 72 / 25.4;
      case 'Large':
        return 20 * 72 / 25.4;
      default:
        return 12 * 72 / 25.4;
    }
  }

  // --------------------------------------------------
  // PAGE SIZE AND ORIENTATION
  // --------------------------------------------------

  PdfPageFormat _getPageFormat(img.Image decodedImage) {
    if (_pageSize == 'Fit to Image') {
      final width = decodedImage.width * 0.75;
      final height = decodedImage.height * 0.75;

      return PdfPageFormat(width, height);
    }

    PdfPageFormat format = _pageSize == 'Letter'
        ? PdfPageFormat.letter
        : PdfPageFormat.a4;

    if (_orientation == 'Landscape') {
      format = format.landscape;
    }

    return format;
  }

  // --------------------------------------------------
  // PDF GENERATION
  // --------------------------------------------------

  Future<void> _generatePdf() async {
    if (_images.isEmpty || _isGenerating) return;

    setState(() {
      _isGenerating = true;
    });

    try {
      final document = pw.Document();

      for (final imageFile in _images) {
        final imageBytes = await imageFile.readAsBytes();

        final decodedImage = img.decodeImage(imageBytes);

        if (decodedImage == null) {
          throw Exception('Unable to read image: ${imageFile.name}');
        }

        final pdfImage = pw.MemoryImage(imageBytes);
        final pageFormat = _getPageFormat(decodedImage);

        document.addPage(
          pw.Page(
            pageFormat: pageFormat,
            margin: pw.EdgeInsets.all(_marginInPoints),
            build: (context) {
              return pw.Center(
                child: pw.Image(
                  pdfImage,
                  fit: pw.BoxFit.contain,
                ),
              );
            },
          ),
        );
      }

      final now = DateTime.now();

      String twoDigits(int value) {
        return value.toString().padLeft(2, '0');
      }

      final fileName =
          'Image_to_PDF_${now.year}'
          '${twoDigits(now.month)}'
          '${twoDigits(now.day)}_'
          '${twoDigits(now.hour)}'
          '${twoDigits(now.minute)}'
          '${twoDigits(now.second)}.pdf';

      final outputFile = await DocumentStorageService.savePdf(
        fileName: fileName,
        bytes: await document.save(),
      );

      if (!mounted) return;

      _showMessage('PDF created successfully!');

      await OpenFilex.open(outputFile.path);
    } catch (e) {
      _showMessage('PDF generation failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // PAGE SETUP BOTTOM SHEET
  // --------------------------------------------------

  Future<void> _showPageSetup() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, updateSheet) {
            final colors = Theme.of(context).colorScheme;

            Widget settingOptions({
              required String title,
              required List<String> options,
              required String selected,
              required ValueChanged<String> onSelect,
            }) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: options.map((option) {
                      final isSelected = selected == option;

                      return ChoiceChip(
                        label: Text(option),
                        selected: isSelected,
                        onSelected: (_) {
                          setState(() {
                            onSelect(option);
                          });

                          updateSheet(() {});
                        },
                        selectedColor: AppColors.primary,
                        backgroundColor: colors.surfaceContainerHighest,
                        side: BorderSide(
                          color: isSelected
                              ? AppColors.primary
                              : colors.outline,
                        ),
                        labelStyle: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : colors.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              );
            }

            return Container(
              padding: EdgeInsets.fromLTRB(
                22,
                12,
                22,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 5,
                        decoration: BoxDecoration(
                          color: colors.outline,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Page Setup',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                          },
                          icon: Icon(
                            Icons.close,
                            color: colors.onSurface,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Customize how your PDF pages will look.',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 26),

                    settingOptions(
                      title: 'Page Size',
                      options: ['A4', 'Letter', 'Fit to Image'],
                      selected: _pageSize,
                      onSelect: (value) {
                        _pageSize = value;
                      },
                    ),

                    const SizedBox(height: 24),

                    settingOptions(
                      title: 'Orientation',
                      options: ['Portrait', 'Landscape'],
                      selected: _orientation,
                      onSelect: (value) {
                        _orientation = value;
                      },
                    ),

                    const SizedBox(height: 24),

                    settingOptions(
                      title: 'Margins',
                      options: ['None', 'Small', 'Medium', 'Large'],
                      selected: _margin,
                      onSelect: (value) {
                        _margin = value;
                      },
                    ),

                    const SizedBox(height: 28),

                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Apply Settings',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // --------------------------------------------------
  // SNACKBAR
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
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () {
            Navigator.of(context).pop();
          },
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text(
          'Create PDF',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Page Setup',
            onPressed: _showPageSetup,
            icon: const Icon(Icons.tune_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // DOCUMENT HEADER

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your document',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_images.length} pages selected',
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _showPageSetup,
                      icon: const Icon(Icons.tune, size: 17),
                      label: const Text('Page Setup'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        minimumSize: const Size(0, 50),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // CONFIGURATION CARD

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.outline),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.picture_as_pdf_outlined,
                        color: AppColors.primary,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'PDF Configuration',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: colors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '$_pageSize • $_orientation • $_margin margin',
                              style: TextStyle(
                                color: colors.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.check_circle,
                        color: AppColors.success,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // IMAGE PAGES

          Expanded(
            child: _images.isEmpty
                ? _buildEmptyState()
                : ReorderableListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    itemCount: _images.length,
                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        if (newIndex > oldIndex) {
                          newIndex--;
                        }

                        final image = _images.removeAt(oldIndex);
                        _images.insert(newIndex, image);
                      });
                    },
                    itemBuilder: (context, index) {
                      final image = _images[index];

                      return Container(
                        key: ValueKey(image.path),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: colors.outline),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.file(
                                  File(image.path),
                                  width: 76,
                                  height: 94,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Page ${index + 1}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                        color: colors.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      image.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: colors.onSurfaceVariant,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Hold and drag to reorder',
                                      style: TextStyle(
                                        color: colors.onSurfaceVariant,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove page',
                                onPressed: _isGenerating
                                    ? null
                                    : () => _removeImage(index),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                ),
                              ),
                              ReorderableDragStartListener(
                                index: index,
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Icon(
                                    Icons.drag_indicator,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // BOTTOM ACTIONS

          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(
                top: BorderSide(color: colors.outline),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isGenerating
                              ? null
                              : _captureImage,
                          icon: const Icon(
                            Icons.camera_alt_outlined,
                          ),
                          label: const Text('Camera'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            minimumSize: const Size(0, 50),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isGenerating
                              ? null
                              : _pickImages,
                          icon: const Icon(
                            Icons.add_photo_alternate_outlined,
                          ),
                          label: const Text('Add Images'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            minimumSize: const Size(0, 50),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: _images.isEmpty || _isGenerating
                          ? null
                          : _generatePdf,
                      icon: _isGenerating
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.picture_as_pdf),
                      label: Text(
                        _isGenerating
                            ? 'Creating your PDF...'
                            : 'Convert to PDF',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            AppColors.primary.withValues(alpha: 0.55),
                        disabledForegroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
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

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Icon(
                Icons.add_photo_alternate_outlined,
                size: 55,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Start your PDF',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add images from your gallery or capture '
              'new pages with your camera.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _isGenerating ? null : _pickImages,
              icon: const Icon(Icons.add_photo_alternate),
              label: const Text('Choose Images'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
