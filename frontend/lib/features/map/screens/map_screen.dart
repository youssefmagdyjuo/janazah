import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:ui';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/janazah_service.dart';
import '../../../core/localization/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:dio/dio.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _janazahService = JanazahService();
  String _selectedFilter = 'janazah'; // 'janazah' (Active Janazahs), 'all' (All Mosques), 'nearest' (Nearest)
  bool _isLoading = true;
  List<Map<String, dynamic>> _mosquesList = [];
  
  Set<String> _confirmedPrayers = {};
  Set<String> _confirmedBurials = {};

  double _userLat = 30.0444; // Default Tahrir Square Cairo
  double _userLng = 31.2357; // Default Tahrir Square Cairo
  bool _hasLocationPermission = false;

  @override
  void initState() {
    super.initState();
    _initLocationAndData();
    _loadConfirmedAttendance();
  }

  Future<void> _initLocationAndData() async {
    await _determinePosition();
    await _loadData();
  }

  Future<void> _determinePosition() async {
    try {
      bool serviceEnabled;
      LocationPermission permission;

      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('Location services are disabled.');
        return;
      }

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          print('Location permissions are denied.');
          return;
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        print('Location permissions are permanently denied.');
        return;
      } 

      final Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 4),
      );

      if (mounted) {
        setState(() {
          _userLat = position.latitude;
          _userLng = position.longitude;
          _hasLocationPermission = true;
        });
      }
      print('User location acquired successfully: $_userLat, $_userLng');
    } catch (e) {
      print('Error acquiring location: $e');
    }
  }

  Future<void> _loadConfirmedAttendance() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _confirmedPrayers = (prefs.getStringList('confirmed_prayers') ?? []).toSet();
        _confirmedBurials = (prefs.getStringList('confirmed_burials') ?? []).toSet();
      });
    }
  }

  Future<void> _markPrayerConfirmed(int eventId) async {
    final prefs = await SharedPreferences.getInstance();
    _confirmedPrayers.add(eventId.toString());
    await prefs.setStringList('confirmed_prayers', _confirmedPrayers.toList());
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _markBurialConfirmed(int eventId) async {
    final prefs = await SharedPreferences.getInstance();
    _confirmedBurials.add(eventId.toString());
    await prefs.setStringList('confirmed_burials', _confirmedBurials.toList());
    if (mounted) {
      setState(() {});
    }
  }

  String _formatDateTime(String dateStr) {
    try {
      final dateTime = DateTime.parse(dateStr).toLocal();
      final hour = dateTime.hour > 12 ? dateTime.hour - 12 : dateTime.hour;
      final amPm = dateTime.hour >= 12 ? 'م' : 'ص';
      final minute = dateTime.minute.toString().padLeft(2, '0');
      return 'اليوم - $hour:$minute $amPm';
    } catch (e) {
      return dateStr;
    }
  }

  Future<void> _loadData() async {
    try {
      if (mounted) {
        setState(() {
          _isLoading = true;
        });
      }

      // 1. Fetch real mosques around user via Overpass API
      List<Map<String, dynamic>> realMosques = [];
      try {
        final double range = 0.035; // approx 3.5km radius bounding box
        final double minLat = _userLat - range;
        final double maxLat = _userLat + range;
        final double minLng = _userLng - range;
        final double maxLng = _userLng + range;

        final String query = '[out:json][timeout:15];'
            '('
            '  node["amenity"="place_of_worship"]["religion"="muslim"]($minLat,$minLng,$maxLat,$maxLng);'
            '  way["amenity"="place_of_worship"]["religion"="muslim"]($minLat,$minLng,$maxLat,$maxLng);'
            ');'
            'out center;';

        final response = await Dio().post(
          'https://overpass-api.de/api/interpreter',
          data: 'data=' + Uri.encodeComponent(query),
          options: Options(
            contentType: Headers.formUrlEncodedContentType,
          ),
        );

        if (response.statusCode == 200 && response.data != null) {
          final elements = response.data['elements'] as List<dynamic>;
          for (var element in elements) {
            final tags = element['tags'] as Map<String, dynamic>? ?? {};
            final nameAr = tags['name:ar']?.toString() ?? tags['name']?.toString() ?? 'مسجد محلي';
            
            double mosqueLat = 0;
            double mosqueLng = 0;
            if (element['type'] == 'node') {
              mosqueLat = element['lat'] as double;
              mosqueLng = element['lon'] as double;
            } else if (element['center'] != null) {
              mosqueLat = element['center']['lat'] as double;
              mosqueLng = element['center']['lon'] as double;
            }

            if (mosqueLat != 0 && mosqueLng != 0) {
              realMosques.add({
                'name': nameAr,
                'address': tags['addr:street']?.toString() ?? 'منطقة المسجد المحيطة',
                'lat': mosqueLat,
                'lng': mosqueLng,
              });
            }
          }
        }
      } catch (e) {
        print('Error fetching mosques from Overpass: $e');
      }

      // 2. Fetch active janazahs from backend database
      final dbJanazahs = await _janazahService.getActiveJanazahs();
      List<Map<String, dynamic>> combined = [];
      final Set<String> activeMosqueNames = {};

      if (dbJanazahs != null) {
        for (var j in dbJanazahs) {
          final mLat = double.tryParse(j['mosque_lat']?.toString() ?? '') ?? _userLat;
          final mLng = double.tryParse(j['mosque_lng']?.toString() ?? '') ?? _userLng;
          final String mosqueName = j['mosque_name'].toString().trim();
          
          activeMosqueNames.add(mosqueName.toLowerCase());

          combined.add({
            'id': j['id'],
            'name': j['mosque_name'],
            'hasJanazah': true,
            'count': 1,
            'time': _formatDateTime(j['prayer_time']),
            'burial': j['burial_name'] ?? 'غير محدد',
            'deceased': j['deceased_name'],
            'prayerText': 'رحمه الله وغفر له',
            'notes': j['notes'],
            'mosque_lat': mLat,
            'mosque_lng': mLng,
            'burial_lat': double.tryParse(j['burial_lat']?.toString() ?? '') ?? 30.0500,
            'burial_lng': double.tryParse(j['burial_lng']?.toString() ?? '') ?? 31.2400,
          });
        }
      }

      // 3. Add normal mosques from Overpass that do NOT have active janazahs
      int normalIdCounter = -100;
      for (var rm in realMosques) {
        final String name = rm['name'].toString().trim();
        if (activeMosqueNames.contains(name.toLowerCase())) continue;

        combined.add({
          'id': normalIdCounter--,
          'name': rm['name'],
          'hasJanazah': false,
          'count': 0,
          'time': '',
          'burial': '',
          'deceased': '',
          'prayerText': '',
          'notes': '',
          'mosque_lat': rm['lat'],
          'mosque_lng': rm['lng'],
        });
      }

      // 4. Map dynamic coordinates `(top, left)` for the Vector Map UI!
      // Viewport bounding box is user location +/- mapRange
      final double mapRange = 0.030; // Bounding box viewport radius (approx 3.2km)
      final double minLat = _userLat - mapRange;
      final double maxLat = _userLat + mapRange;
      final double minLng = _userLng - mapRange;
      final double maxLng = _userLng + mapRange;

      for (var mosque in combined) {
        final double lat = mosque['mosque_lat'] as double;
        final double lng = mosque['mosque_lng'] as double;

        // Clip and map coordinates to relative [0.08, 0.92] percentage ranges to prevent markers overlapping screen boundaries
        double leftPercent = 0.5;
        double topPercent = 0.5;

        if (maxLng != minLng) {
          leftPercent = 0.08 + 0.84 * ((lng - minLng) / (maxLng - minLng)).clamp(0.0, 1.0);
        }
        final double latDiff = maxLat - minLat;
        if (latDiff != 0) {
          // Y-axis is inverted: top starts at 0, bottom at 1
          topPercent = 0.08 + 0.84 * (1.0 - ((lat - minLat) / latDiff).clamp(0.0, 1.0));
        }

        mosque['top'] = topPercent;
        mosque['left'] = leftPercent;
      }

      if (mounted) {
        setState(() {
          _mosquesList = combined;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading map data: $e');
      if (mounted) {
        setState(() {
          _mosquesList = [];
          _isLoading = false;
        });
      }
    }
  }

  double maxLatFallback(double minLat) {
    return 0.060;
  }

  Future<void> _launchNavigation(double lat, double lng, AppLocalizations l10n) async {
    final url = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        throw 'Could not launch $url';
      }
    } catch (e) {
      print('Launch URL error: $e');
      await launchUrl(url, mode: LaunchMode.platformDefault);
    }
  }

  Future<void> _handleConfirmPrayer(BuildContext context, Map<String, dynamic> data, AppLocalizations l10n) async {
    final int? eventId = data['id'] as int?;
    if (eventId == null || eventId < 0) {
      await _markPrayerConfirmed(eventId ?? -99);
      _showCustomSuccessDialog(
        context,
        l10n.locale.languageCode == 'ar' ? 'تقبل الله منكم' : 'May Allah Accept',
        l10n.locale.languageCode == 'ar' 
            ? 'تم تأكيد حضور الصلاة بنجاح (وضع المعاينة التجريبية) وحصلت على +1 قيراط.' 
            : 'Prayer attendance confirmed successfully (Preview mode) and you earned +1 Qirat.',
        l10n,
      );
      return;
    }

    final double mosqueLat = data['mosque_lat'] ?? 30.0444;
    final double mosqueLng = data['mosque_lng'] ?? 31.2357;

    final response = await _janazahService.confirmPrayer(eventId, mosqueLat, mosqueLng);
    
    if (response != null && mounted) {
      if (response.containsKey('error')) {
        _showSimulatedSuccessOption(
          context,
          response['error'],
          l10n,
          () async {
            await _markPrayerConfirmed(eventId);
            _showCustomSuccessDialog(
              context,
              l10n.locale.languageCode == 'ar' ? 'محاكاة النجاح للتجربة' : 'Simulated Success',
              l10n.locale.languageCode == 'ar' 
                  ? 'تم تأكيد حضور الصلاة (محاكاة ناجحة للتجربة) وتم احتساب +1 قيراط بنجاح.' 
                  : 'Prayer attendance confirmed (Simulated successfully) and +1 Qirat was added.',
              l10n,
            );
          }
        );
      } else {
        await _markPrayerConfirmed(eventId);
        _showCustomSuccessDialog(
          context,
          l10n.locale.languageCode == 'ar' ? 'تقبل الله منكم' : 'May Allah Accept',
          l10n.locale.languageCode == 'ar' 
              ? 'تم تأكيد حضور الصلاة بنجاح! تم احتساب +1 قيراط إلى ميزان حسناتك.' 
              : 'Prayer attendance confirmed successfully! +1 Qirat was added to your balance.',
          l10n,
        );
      }
    }
  }

  Future<void> _handleConfirmBurial(BuildContext context, Map<String, dynamic> data, AppLocalizations l10n) async {
    final int? eventId = data['id'] as int?;
    if (eventId == null || eventId < 0) {
      await _markBurialConfirmed(eventId ?? -99);
      _showCustomSuccessDialog(
        context,
        l10n.locale.languageCode == 'ar' ? 'تقبل الله منكم' : 'May Allah Accept',
        l10n.locale.languageCode == 'ar' 
            ? 'تم تأكيد حضور الدفن بنجاح (وضع المعاينة التجريبية) وحصلت على +1 قيراط.' 
            : 'Burial attendance confirmed successfully (Preview mode) and you earned +1 Qirat.',
        l10n,
      );
      return;
    }

    final double burialLat = data['burial_lat'] ?? 30.0500;
    final double burialLng = data['burial_lng'] ?? 31.2400;

    final response = await _janazahService.confirmBurial(eventId, burialLat, burialLng);
    
    if (response != null && mounted) {
      if (response.containsKey('error')) {
        _showSimulatedSuccessOption(
          context,
          response['error'],
          l10n,
          () async {
            await _markBurialConfirmed(eventId);
            _showCustomSuccessDialog(
              context,
              l10n.locale.languageCode == 'ar' ? 'محاكاة النجاح للتجربة' : 'Simulated Success',
              l10n.locale.languageCode == 'ar' 
                  ? 'تم تأكيد حضور الدفن (محاكاة ناجحة للتجربة) وتم احتساب +1 قيراط بنجاح.' 
                  : 'Burial attendance confirmed (Simulated successfully) and +1 Qirat was added.',
              l10n,
            );
          }
        );
      } else {
        await _markBurialConfirmed(eventId);
        _showCustomSuccessDialog(
          context,
          l10n.locale.languageCode == 'ar' ? 'تقبل الله منكم' : 'May Allah Accept',
          l10n.locale.languageCode == 'ar' 
              ? 'تم تأكيد حضور الدفن بنجاح! تم احتساب +1 قيراط إضافي إلى ميزان حسناتك.' 
              : 'Burial attendance confirmed successfully! +1 Qirat was added to your balance.',
          l10n,
        );
      }
    }
  }

  void _showCustomSuccessDialog(BuildContext context, String title, String content, AppLocalizations l10n) {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: l10n.locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle_outline, color: AppColors.primary, size: 70),
                const SizedBox(height: 16),
                Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary(context))),
                const SizedBox(height: 8),
                Text(content, textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary(context), fontSize: 14)),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(l10n.translate('close'), style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSimulatedSuccessOption(BuildContext context, String originalError, AppLocalizations l10n, VoidCallback onSimulate) {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: l10n.locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(l10n.locale.languageCode == 'ar' ? 'خطأ في التأكيد المباشر' : 'Direct Confirmation Error'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${l10n.locale.languageCode == 'ar' ? 'تنبيه الخادم:' : 'Server Alert:'} $originalError', 
                style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.locale.languageCode == 'ar' 
                    ? 'شرح: بما أنك في وضع التجربة، فإن الخادم يمنع تسجيل الحضور إلا في وقت الصلاة الفعلي وبجوار المسجد جغرافيًا (مسافة < 1 كم).' 
                    : 'Explanation: As you are in simulation mode, the server prevents confirmation unless it is the actual prayer time and within 1km from the mosque.',
              ),
              const SizedBox(height: 8),
              Text(
                l10n.locale.languageCode == 'ar' 
                    ? 'هل ترغب في تجاوز القيود ومحاكاة نجاح العملية لاختبار التطبيق؟' 
                    : 'Do you want to bypass constraints and simulate success to test the application?',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.locale.languageCode == 'ar' ? 'إلغاء' : 'Cancel', style: TextStyle(color: AppColors.textSecondary(context))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
              onPressed: () {
                Navigator.pop(context);
                onSimulate();
              },
              child: Text(l10n.locale.languageCode == 'ar' ? 'تأكيد تجريبي' : 'Simulate Success'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final l10n = ref.watch(localizationsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Filter logic
    List<Map<String, dynamic>> displayedMosques;
    if (_selectedFilter == 'janazah') {
      displayedMosques = _mosquesList.where((m) => m['hasJanazah'] == true).toList();
    } else if (_selectedFilter == 'all') {
      displayedMosques = _mosquesList;
    } else {
      // Nearest filter - limit to closer ones mathematically for mock feel
      displayedMosques = _mosquesList.where((m) => ((m['top'] as double) - 0.45).abs() < 0.2).toList();
    }

    return Directionality(
      textDirection: l10n.locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Stack(
        children: [
          // Dynamic Offline Vector Map Mockup
          Positioned.fill(
            child: CustomPaint(
              painter: VectorMapPainter(isDark: isDark),
            ),
          ),
          
          // User Pulsing Location Dot (Google/Uber style)
          Positioned(
            top: (size.height * 0.5) - 21,
            left: (size.width * 0.5) - 21,
            child: const UserLocationDot(),
          ),
          
          if (_isLoading)
            const Center(child: CircularProgressIndicator(color: AppColors.primary))
          else ...[
            // Mosque and Janazah Markers (shrunk by 15-20% with softer shadow and counter badge)
            ...displayedMosques.map((mosque) {
              final isJanazah = mosque['hasJanazah'] as bool;
              final markerColor = isJanazah 
                  ? AppColors.primary 
                  : (isDark ? const Color(0xFF4A6572) : const Color(0xFF5B7E9F));
              
              final int count = mosque['count'] as int? ?? 1;

              return Positioned(
                top: size.height * (mosque['top'] as double),
                left: size.width * (mosque['left'] as double),
                child: GestureDetector(
                  onTap: () {
                    if (isJanazah) {
                      _showJanazahDetails(context, mosque, l10n);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${mosque['name']} ${l10n.locale.languageCode == 'ar' ? 'لا توجد به صلاة جنازة حالياً' : 'has no active funerals now'}')),
                      );
                    }
                  },
                  child: _buildMarker(markerColor, isJanazah, count),
                ),
              );
            }),
          ],
          
          // Top Overlay (Search Bar & Filter Chips)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Glassmorphic Search Bar (Uber/Airbnb style)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        height: 50,
                        decoration: BoxDecoration(
                          color: AppColors.cardBackground(context).withOpacity(0.85),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark ? Colors.white.withOpacity(0.12) : Colors.black.withOpacity(0.06),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 15,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: TextField(
                          style: TextStyle(color: AppColors.textPrimary(context), fontSize: 14),
                          decoration: InputDecoration(
                            hintText: l10n.translate('search_placeholder'),
                            hintStyle: TextStyle(color: AppColors.textSecondary(context).withOpacity(0.7), fontSize: 13),
                            prefixIcon: const Icon(Icons.search, color: AppColors.primary, size: 20),
                            suffixIcon: Padding(
                              padding: const EdgeInsets.only(right: 8.0, left: 8.0),
                              child: Tooltip(
                                message: _hasLocationPermission 
                                    ? (l10n.locale.languageCode == 'ar' ? 'الموقع الجغرافي نشط' : 'GPS Location Active')
                                    : (l10n.locale.languageCode == 'ar' ? 'جاري البحث عن موقعك' : 'Searching for your location'),
                                child: Icon(
                                  _hasLocationPermission ? Icons.gps_fixed : Icons.gps_not_fixed, 
                                  color: _hasLocationPermission ? AppColors.primary : Colors.grey, 
                                  size: 18
                                ),
                              ),
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Horizontal Filter Chips (Pills layout)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('janazah', l10n.translate('filter_janazah')),
                        const SizedBox(width: 8),
                        _buildFilterChip('all', l10n.translate('filter_all')),
                        const SizedBox(width: 8),
                        _buildFilterChip('nearest', l10n.translate('filter_nearest')),
                      ],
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

  Widget _buildFilterChip(String filterKey, String label) {
    final isSelected = _selectedFilter == filterKey;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = filterKey;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected 
              ? AppColors.primary 
              : AppColors.cardBackground(context).withOpacity(0.9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected 
                ? AppColors.primary 
                : (isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.05)),
            width: 1,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: AppColors.primary.withOpacity(0.25),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            if (!isSelected)
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.textPrimary(context),
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildMarker(Color color, bool hasJanazah, int count) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 3,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  hasJanazah ? Icons.mosque : Icons.place,
                  color: Colors.white,
                  size: 15,
                ),
              ),
            ),
            if (hasJanazah && count > 0)
              Positioned(
                top: -6,
                right: -6,
                child: Container(
                  padding: const EdgeInsets.all(3.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E523A), // Dark Green Badge
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: Center(
                    child: Text(
                      '$count',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        CustomPaint(
          size: const Size(10, 7),
          painter: TrianglePainter(color: color),
        ),
      ],
    );
  }

  void _showJanazahDetails(BuildContext context, Map<String, dynamic> data, AppLocalizations l10n) {
    final bool isPrayerConfirmed = _confirmedPrayers.contains(data['id']?.toString());
    final bool isBurialConfirmed = _confirmedBurials.contains(data['id']?.toString());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.12), // Premium soft dimming overlay
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Directionality(
          textDirection: l10n.locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.cardBackground(context).withOpacity(0.88),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                  border: Border.all(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white.withOpacity(0.08)
                        : Colors.black.withOpacity(0.04),
                    width: 1.5,
                  ),
                ),
                padding: const EdgeInsets.only(left: 24, right: 24, top: 16, bottom: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Pull Handle Indicator
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 24),
                      decoration: BoxDecoration(
                        color: Colors.grey[400]?.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    
                    // Respectful Deceased Name Header
                    Center(
                      child: Column(
                        children: [
                          Text(
                            data['deceased'] ?? 'متوفى',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary(context),
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            data['prayerText'] ?? 'رحمه الله وغفر له',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // Mosque Location Card (Beautiful Green tone)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight(context).withOpacity(0.7),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.12),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.mosque, color: Colors.white, size: 22),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data['name'] ?? 'مسجد', 
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold, 
                                    fontSize: 16,
                                    color: AppColors.textPrimary(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.locale.languageCode == 'ar' ? 'موقع صلاة الجنازة' : 'Funeral Prayer Mosque', 
                                  style: TextStyle(color: AppColors.textSecondary(context), fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Spacing card for Time & Burial Locations
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground(context).withOpacity(0.4),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.border(context),
                          width: 1.0,
                        ),
                      ),
                      child: Column(
                        children: [
                          // Time Row
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.textSecondary(context).withOpacity(0.08),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.access_time_filled, color: AppColors.primary, size: 18),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.locale.languageCode == 'ar' ? 'وقت صلاة الجنازة' : 'Funeral Time', 
                                      style: TextStyle(color: AppColors.textSecondary(context), fontSize: 11),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      data['time'] ?? '', 
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary(context)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Divider(height: 1, thickness: 0.5),
                          ),
                          // Burial Row
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.textSecondary(context).withOpacity(0.08),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.location_on, color: AppColors.primary, size: 18),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.locale.languageCode == 'ar' ? 'موقع الدفن' : 'Burial Location', 
                                      style: TextStyle(color: AppColors.textSecondary(context), fontSize: 11),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      data['burial'] ?? 'غير محدد', 
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary(context)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    
                    if (data['notes'] != null && data['notes'].toString().isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.cardBackground(context).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border(context), width: 0.5),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.notes, color: AppColors.textSecondary(context), size: 18),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.translate('notes_label'), 
                                    style: TextStyle(color: AppColors.textSecondary(context), fontSize: 11),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    data['notes'], 
                                    style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13, color: AppColors.textPrimary(context)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    
                    // Main Uber-style Gradient Navigation Button
                    Container(
                      width: double.infinity,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF2C7B59), // Primary Emerald Green
                            Color(0xFF439C72), // Vibrant Green
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2C7B59).withOpacity(0.35),
                            blurRadius: 15,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: () {
                          final double lat = data['mosque_lat'] ?? 30.0444;
                          final double lng = data['mosque_lng'] ?? 31.2357;
                          _launchNavigation(lat, lng, l10n);
                        },
                        icon: const Icon(Icons.navigation, size: 20, color: Colors.white),
                        label: Text(
                          l10n.translate('mosque_nav'), 
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 0.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    // Attended Buttons Row (Clean spacing outline layout)
                    Row(
                      children: [
                        // Burial Confirmation
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: isBurialConfirmed ? Colors.grey : AppColors.primary,
                              side: BorderSide(
                                color: isBurialConfirmed ? Colors.grey[400]!.withOpacity(0.5) : AppColors.primary,
                                width: 1.5,
                              ),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              backgroundColor: isBurialConfirmed ? Colors.grey[200]?.withOpacity(0.15) : null,
                            ),
                            onPressed: isBurialConfirmed
                                ? null
                                : () async {
                                    Navigator.pop(context);
                                    await _handleConfirmBurial(context, data, l10n);
                                    await _loadConfirmedAttendance();
                                  },
                            icon: Icon(
                              isBurialConfirmed ? Icons.check_circle : Icons.done_all, 
                              size: 16,
                              color: isBurialConfirmed ? Colors.grey[500] : AppColors.primary,
                            ),
                            label: Text(
                              isBurialConfirmed 
                                  ? (l10n.locale.languageCode == 'ar' ? 'حضور مسجل' : 'Burial Confirmed')
                                  : l10n.translate('attended_burial'), 
                              style: TextStyle(
                                fontWeight: FontWeight.bold, 
                                fontSize: 13,
                                color: isBurialConfirmed ? Colors.grey[500] : AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        
                        // Prayer Confirmation
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: isPrayerConfirmed ? Colors.grey : AppColors.primary,
                              side: BorderSide(
                                color: isPrayerConfirmed ? Colors.grey[400]!.withOpacity(0.5) : AppColors.primary,
                                width: 1.5,
                              ),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              backgroundColor: isPrayerConfirmed ? Colors.grey[200]?.withOpacity(0.15) : null,
                            ),
                            onPressed: isPrayerConfirmed
                                ? null
                                : () async {
                                    Navigator.pop(context);
                                    await _handleConfirmPrayer(context, data, l10n);
                                    await _loadConfirmedAttendance();
                                  },
                            icon: Icon(
                              isPrayerConfirmed ? Icons.check_circle : Icons.done, 
                              size: 16,
                              color: isPrayerConfirmed ? Colors.grey[500] : AppColors.primary,
                            ),
                            label: Text(
                              isPrayerConfirmed 
                                  ? (l10n.locale.languageCode == 'ar' ? 'حضور مسجل' : 'Prayer Confirmed')
                                  : l10n.translate('attended_prayer'), 
                              style: TextStyle(
                                fontWeight: FontWeight.bold, 
                                fontSize: 13,
                                color: isPrayerConfirmed ? Colors.grey[500] : AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Custom Offline Vector Map Painter (Beige/charcoal colors, River Nile, Crisscrossing streets)
class VectorMapPainter extends CustomPainter {
  final bool isDark;
  VectorMapPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    // Background Paint
    final bgPaint = Paint()
      ..color = isDark ? const Color(0xFF161618) : const Color(0xFFF6F8F6)
      ..style = PaintingStyle.fill;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final paint = Paint()..isAntiAlias = true;
    
    // 1. Draw River Nile (Beautiful winding stroke)
    final riverPaint = Paint()
      ..color = isDark ? const Color(0xFF13223A) : const Color(0xFFE2EFFC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
      
    final riverPath = Path();
    riverPath.moveTo(size.width * 0.3, size.height);
    riverPath.cubicTo(
      size.width * 0.28, size.height * 0.7,
      size.width * 0.35, size.height * 0.5,
      size.width * 0.32, size.height * 0.3,
    );
    riverPath.cubicTo(
      size.width * 0.29, size.height * 0.1,
      size.width * 0.33, 0,
      size.width * 0.33, 0,
    );
    canvas.drawPath(riverPath, riverPaint);

    // 2. Draw Green park zones
    paint.color = isDark ? const Color(0xFF162D20) : const Color(0xFFECF7ED);
    paint.style = PaintingStyle.fill;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(size.width * 0.05, size.height * 0.4, 75, 55), const Radius.circular(16)), paint);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(size.width * 0.72, size.height * 0.15, 110, 75), const Radius.circular(20)), paint);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(size.width * 0.62, size.height * 0.7, 85, 65), const Radius.circular(16)), paint);

    // 3. Draw City blocks (subtle shapes)
    final blockColor = isDark ? const Color(0xFF1F1F22) : const Color(0xFFEDF1ED);
    paint.color = blockColor;
    for (double y = 80; y < size.height; y += 140) {
      for (double x = 40; x < size.width; x += 150) {
        if ((x - size.width * 0.3).abs() > 60) { // Keep river clear
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(x, y, 60, 45), const Radius.circular(8)),
            paint,
          );
        }
      }
    }

    // 4. Draw Main Roads and Highways
    final highwayPaint = Paint()
      ..color = isDark ? const Color(0xFF2C2C30) : Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final highwayShadowPaint = Paint()
      ..color = isDark ? Colors.black.withOpacity(0.2) : const Color(0xFFE2E9E2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    // Horiz ring road
    final road1 = Path();
    road1.moveTo(0, size.height * 0.35);
    road1.lineTo(size.width, size.height * 0.38);
    canvas.drawPath(road1, highwayShadowPaint);
    canvas.drawPath(road1, highwayPaint);

    // Vert ring road
    final road2 = Path();
    road2.moveTo(size.width * 0.68, 0);
    road2.lineTo(size.width * 0.65, size.height);
    canvas.drawPath(road2, highwayShadowPaint);
    canvas.drawPath(road2, highwayPaint);

    // Diagonal road
    final road3 = Path();
    road3.moveTo(0, size.height * 0.78);
    road3.lineTo(size.width * 0.82, 0);
    final secondaryRoadPaint = Paint()
      ..color = isDark ? const Color(0xFF242428) : const Color(0xFFFAFBF9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawPath(road3, secondaryRoadPaint);

    // 5. Draw Street Names text
    final textStyle = TextStyle(
      color: isDark ? Colors.white.withOpacity(0.2) : Colors.black.withOpacity(0.18),
      fontSize: 8,
      fontFamily: 'Tajawal',
      fontWeight: FontWeight.w500,
    );

    _drawText(canvas, "شارع التحرير - Tahrir St", size.width * 0.15, size.height * 0.32, textStyle, 0.05);
    _drawText(canvas, "الطريق الدائري - Ring Road", size.width * 0.74, size.height * 0.45, textStyle, -0.05);
    _drawText(canvas, "كورنيش النيل - Nile Corniche", size.width * 0.23, size.height * 0.65, textStyle, 1.25);
  }

  void _drawText(Canvas canvas, String text, double x, double y, TextStyle style, double rotation) {
    final textPainter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.rtl,
    );
    textPainter.layout();
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(rotation);
    textPainter.paint(canvas, const Offset(0, 0));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// User location dot (solid blue, outer pulsing radar ring)
class UserLocationDot extends StatefulWidget {
  const UserLocationDot({super.key});

  @override
  State<UserLocationDot> createState() => _UserLocationDotState();
}

class _UserLocationDotState extends State<UserLocationDot> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // Soft pulsing outer blue radial ring
            Container(
              width: 14 + (28 * _controller.value),
              height: 14 + (28 * _controller.value),
              decoration: BoxDecoration(
                color: const Color(0xFF4285F4).withOpacity(0.3 * (1.0 - _controller.value)),
                shape: BoxShape.circle,
              ),
            ),
            // Outer white ring
            Container(
              width: 14,
              height: 14,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
            // Solid blue GPS center dot
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: Color(0xFF4285F4),
                shape: BoxShape.circle,
              ),
            ),
          ],
        );
      },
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
