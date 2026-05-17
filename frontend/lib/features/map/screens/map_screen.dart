import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  bool _showAllMosques = false;

  final List<Map<String, dynamic>> _mockMosques = [
    {
      'name': 'مسجد النور',
      'hasJanazah': true,
      'top': 0.4,
      'left': 0.4,
      'time': 'بعد صلاة العصر - 4:00 م',
      'burial': 'مقبرة السلام - 5:30 م',
      'deceased': 'فاطمة أحمد',
      'prayerText': 'رحمها الله وغفر لها'
    },
    {
      'name': 'المسجد الكبير',
      'hasJanazah': true,
      'top': 0.3,
      'left': 0.2,
      'time': 'بعد صلاة الظهر - 1:00 م',
      'burial': 'مقبرة البقيع - 2:30 م',
      'deceased': 'عبد الله محمد',
      'prayerText': 'رحمه الله وغفر له'
    },
    {
      'name': 'مسجد الرحمة',
      'hasJanazah': false,
      'top': 0.5,
      'left': 0.6,
      'time': '',
      'burial': '',
      'deceased': '',
      'prayerText': ''
    },
    {
      'name': 'مسجد التقوى',
      'hasJanazah': false,
      'top': 0.2,
      'left': 0.5,
      'time': '',
      'burial': '',
      'deceased': '',
      'prayerText': ''
    },
  ];

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final displayedMosques = _showAllMosques 
        ? _mockMosques 
        : _mockMosques.where((m) => m['hasJanazah'] == true).toList();

    return Stack(
      children: [
        // Map Background Placeholder
        Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            image: const DecorationImage(
              image: NetworkImage('https://www.transparenttextures.com/patterns/grid-me.png'),
              repeat: ImageRepeat.repeat,
              opacity: 0.1,
            ),
          ),
        ),
        
        // Map Markers
        ...displayedMosques.map((mosque) {
          final isJanazah = mosque['hasJanazah'] as bool;
          return Positioned(
            top: size.height * (mosque['top'] as double),
            left: size.width * (mosque['left'] as double),
            child: GestureDetector(
              onTap: () {
                if (isJanazah) {
                  _showJanazahDetails(context, mosque);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${mosque['name']} لا توجد به صلاة جنازة حالياً')),
                  );
                }
              },
              child: _buildMarker(isJanazah ? AppColors.primary : AppColors.textSecondary),
            ),
          );
        }),
        
        // Top Overlay (Search Bar & Filter)
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Search Bar
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'ابحث عن مسجد أو صلاة جنازة...',
                      prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Filter Button
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _showAllMosques = !_showAllMosques;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: _showAllMosques ? Colors.white : AppColors.primary,
                      borderRadius: BorderRadius.circular(20),
                      border: _showAllMosques ? Border.all(color: AppColors.border) : null,
                      boxShadow: [
                        if (!_showAllMosques)
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                      ],
                    ),
                    child: Text(
                      _showAllMosques ? 'جنازة فقط' : 'كل المساجد',
                      style: TextStyle(
                        color: _showAllMosques ? AppColors.textPrimary : Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMarker(Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const Center(
            child: Icon(Icons.location_on, color: Colors.white, size: 20),
          ),
        ),
        // Arrow down for marker
        CustomPaint(
          size: const Size(14, 10),
          painter: TrianglePainter(color: color),
        ),
      ],
    );
  }

  void _showJanazahDetails(BuildContext context, Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(width: 24), // For balance
                Column(
                  children: [
                    Text(
                      data['deceased'],
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      data['prayerText'],
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // Mosque Location Info
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_on, color: AppColors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(data['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                        const Text('موقع صلاة الجنازة', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Time Info
            Row(
              children: [
                const Icon(Icons.access_time, color: AppColors.textSecondary),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('وقت صلاة الجنازة', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    Text(data['time'], style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Burial Info
            Row(
              children: [
                const Icon(Icons.location_on_outlined, color: AppColors.textSecondary),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('موقع الدفن', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    Text(data['burial'], style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 32),
            // Buttons
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {},
                icon: const Icon(Icons.navigation, size: 20),
                label: const Text('التوجيه إلى المسجد', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {},
                    child: const Text('حضرت الدفن', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {},
                    child: const Text('حضرت الصلاة', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class TrianglePainter extends CustomPainter {
  final Color color;
  TrianglePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    var paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    var path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width / 2, size.height);
    path.lineTo(size.width, 0);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
