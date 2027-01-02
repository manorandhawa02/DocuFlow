
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_doc_scanner/flutter_doc_scanner.dart';

import '../../core/services/document_storage_service.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final FlutterDocScanner _scanner = FlutterDocScanner();

  bool _isScanning = false;
  int? _pageCount;
  String? _savedFileName;

  Future<void> _startScan() async {
    if (_isScanning) return;

    setState(() {
      _isScanning = true;
      _pageCount = null;
      _savedFileName = null;
    });

    try {
      final result = await _scanner.getScannedDocumentAsPdf(
        page: 20,
      );

      if (!mounted) return;

      if (result == null || result.pdfUri.isEmpty) {
        setState(() {
          _isScanning = false;
        });

        return;
      }

      final sourceFile = _getFileFromUri(result.pdfUri);

      if (!await sourceFile.exists()) {
        throw Exception(
          'The scanned PDF could not be found.',
        );
      }

      final pdfBytes = await sourceFile.readAsBytes();

      if (pdfBytes.isEmpty) {
        throw Exception(
          'The scanner returned an empty PDF.',
        );
      }

      // Save the scanned PDF in DocuFlow's document folder.
      final fileName =
          'Scanned_Document_${DateTime.now().millisecondsSinceEpoch}.pdf';

      final savedFile =
          await DocumentStorageService.savePdfWithUniqueName(
        fileName: fileName,
        bytes: pdfBytes,
      );

      if (!mounted) return;

      setState(() {
        _pageCount = result.pageCount;
        _savedFileName = savedFile.uri.pathSegments.last;
        _isScanning = false;
      });

      _showMessage('Scanned PDF saved successfully!');
    } on PlatformException catch (e) {
      if (!mounted) return;

      setState(() {
        _isScanning = false;
      });

      _showMessage(
        e.message ?? 'Document scanning was unsuccessful.',
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isScanning = false;
      });

      _showMessage(
        'Could not save scanned document: $e',
      );
    }
  }

  File _getFileFromUri(String pdfUri) {
    final uri = Uri.tryParse(pdfUri);

    if (uri == null) {
      throw Exception('Invalid PDF location returned by scanner.');
    }

    if (uri.scheme == 'file') {
      return File.fromUri(uri);
    }

    if (uri.scheme.isEmpty) {
      return File(pdfUri);
    }

    throw Exception(
      'Unsupported PDF location returned by scanner: ${uri.scheme}',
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

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Document Scanner',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Scan Your Documents',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                'Capture paper documents and turn them into digital PDFs.',
                style: TextStyle(
                  fontSize: 14,
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 28),

              // Scanner card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: colors.primary.withValues(alpha: 0.2),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      height: 105,
                      width: 105,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.09),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.document_scanner_outlined,
                        size: 55,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Smart Document Scanner',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      'Automatically detect document edges, crop pages, '
                      'and enhance scanned documents.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 25),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _isScanning ? null : _startScan,
                        icon: _isScanning
                            ? const SizedBox(
                                height: 19,
                                width: 19,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.camera_alt_outlined),
                        label: Text(
                          _isScanning
                              ? 'Opening Scanner...'
                              : 'Start Scanning',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colors.primary,
                          foregroundColor: colors.onPrimary,
                          disabledBackgroundColor:
                              colors.primary.withValues(alpha: 0.5),
                          disabledForegroundColor: colors.onPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // Scanning progress
              if (_isScanning)
                Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(
                        color: colors.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Processing and saving your document...',
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),

              // Scan completed
              if (_savedFileName != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.green.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: Colors.green,
                          ),
                          SizedBox(width: 9),
                          Text(
                            'Scan Completed',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Pages scanned: ${_pageCount ?? "Available"}',
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Saved PDF:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _savedFileName!,
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(
                            Icons.folder_open_outlined,
                            size: 18,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              'Your document is saved in DocuFlow Files.',
                              style: TextStyle(
                                color: colors.primary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 25),

              Text(
                'Scanner Features',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 14),

              _featureTile(
                Icons.crop_free,
                'Automatic Edge Detection',
                'Detect and crop document boundaries.',
              ),
              _featureTile(
                Icons.auto_awesome,
                'Image Enhancement',
                'Use the scanner filters to improve readability.',
              ),
              _featureTile(
                Icons.library_books_outlined,
                'Multi-page Scanning',
                'Scan up to 20 pages in one session.',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _featureTile(
    IconData icon,
    String title,
    String subtitle,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: colors.outline),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: colors.primary,
            size: 27,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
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
