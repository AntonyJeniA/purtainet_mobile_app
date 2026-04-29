import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/_theme_provider.dart';

class ColorSchemePage extends StatefulWidget {
  const ColorSchemePage({super.key});

  @override
  State<ColorSchemePage> createState() => _ColorSchemePageState();
}

class _ColorSchemePageState extends State<ColorSchemePage> {
  bool _isColorsExpanded = true;
  bool _isFontsExpanded = true;

  final List<Map<String, dynamic>> colorSchemes = [
    {'name': 'Maroon', 'color': const Color(0xFF800000)},
    {'name': 'Teal', 'color': const Color(0xFF008080)},
    {'name': 'Green', 'color': const Color(0xFF004D1A)},
    {'name': 'Violet', 'color': const Color(0xFF5D0E7F)},
    {'name': 'Black', 'color': const Color(0xFF000000)},
    {'name': 'Brown', 'color': const Color(0xFF42210B)},
    {'name': 'Dark Yellow', 'color': const Color(0xFF544804)},
    {'name': 'Orange', 'color': const Color(0xFF803E00)},
    {'name': 'Red', 'color': const Color(0xFFB71C1C)},
    {'name': 'Blue', 'color': const Color(0xFF23303B)},
    {'name': 'DodgerBlue', 'color': const Color(0xFF1E90FF)},
    {'name': 'SlateBlue', 'color': const Color(0xFF6A5ACD)},
  ];

  final List<String> fonts = [
    'Default',
    'Arial',
    'Times New Roman',
    'Helvetica',
    'Times',
    'Courier New',
    'Verdana',
    'Courier',
    'Arial Narrow',
    'Candara',
    'Geneva',
    'Calibri',
    'Cambria',
    'Optima',
  ];

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<AppThemeProvider>(context);
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 16),
            
            // Color Scheme Section
            _buildSectionHeader(
              title: 'Color Scheme',
              isExpanded: _isColorsExpanded,
              onToggle: () => setState(() => _isColorsExpanded = !_isColorsExpanded),
            ),
            
            if (_isColorsExpanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: GridView.builder(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: MediaQuery.of(context).size.width > 1200 ? 5 : (MediaQuery.of(context).size.width > 800 ? 3 : 2),
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.8,
                  ),
                  itemCount: colorSchemes.length,
                  itemBuilder: (context, index) {
                    final scheme = colorSchemes[index];
                    final isCurrentlySelected = themeProvider.primaryColor.value == scheme['color'].value;
                    
                    return GestureDetector(
                      onTap: () => themeProvider.setPrimaryColor(scheme['color'], themeName: scheme['name']),
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.withOpacity(0.15)),
                          borderRadius: BorderRadius.circular(4),
                          color: isCurrentlySelected ? scheme['color'].withOpacity(0.08) : Colors.white.withOpacity(0.5),
                        ),
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  for (int i = 0; i < 6; i++)
                                    Expanded(
                                      child: Container(
                                        margin: const EdgeInsets.symmetric(horizontal: 1),
                                        color: i == 5 
                                            ? scheme['color'] 
                                            : scheme['color'].withOpacity(1.0 - (i * 0.18)),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  scheme['name'],
                                  style: TextStyle(
                                    color: scheme['color'],
                                    fontSize: 12,
                                    fontWeight: isCurrentlySelected ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                                if (isCurrentlySelected) ...[
                                  const SizedBox(width: 4),
                                  Icon(Icons.check, size: 12, color: scheme['color']),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

            // Fonts Section
            _buildSectionHeader(
              title: 'Fonts',
              isExpanded: _isFontsExpanded,
              onToggle: () => setState(() => _isFontsExpanded = !_isFontsExpanded),
            ),
            
            if (_isFontsExpanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: GridView.builder(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: MediaQuery.of(context).size.width > 1200 ? 6 : (MediaQuery.of(context).size.width > 800 ? 4 : 2),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 3.2,
                  ),
                  itemCount: fonts.length,
                  itemBuilder: (context, index) {
                    final font = fonts[index];
                    final isSelected = (font == 'Default' && themeProvider.fontFamily == 'Inter') || themeProvider.fontFamily == font;
                    
                    return GestureDetector(
                      onTap: () => themeProvider.setFontFamily(font == 'Default' ? 'Inter' : font),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected ? primaryColor : primaryColor.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: isSelected ? primaryColor : primaryColor.withOpacity(0.25),
                            width: 1,
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                font,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isSelected ? Colors.white : primaryColor,
                                  fontSize: 13,
                                  fontFamily: font == 'Default' ? 'Inter' : font,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ),
                            if (isSelected) ...[
                              const SizedBox(width: 6),
                              const Icon(Icons.check, size: 13, color: Colors.white),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required bool isExpanded,
    required VoidCallback onToggle,
  }) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onToggle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: theme.primaryColor.withOpacity(0.03),
          border: Border(
            bottom: BorderSide(color: theme.dividerColor.withOpacity(0.05)),
          ),
        ),
        child: Row(
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.primaryColor.withOpacity(0.8),
                fontSize: 14,
              ),
            ),
            const SizedBox(width: 8),
            AnimatedRotation(
              turns: isExpanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 200),
              child: Icon(
                Icons.keyboard_arrow_down,
                color: theme.primaryColor.withOpacity(0.7),
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
