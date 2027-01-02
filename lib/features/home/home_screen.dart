
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_to_pdf_converter/features/files/files_screen.dart';

import '../scanner/scanner_screen.dart';
import '../print_pdf/print_pdf_screen.dart';
import '../compress_pdf/compress_pdf_screen.dart';
import '../merge_pdf/merge_pdf_screen.dart';
import '../import_pdf/import_pdf_screen.dart';
import '../image_to_pdf/image_to_pdf_screen.dart';
import '../settings/settings_screen.dart';
import '../../core/theme/app_colors.dart';
import '../pdf_to_jpg/pdf_to_jpg_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool isRated = false;
  int _selectedIndex = 0;

  final GlobalKey<FilesScreenState> _filesKey =
      GlobalKey<FilesScreenState>();

  final List<_ToolData> tools = const [
    _ToolData(
      title: 'Image to PDF',
      subtitle: 'Convert photos',
      icon: Icons.image_rounded,
      color: Color(0xFF4776C7),
    ),
    _ToolData(
      title: 'Import PDF',
      subtitle: 'Open documents',
      icon: Icons.file_open_rounded,
      color: Color(0xFFE49B42),
    ),
    _ToolData(
      title: 'Merge PDF',
      subtitle: 'Combine files',
      icon: Icons.merge_type_rounded,
      color: Color(0xFF8C6CCB),
    ),
    _ToolData(
      title: 'Compress PDF',
      subtitle: 'Reduce file size',
      icon: Icons.compress_rounded,
      color: Color(0xFFDB7180),
    ),
    _ToolData(
      title: 'PDF to JPG',
      subtitle: 'Convert pages',
      icon: Icons.photo_library_rounded,
      color: Color(0xFF4B9CB5),
    ),
    _ToolData(
      title: 'Print PDF',
      subtitle: 'Print documents',
      icon: Icons.print_rounded,
      color: Color(0xFF718096),
    ),
  ];

  Future<void> openFeature(String title) async {
    if (!mounted) return;

    if (title == 'Image to PDF') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const ImageToPdfScreen(),
        ),
      );
      return;
    }

    if (title == 'Import PDF') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const ImportPdfScreen(),
        ),
      );

      if (!mounted) return;

      await _filesKey.currentState?.refresh();
      return;
    }

    if (title == 'Merge PDF') {
      final result = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (context) => const MergePdfScreen(),
        ),
      );

      if (!mounted) return;

      if (result == true) {
        await _filesKey.currentState?.refresh();
      }
      return;
    }

    if (title == 'Compress PDF') {
      final result = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (context) => const CompressPdfScreen(),
        ),
      );

      if (!mounted) return;

      if (result == true) {
        await _filesKey.currentState?.refresh();
      }
      return;
    }

    if (title == 'PDF to JPG') {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const PdfToJpgScreen(),
        ),
      );
      return;
    }

    if (title == 'Print PDF') {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const PrintPdfScreen(),
        ),
      );
      return;
    }

    if (title == 'Document Scanner') {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const ScannerScreen(),
        ),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => FeaturePlaceholderScreen(
          title: title,
        ),
      ),
    );
  }

  Future<void> handleBackPress() async {
    if (!mounted) return;

    if (isRated) {
      await showExitSheet();
    } else {
      await showRatingSheet();
    }
  }

  Future<void> showRatingSheet() async {
    final colors = Theme.of(context).colorScheme;

    await showModalBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (sheetContext) {
        final sheetColors = Theme.of(sheetContext).colorScheme;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _sheetHandle(sheetColors.outline),

                const SizedBox(height: 24),

                Container(
                  height: 76,
                  width: 76,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.star_rounded,
                    size: 42,
                    color: AppColors.accent,
                  ),
                ),

                const SizedBox(height: 17),

                Text(
                  'Enjoying DocuFlow?',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: sheetColors.onSurface,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  'Your feedback helps us make the app better.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: sheetColors.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() => isRated = true);
                      Navigator.pop(sheetContext);
                    },
                    child: const Text('Rate App'),
                  ),
                ),

                TextButton(
                  onPressed: () {
                    setState(() => isRated = true);
                    Navigator.pop(sheetContext);
                  },
                  child: Text(
                    'Not now',
                    style: TextStyle(
                      color: sheetColors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> showExitSheet() async {
    final colors = Theme.of(context).colorScheme;

    await showModalBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (sheetContext) {
        final sheetColors = Theme.of(sheetContext).colorScheme;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _sheetHandle(sheetColors.outline),

                const SizedBox(height: 24),

                Container(
                  height: 72,
                  width: 72,
                  decoration: BoxDecoration(
                    color: sheetColors.primary.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.logout_rounded,
                    size: 34,
                    color: sheetColors.primary,
                  ),
                ),

                const SizedBox(height: 17),

                Text(
                  'Exit DocuFlow?',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: sheetColors.onSurface,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  'Are you sure you want to close the application?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: sheetColors.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      SystemNavigator.pop();
                    },
                    child: const Text('Exit Application'),
                  ),
                ),

                TextButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      color: sheetColors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sheetHandle(Color color) {
    return Container(
      width: 42,
      height: 5,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          handleBackPress();
        }
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,

        appBar: AppBar(
          backgroundColor: theme.scaffoldBackgroundColor,
          foregroundColor: colors.onSurface,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleSpacing: 20,

          title: Row(
            children: [
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.description_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),

              const SizedBox(width: 11),

              Text(
                'DocuFlow',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: colors.onSurface,
                  letterSpacing: -0.6,
                ),
              ),
            ],
          ),

          actions: [
            IconButton(
              tooltip: 'Premium',
              onPressed: () => openFeature('Premium'),
              icon: const Icon(
                Icons.workspace_premium_rounded,
                color: AppColors.accent,
                size: 27,
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),

        body: IndexedStack(
          index: _selectedIndex,
          children: [
            _buildHome(),
            FilesScreen(key: _filesKey),
            const SettingsScreen(),
          ],
        ),

        bottomNavigationBar: NavigationBar(
          backgroundColor: colors.surface,
          indicatorColor: colors.primary.withValues(alpha: 0.13),
          elevation: 0,
          height: 70,
          selectedIndex: _selectedIndex,

          onDestinationSelected: (index) {
            setState(() => _selectedIndex = index);

            if (index == 1) {
              _filesKey.currentState?.refresh();
            }
          },

          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.folder_outlined),
              selectedIcon: Icon(Icons.folder_rounded),
              label: 'Files',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHome() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final textColor = colors.onSurface;
    final secondaryTextColor = colors.onSurfaceVariant;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Everything for your',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                color: textColor,
                letterSpacing: -0.8,
              ),
            ),

            const Text(
              'documents.',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
                letterSpacing: -0.8,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Scan, convert and organize your files with ease.',
              style: TextStyle(
                fontSize: 13,
                color: secondaryTextColor,
              ),
            ),

            const SizedBox(height: 25),

            _buildScanCard(),

            const SizedBox(height: 28),

            Row(
              children: [
                Expanded(
                  child: Text(
                    'Quick actions',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  ),
                ),

                Text(
                  '${tools.length} tools',
                  style: TextStyle(
                    fontSize: 12,
                    color: secondaryTextColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: tools.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.55,
              ),
              itemBuilder: (context, index) {
                return _buildToolCard(tools[index]);
              },
            ),

            const SizedBox(height: 28),

            Row(
              children: [
                Expanded(
                  child: Text(
                    'Recent documents',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  ),
                ),

                TextButton(
                  onPressed: () {
                    setState(() => _selectedIndex = 1);
                    _filesKey.currentState?.refresh();
                  },
                  child: const Text(
                    'See all',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 6),

            _buildRecentEmptyState(),
          ],
        ),
      ),
    );
  }

  Widget _buildScanCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.primaryDark,
            AppColors.primary,
            Color(0xFF388C7F),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(23),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.17),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -15,
            top: -15,
            child: Icon(
              Icons.document_scanner_rounded,
              size: 125,
              color: Colors.white.withValues(alpha: 0.09),
            ),
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text(
                  'DOCUMENT STUDIO',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3,
                  ),
                ),
              ),

              const SizedBox(height: 19),

              const Text(
                'Paper to PDF.\nMade simple.',
                style: TextStyle(
                  fontSize: 25,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),

              const SizedBox(height: 9),

              const Text(
                'Create digital documents from your images.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white70,
                ),
              ),

              const SizedBox(height: 20),

              ElevatedButton.icon(
                onPressed: () => openFeature('Document Scanner'),
                icon: const Icon(
                  Icons.document_scanner_rounded,
                  size: 18,
                ),
                label: const Text('Scan Document'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primaryDark,
                  elevation: 0,
                  minimumSize: const Size(145, 45),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 17,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildToolCard(_ToolData tool) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: () => openFeature(tool.title),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 13,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: colors.outline,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: tool.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  tool.icon,
                  color: tool.color,
                  size: 22,
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tool.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: colors.onSurface,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      tool.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.3,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentEmptyState() {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 25,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.outline,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurfaceAlt
                  : AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.folder_open_rounded,
              size: 29,
              color: colors.primary,
            ),
          ),

          const SizedBox(height: 13),

          Text(
            'No recent documents',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            'Your created and imported PDFs\nwill appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              height: 1.5,
              color: colors.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 12),

          TextButton.icon(
            onPressed: () => openFeature('Image to PDF'),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Create your first PDF'),
          ),
        ],
      ),
    );
  }
}

class _ToolData {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _ToolData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
}

class FeaturePlaceholderScreen extends StatelessWidget {
  final String title;

  const FeaturePlaceholderScreen({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(title),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            '$title feature will be implemented in the next phase.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
