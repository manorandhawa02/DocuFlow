
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/services/document_storage_service.dart';
import '../../core/theme/app_colors.dart';

class FilesScreen extends StatefulWidget {
  const FilesScreen({super.key});

  @override
  FilesScreenState createState() => FilesScreenState();
}

class FilesScreenState extends State<FilesScreen> {
  String selectedTab = 'All';
  String searchQuery = '';

  List<File> files = [];
  Set<String> favoritePaths = {};

  bool isLoading = true;
  String? errorMessage;

  // --------------------------------------------------
  // INITIALIZATION
  // --------------------------------------------------

  @override
  void initState() {
    super.initState();
    _loadFiles();
  }

  // --------------------------------------------------
  // PUBLIC REFRESH METHOD
  // --------------------------------------------------

  Future<void> refresh() async {
    if (!mounted) return;
    await _loadFiles();
  }

  // --------------------------------------------------
  // LOAD DOCUMENTS
  // --------------------------------------------------

  Future<void> _loadFiles() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final directory = await DocumentStorageService.getDirectory();

      final favoritesFile = File(
        '${directory.path}/.docuflow_favorites.json',
      );

      if (await favoritesFile.exists()) {
        try {
          final content = await favoritesFile.readAsString();
          final decoded = jsonDecode(content);

          if (decoded is List) {
            favoritePaths = decoded.whereType<String>().toSet();
          }
        } catch (_) {
          favoritePaths = {};
        }
      } else {
        favoritePaths = {};
      }

      final loadedFiles = await DocumentStorageService.getPdfFiles();

      final existingPaths = loadedFiles.map((file) => file.path).toSet();

      favoritePaths.removeWhere(
        (path) => !existingPaths.contains(path),
      );

      await _saveFavorites();

      if (!mounted) return;

      setState(() {
        files = loadedFiles;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Unable to load documents: $e';
      });
    }
  }

  // --------------------------------------------------
  // SAVE FAVORITES
  // --------------------------------------------------

  Future<void> _saveFavorites() async {
    try {
      final directory = await DocumentStorageService.getDirectory();

      final favoritesFile = File(
        '${directory.path}/.docuflow_favorites.json',
      );

      await favoritesFile.writeAsString(
        jsonEncode(favoritePaths.toList()),
        flush: true,
      );
    } catch (e) {
      debugPrint('Unable to save favorites: $e');
    }
  }

  // --------------------------------------------------
  // TOGGLE FAVORITE
  // --------------------------------------------------

  Future<void> _toggleFavorite(File file) async {
    final path = file.path;

    setState(() {
      if (favoritePaths.contains(path)) {
        favoritePaths.remove(path);
      } else {
        favoritePaths.add(path);
      }
    });

    await _saveFavorites();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          favoritePaths.contains(path)
              ? 'Added to favorites'
              : 'Removed from favorites',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // --------------------------------------------------
  // OPEN PDF
  // --------------------------------------------------

  Future<void> _openFile(File file) async {
    try {
      if (!await file.exists()) {
        _showMessage('This document no longer exists.');
        await _loadFiles();
        return;
      }

      await OpenFilex.open(file.path);
    } catch (e) {
      _showMessage('Unable to open PDF: $e');
    }
  }

  // --------------------------------------------------
  // SHARE PDF
  // --------------------------------------------------

  Future<void> _shareFile(File file) async {
    try {
      if (!await file.exists()) {
        _showMessage('This document no longer exists.');
        await _loadFiles();
        return;
      }

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'Shared from DocuFlow',
        ),
      );
    } catch (e) {
      _showMessage('Unable to share PDF: $e');
    }
  }

  // --------------------------------------------------
  // DELETE PDF
  // --------------------------------------------------

  Future<void> _deleteFile(File file) async {
    final colors = Theme.of(context).colorScheme;

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: colors.surface,
          title: Text(
            'Delete document?',
            style: TextStyle(color: colors.onSurface),
          ),
          content: Text(
            'Are you sure you want to delete '
            '${file.uri.pathSegments.last}?',
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: TextButton.styleFrom(
                foregroundColor: Colors.red,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true) return;

    try {
      await DocumentStorageService.deletePdf(file);

      favoritePaths.remove(file.path);
      await _saveFavorites();

      await _loadFiles();

      if (!mounted) return;

      _showMessage('Document deleted successfully.');
    } catch (e) {
      _showMessage('Unable to delete document: $e');
    }
  }

  // --------------------------------------------------
  // FILTER DOCUMENTS
  // --------------------------------------------------

  List<File> get filteredFiles {
    final query = searchQuery.trim().toLowerCase();

    return files.where((file) {
      final name = file.uri.pathSegments.last.toLowerCase();

      final matchesSearch = name.contains(query);
      final isFavorite = favoritePaths.contains(file.path);

      final matchesTab =
          selectedTab == 'All' ||
          (selectedTab == 'Favorites' && isFavorite) ||
          (selectedTab == 'Recent' && _isRecent(file));

      return matchesSearch && matchesTab;
    }).toList();
  }

  bool _isRecent(File file) {
    final modified = file.lastModifiedSync();
    final difference = DateTime.now().difference(modified);

    return !difference.isNegative && difference.inDays < 7;
  }

  // --------------------------------------------------
  // FILE DATE
  // --------------------------------------------------

  String _formatDate(File file) {
    final date = file.lastModifiedSync();

    String twoDigits(int value) {
      return value.toString().padLeft(2, '0');
    }

    return '${twoDigits(date.day)}/'
        '${twoDigits(date.month)}/'
        '${date.year}';
  }

  // --------------------------------------------------
  // FILE SIZE
  // --------------------------------------------------

  String _formatFileSize(File file) {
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
    final visibleFiles = filteredFiles;

    return Scaffold(
      backgroundColor: colors.surfaceContainerLowest,
      appBar: AppBar(
        title: const Text(
          'My Documents',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh documents',
            onPressed: refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'All your documents in one place',
              style: TextStyle(
                fontSize: 13,
                color: colors.onSurfaceVariant,
              ),
            ),

            const SizedBox(height: 22),

            // SEARCH
            TextField(
              onChanged: (value) {
                setState(() {
                  searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search documents...',
                hintStyle: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 14,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: colors.onSurfaceVariant,
                ),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          setState(() {
                            searchQuery = '';
                          });
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
                filled: true,
                fillColor: colors.surface,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 15,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide(color: colors.outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide(color: colors.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.5,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 22),

            // FILTER TABS
            Row(
              children: ['All', 'Recent', 'Favorites'].map((tab) {
                final selected = selectedTab == tab;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedTab = tab;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : colors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : colors.outline,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          tab,
                          style: TextStyle(
                            color: selected
                                ? Colors.white
                                : colors.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 26),

            // SECTION HEADING
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Your Documents',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                Text(
                  '${visibleFiles.length} files',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // DOCUMENT LIST
            Expanded(
              child: _buildDocumentContent(visibleFiles),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // DOCUMENT CONTENT
  // --------------------------------------------------

  Widget _buildDocumentContent(List<File> visibleFiles) {
    final colors = Theme.of(context).colorScheme;

    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: Colors.redAccent,
            ),
            const SizedBox(height: 12),
            Text(
              errorMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurface),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: refresh,
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: refresh,
      child: visibleFiles.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: 400,
                  child: _buildEmptyState(),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: visibleFiles.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final file = visibleFiles[index];
                return _buildFileCard(file);
              },
            ),
    );
  }

  // --------------------------------------------------
  // FILE CARD
  // --------------------------------------------------

  Widget _buildFileCard(File file) {
    final colors = Theme.of(context).colorScheme;
    final isFavorite = favoritePaths.contains(file.path);

    return InkWell(
      onTap: () => _openFile(file),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.outline),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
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
                    file.uri.pathSegments.last,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${_formatDate(file)}  •  '
                    '${_formatFileSize(file)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),

            if (isFavorite)
              const Padding(
                padding: EdgeInsets.only(right: 4),
                child: Icon(
                  Icons.favorite_rounded,
                  color: Colors.redAccent,
                  size: 19,
                ),
              ),

            PopupMenuButton<String>(
              tooltip: 'Document options',
              icon: Icon(
                Icons.more_horiz_rounded,
                color: colors.onSurfaceVariant,
              ),
              onSelected: (value) {
                switch (value) {
                  case 'open':
                    _openFile(file);
                    break;
                  case 'share':
                    _shareFile(file);
                    break;
                  case 'favorite':
                    _toggleFavorite(file);
                    break;
                  case 'delete':
                    _deleteFile(file);
                    break;
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'open',
                  child: ListTile(
                    leading: Icon(Icons.open_in_new),
                    title: Text('Open'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const PopupMenuItem(
                  value: 'share',
                  child: ListTile(
                    leading: Icon(Icons.share),
                    title: Text('Share'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: 'favorite',
                  child: ListTile(
                    leading: Icon(
                      isFavorite
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color: Colors.redAccent,
                    ),
                    title: Text(
                      isFavorite
                          ? 'Remove Favorite'
                          : 'Add to Favorites',
                    ),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: ListTile(
                    leading: Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                    title: Text(
                      'Delete',
                      style: TextStyle(color: Colors.red),
                    ),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // EMPTY STATE
  // --------------------------------------------------

  Widget _buildEmptyState() {
    final colors = Theme.of(context).colorScheme;

    final title = searchQuery.isNotEmpty
        ? 'No matching documents'
        : selectedTab == 'Favorites'
            ? 'No favorite documents'
            : selectedTab == 'Recent'
                ? 'No recent documents'
                : 'No documents yet';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 116,
              height: 116,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.folder_open_rounded,
                size: 54,
                color: AppColors.primary,
              ),
            ),

            const SizedBox(height: 22),

            Text(
              title,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: colors.onSurface,
              ),
            ),

            const SizedBox(height: 9),

            Text(
              'Your saved PDF documents will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: colors.onSurfaceVariant,
              ),
            ),

            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.outline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 17,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Create a PDF to get started',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
