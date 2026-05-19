import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../map/screens/map_screen.dart';
import '../../profile/screens/profile_screen.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import 'add_janazah_screen.dart';

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _AddJanazahScreenInline extends StatefulWidget {
  final VoidCallback onSuccess;
  const _AddJanazahScreenInline({required this.onSuccess});

  @override
  State<_AddJanazahScreenInline> createState() => _AddJanazahScreenInlineState();
}

class _AddJanazahScreenInlineState extends State<_AddJanazahScreenInline> {
  @override
  Widget build(BuildContext context) {
    return const AddJanazahScreen();
  }
}

class _MainScreenState extends ConsumerState<MainScreen> with TickerProviderStateMixin {
  int _currentIndex = 0;
  late AnimationController _notchController;
  late Tween<double> _notchTween;
  late Animation<double> _notchAnimation;
  
  double _lastNotchX = 0;

  final List<Widget> _screens = [];

  @override
  void initState() {
    super.initState();
    
    // Screens mapping the 3 main tabs: Home (Map), Add Janazah, and Profile (Dashboard)
    _screens.addAll([
      const MapScreen(),
      _AddJanazahScreenInline(onSuccess: () {
        setState(() {
          _currentIndex = 0; // return to map on success
        });
      }),
      const ProfileScreen(),
    ]);

    _notchController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _notchTween = Tween<double>(begin: 0, end: 0);
    _notchAnimation = CurvedAnimation(
      parent: _notchController,
      curve: Curves.easeOutBack, // Playful bouncing pop/slide effect
    );
  }

  @override
  void dispose() {
    _notchController.dispose();
    super.dispose();
  }

  double _getNotchX(int index, double width, bool isRtl) {
    // Under LTR text direction bottom bar, the visual centers from left to right are width/6, width/2, 5*width/6.
    // If layout is Arabic (RTL), we mirror: Index 0 (Map) is on far right, Index 2 (Dashboard) is on far left.
    if (isRtl) {
      if (index == 0) return 5 * width / 6;
      if (index == 1) return width / 2;
      return width / 6;
    } else {
      if (index == 0) return width / 6;
      if (index == 1) return width / 2;
      return 5 * width / 6;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(localizationsProvider);
    final width = MediaQuery.of(context).size.width;
    final isRtl = l10n.locale.languageCode == 'ar';

    // Set up or update the notch transition animation
    final targetX = _getNotchX(_currentIndex, width, isRtl);
    if (_lastNotchX == 0) {
      _lastNotchX = targetX;
      _notchTween = Tween<double>(begin: targetX, end: targetX);
    } else if (_notchTween.end != targetX) {
      _notchTween = Tween<double>(begin: _lastNotchX, end: targetX);
      _notchController.reset();
      _notchController.forward().then((_) {
        _lastNotchX = targetX;
      });
    }

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        extendBody: true, // Allows Map to render fully behind the curved navbar
        body: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
        bottomNavigationBar: Directionality(
          // FORCE LTR text direction so that Positioned widgets use the absolute left coordinates,
          // matching the CustomPainter coordinates 100% accurately without automatic Stack mirroring.
          textDirection: TextDirection.ltr,
          child: AnimatedBuilder(
            animation: _notchAnimation,
            builder: (context, child) {
              final currentNotchX = _notchTween.evaluate(_notchAnimation);
              
              return Container(
                height: 82,
                color: Colors.transparent,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Custom Curved Notched Painter
                    Positioned.fill(
                      child: CustomPaint(
                        painter: NotchPainter(
                          notchX: currentNotchX,
                          backgroundColor: AppColors.cardBackground(context),
                          isDark: Theme.of(context).brightness == Brightness.dark,
                        ),
                      ),
                    ),

                    // Floating Active Tab Circle (using absolute coordinate system)
                    Positioned(
                      top: -14, // elegant half-float elevation
                      left: currentNotchX - 26, // Center circle exactly over the notch
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFF2C7B59), // Primary site emerald green
                              Color(0xFF3BA777),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF2C7B59).withOpacity(0.4),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          _getActiveIcon(_currentIndex),
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ),

                  // Interactive Tab Items ordered visually based on RTL
                  Positioned.fill(
                    child: Row(
                      children: isRtl
                          ? [
                              _buildNavbarItem(2, Icons.person_outline, l10n.translate('dashboard')),
                              _buildNavbarItem(1, Icons.add_circle_outline, 'إضافة جنازة'),
                              _buildNavbarItem(0, Icons.map_outlined, l10n.translate('home')),
                            ]
                          : [
                              _buildNavbarItem(0, Icons.map_outlined, l10n.translate('home')),
                              _buildNavbarItem(1, Icons.add_circle_outline, 'Add Janazah'),
                              _buildNavbarItem(2, Icons.person_outline, l10n.translate('dashboard')),
                            ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}

  IconData _getActiveIcon(int index) {
    if (index == 0) return Icons.map;
    if (index == 1) return Icons.add;
    return Icons.person;
  }

  Widget _buildNavbarItem(int index, IconData inactiveIcon, String label) {
    final isSelected = _currentIndex == index;
    
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _currentIndex = index;
          });
        },
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 18), // Push content down to avoid floating circle overlap
            
            // Inactive icon transitions to opacity 0 when selected to let the floating circle shine
            AnimatedOpacity(
              opacity: isSelected ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: Icon(
                inactiveIcon,
                color: AppColors.textSecondary(context),
                size: 23,
              ),
            ),
            const SizedBox(height: 2),
            
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? AppColors.primary : AppColors.textSecondary(context),
                fontFamily: 'Tajawal',
              ),
              child: Text(label),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}

// Masterful Notched Canvas Painter with double Bézier curve notch matching design photo
class NotchPainter extends CustomPainter {
  final double notchX;
  final Color backgroundColor;
  final bool isDark;

  NotchPainter({
    required this.notchX, 
    required this.backgroundColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw premium soft drop shadow
    final shadowPaint = Paint()
      ..color = Colors.black.withOpacity(isDark ? 0.35 : 0.07)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10)
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, 18);
    path.quadraticBezierTo(0, 0, 18, 0);

    const double notchWidth = 84;
    final double leftStart = notchX - notchWidth / 2;
    path.lineTo(leftStart, 0);

    path.cubicTo(
      leftStart + 20, 0, 
      notchX - 22, 34, 
      notchX, 34
    );
    path.cubicTo(
      notchX + 22, 34, 
      notchX + notchWidth / 2 - 20, 0, 
      notchX + notchWidth / 2, 0
    );

    path.lineTo(size.width - 18, 0);
    path.quadraticBezierTo(size.width, 0, size.width, 18);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    // Draw shadow offsetted slightly upwards for premium lift effect
    canvas.drawPath(path.shift(const Offset(0, -2)), shadowPaint);

    // 2. Draw solid background
    final fillPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    // 3. Draw beautiful accent top boundary border line following the notch to make the shape pop out!
    final borderPaint = Paint()
      ..color = const Color(0xFF2C7B59).withOpacity(isDark ? 0.25 : 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    final borderPath = Path();
    borderPath.moveTo(0, 18);
    borderPath.quadraticBezierTo(0, 0, 18, 0);
    borderPath.lineTo(leftStart, 0);
    borderPath.cubicTo(
      leftStart + 20, 0, 
      notchX - 22, 34, 
      notchX, 34
    );
    borderPath.cubicTo(
      notchX + 22, 34, 
      notchX + notchWidth / 2 - 20, 0, 
      notchX + notchWidth / 2, 0
    );
    borderPath.lineTo(size.width - 18, 0);
    borderPath.quadraticBezierTo(size.width, 0, size.width, 18);

    canvas.drawPath(borderPath, borderPaint);
  }

  @override
  bool shouldRepaint(covariant NotchPainter oldDelegate) {
    return oldDelegate.notchX != notchX || 
           oldDelegate.backgroundColor != backgroundColor ||
           oldDelegate.isDark != isDark;
  }
}
