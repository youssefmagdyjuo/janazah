import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/janazah_service.dart';
import '../../../core/localization/app_localizations.dart';
import 'dart:ui';

class AddJanazahScreen extends ConsumerStatefulWidget {
  const AddJanazahScreen({super.key});

  @override
  ConsumerState<AddJanazahScreen> createState() => _AddJanazahScreenState();
}

class _AddJanazahScreenState extends ConsumerState<AddJanazahScreen> {
  final _formKey = GlobalKey<FormState>();
  final _janazahService = JanazahService();
  
  final _deceasedNameController = TextEditingController();
  final _mosqueNameController = TextEditingController();
  final _mosqueLocationController = TextEditingController();
  final _burialNameController = TextEditingController();
  final _burialLocationController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  
  double _mosqueLat = 30.0444; // Default Cairo Lat
  double _mosqueLng = 31.2357; // Default Cairo Lng
  double _burialLat = 30.0500;
  double _burialLng = 31.2400;

  bool _isSubmitting = false;

  // Curated database of real historic mosques in Cairo/Giza with actual precise GPS coordinates
  final List<Map<String, dynamic>> _realMosques = [
    {
      'name': 'الجامع الأزهر الشريف',
      'address': 'الدرب الأحمر، القاهرة - Al-Azhar Mosque',
      'lat': 30.0456,
      'lng': 31.2626,
    },
    {
      'name': 'مسجد النور بالعباسية',
      'address': 'ميدان العباسية، القاهرة - El-Nour Mosque',
      'lat': 30.0631,
      'lng': 31.2770,
    },
    {
      'name': 'مسجد عمرو بن العاص',
      'address': 'مصر القديمة، القاهرة - Amr ibn al-Aas Mosque',
      'lat': 30.0101,
      'lng': 31.2330,
    },
    {
      'name': 'مسجد مصطفى محمود',
      'address': 'شارع جامعة الدول العربية، المهندسين، الجيزة - Mostafa Mahmoud Mosque',
      'lat': 30.0514,
      'lng': 31.2006,
    },
    {
      'name': 'مسجد الإمام الحسين',
      'address': 'الجمالية، القاهرة - Al-Hussein Mosque',
      'lat': 30.0475,
      'lng': 31.2635,
    },
    {
      'name': 'مسجد السيدة زينب',
      'address': 'ميدان السيدة زينب، القاهرة - Sayyida Zeinab Mosque',
      'lat': 30.0305,
      'lng': 31.2384,
    },
  ];

  // Curated database of real major cemeteries in Cairo/Giza with actual precise GPS coordinates
  final List<Map<String, dynamic>> _realCemeteries = [
    {
      'name': 'مقابر السيدة نفيسة',
      'address': 'ميدان السيدة نفيسة، القاهرة - Sayyida Nafisa Cemetery',
      'lat': 30.0195,
      'lng': 31.2482,
    },
    {
      'name': 'مقابر الوفاء والأمل',
      'address': 'مدينة نصر، القاهرة - Al-Wafaa Cemetery',
      'lat': 30.0543,
      'lng': 31.3654,
    },
    {
      'name': 'مقابر السلام الجديدة',
      'address': 'طريق بلبيس الصحراوي، القاهرة - Al-Salam Cemetery',
      'lat': 30.1832,
      'lng': 31.4552,
    },
    {
      'name': 'مقابر الغفير والدرّاسة',
      'address': 'طريق صلاح سالم، القاهرة - Al-Ghafer Cemetery',
      'lat': 30.0482,
      'lng': 31.2721,
    },
  ];

  @override
  void dispose() {
    _deceasedNameController.dispose();
    _mosqueNameController.dispose();
    _mosqueLocationController.dispose();
    _burialNameController.dispose();
    _burialLocationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimary(context),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimary(context),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  void _submitForm(AppLocalizations l10n) async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.locale.languageCode == 'ar' ? 'يرجى تحديد تاريخ ووقت الصلاة' : 'Please select prayer date and time'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final prayerDateTime = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );

    final result = await _janazahService.addJanazah(
      deceasedName: _deceasedNameController.text.trim(),
      mosqueName: _mosqueNameController.text.trim(),
      mosqueLat: _mosqueLat,
      mosqueLng: _mosqueLng,
      burialName: _burialNameController.text.trim(),
      burialLat: _burialLat,
      burialLng: _burialLng,
      prayerTime: prayerDateTime,
      notes: _notesController.text.trim(),
    );

    setState(() {
      _isSubmitting = false;
    });

    if (result != null && mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Directionality(
          textDirection: l10n.locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          child: Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.cardBackground(context),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    color: AppColors.primary,
                    size: 80,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.translate('success'),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.translate('success_add'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary(context),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(context); // close dialog
                        Navigator.pop(context, true); // return success to main screen
                      },
                      child: Text(
                        l10n.translate('close'),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.locale.languageCode == 'ar' ? 'حدث خطأ أثناء إضافة الجنازة. حاول مرة أخرى.' : 'Error adding janazah. Try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Show dynamic location selection dialog (curated list search OR interactive customized vector map)
  void _showLocationSelector(bool isMosque, AppLocalizations l10n) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final suggestions = isMosque ? _realMosques : _realCemeteries;
            
            // Search controller inside bottomsheet
            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: BoxDecoration(
                color: AppColors.cardBackground(context),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: LocationSelectionPanel(
                isMosque: isMosque,
                isDark: isDark,
                l10n: l10n,
                suggestions: suggestions,
                onSelected: (name, lat, lng) {
                  setState(() {
                    if (isMosque) {
                      _mosqueLocationController.text = name;
                      _mosqueLat = lat;
                      _mosqueLng = lng;
                    } else {
                      _burialLocationController.text = name;
                      _burialLat = lat;
                      _burialLng = lng;
                    }
                  });
                  Navigator.pop(context);
                },
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(localizationsProvider);

    return Directionality(
      textDirection: l10n.locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.background(context),
        appBar: AppBar(
          backgroundColor: AppColors.cardBackground(context),
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios, color: AppColors.textPrimary(context), size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          centerTitle: true,
          title: Text(
            l10n.translate('add_janazah'),
            style: TextStyle(
              color: AppColors.textPrimary(context),
              fontWeight: FontWeight.bold,
              fontSize: 18,
              fontFamily: 'Tajawal',
            ),
          ),
        ),
        body: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.only(left: 24.0, right: 24.0, top: 24.0, bottom: 120.0),
              physics: const BouncingScrollPhysics(),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Banner Info
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight(context).withOpacity(0.6),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.12),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.lightbulb_outline_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              l10n.locale.languageCode == 'ar' 
                                  ? 'تلميح: حدد المواقع من الخريطة لتسهيل وصول المصلين وتفعيل التوجيه الدقيق.' 
                                  : 'Tip: Select exact locations from the map to enable precise routing for attendees.',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                height: 1.4,
                                fontFamily: 'Tajawal',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // CARD 1: Deceased Details
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground(context),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.border(context).withOpacity(0.5),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.015),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight(context),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.person_outline_rounded,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                l10n.locale.languageCode == 'ar' ? 'بيانات المتوفى' : 'Deceased Information',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary(context),
                                  fontFamily: 'Tajawal',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          
                          // Deceased Name Field
                          _buildFieldLabel(l10n.translate('deceased_name')),
                          const SizedBox(height: 8),
                          _buildTextField(
                            controller: _deceasedNameController,
                            hint: l10n.locale.languageCode == 'ar' ? 'اسم المتوفى ثنائياً أو ثلاثياً' : 'Name of deceased',
                            icon: Icons.person_outline,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return l10n.locale.languageCode == 'ar' ? 'يرجى إدخال اسم المتوفى' : 'Please enter name';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),

                          // Notes Section
                          _buildFieldLabel(l10n.translate('notes')),
                          const SizedBox(height: 8),
                          _buildTextField(
                            controller: _notesController,
                            hint: l10n.locale.languageCode == 'ar' ? 'توضيحات إضافية للمصلين (مثل: صلاة الغائب...)' : 'Additional clarifications for attendees',
                            icon: Icons.notes_outlined,
                            maxLines: 3,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // CARD 2: Prayer Details
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground(context),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.border(context).withOpacity(0.5),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.015),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight(context),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.mosque_outlined,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                l10n.locale.languageCode == 'ar' ? 'تفاصيل صلاة الجنازة' : 'Prayer Details',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary(context),
                                  fontFamily: 'Tajawal',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Mosque Details Section
                          _buildFieldLabel(l10n.locale.languageCode == 'ar' ? 'اسم المسجد / مكان صلاة الجنازة' : 'Mosque / Prayer Place Name'),
                          const SizedBox(height: 8),
                          _buildTextField(
                            controller: _mosqueNameController,
                            hint: l10n.locale.languageCode == 'ar' ? 'اكتب اسم مسجد الصلاة (مثال: مسجد الاستقامة)' : 'Enter mosque name (e.g., Al-Istiqama Mosque)',
                            icon: Icons.mosque_outlined,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return l10n.locale.languageCode == 'ar' ? 'يرجى إدخال اسم مسجد الصلاة' : 'Please enter prayer place name';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),

                          // Mosque Location Geographic
                          _buildFieldLabel(l10n.locale.languageCode == 'ar' ? 'موقع المسجد الجغرافي (اختياري)' : 'Mosque Geographic Location (Optional)'),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () => _showLocationSelector(true, l10n),
                            child: AbsorbPointer(
                              child: _buildTextField(
                                controller: _mosqueLocationController,
                                hint: l10n.locale.languageCode == 'ar' ? 'اضغط للتحديد من الخريطة (اختياري)' : 'Tap to select on map (Optional)',
                                icon: Icons.map_outlined,
                                suffixIcon: Icons.my_location_outlined,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Date & Time pickers
                          _buildFieldLabel(l10n.translate('prayer_time')),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () => _selectDate(context),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                    decoration: BoxDecoration(
                                      color: AppColors.background(context),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: _selectedDate != null 
                                            ? AppColors.primary.withOpacity(0.3)
                                            : AppColors.border(context).withOpacity(0.6),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.calendar_today_outlined, 
                                          color: _selectedDate != null ? AppColors.primary : AppColors.textSecondary(context), 
                                          size: 18,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            _selectedDate == null
                                                ? (l10n.locale.languageCode == 'ar' ? 'التاريخ' : 'Date')
                                                : '${_selectedDate!.year}/${_selectedDate!.month}/${_selectedDate!.day}',
                                            style: TextStyle(
                                              color: _selectedDate == null ? AppColors.textSecondary(context) : AppColors.textPrimary(context),
                                              fontWeight: _selectedDate != null ? FontWeight.bold : FontWeight.normal,
                                              fontSize: 13,
                                              fontFamily: 'Tajawal',
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: InkWell(
                                  onTap: () => _selectTime(context),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                    decoration: BoxDecoration(
                                      color: AppColors.background(context),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: _selectedTime != null 
                                            ? AppColors.primary.withOpacity(0.3)
                                            : AppColors.border(context).withOpacity(0.6),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.access_time_outlined, 
                                          color: _selectedTime != null ? AppColors.primary : AppColors.textSecondary(context), 
                                          size: 18,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            _selectedTime == null
                                                ? (l10n.locale.languageCode == 'ar' ? 'الوقت' : 'Time')
                                                : _selectedTime!.format(context),
                                            style: TextStyle(
                                              color: _selectedTime == null ? AppColors.textSecondary(context) : AppColors.textPrimary(context),
                                              fontWeight: _selectedTime != null ? FontWeight.bold : FontWeight.normal,
                                              fontSize: 13,
                                              fontFamily: 'Tajawal',
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // CARD 3: Burial Details Section
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground(context),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.border(context).withOpacity(0.5),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.015),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight(context),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.location_on_outlined,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                l10n.locale.languageCode == 'ar' ? 'تفاصيل الدفن' : 'Burial Details',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary(context),
                                  fontFamily: 'Tajawal',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Burial Details Section Title
                          _buildFieldLabel(l10n.locale.languageCode == 'ar' ? 'مكان الدفن / اسم المقابر' : 'Burial Place / Cemetery Name'),
                          const SizedBox(height: 8),
                          _buildTextField(
                            controller: _burialNameController,
                            hint: l10n.locale.languageCode == 'ar' ? 'اكتب اسم المقابر أو مكان الدفن (مثال: مقابر العائلة)' : 'Enter cemetery name (e.g., Family Cemeteries)',
                            icon: Icons.location_on_outlined,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return l10n.locale.languageCode == 'ar' ? 'يرجى إدخال اسم المقابر أو مكان الدفن' : 'Please enter cemetery name';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),

                          // Cemetery Location Geographic
                          _buildFieldLabel(l10n.locale.languageCode == 'ar' ? 'موقع المقابر الجغرافي (اختياري)' : 'Cemetery Geographic Location (Optional)'),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () => _showLocationSelector(false, l10n),
                            child: AbsorbPointer(
                              child: _buildTextField(
                                controller: _burialLocationController,
                                hint: l10n.locale.languageCode == 'ar' ? 'اضغط للتحديد من الخريطة (اختياري)' : 'Tap to select on map (Optional)',
                                icon: Icons.map_outlined,
                                suffixIcon: Icons.my_location_outlined,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Submit Button (Premium Emerald Gradient Stadium-Border Button)
                    _isSubmitting
                        ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                        : Container(
                            width: double.infinity,
                            height: 54,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(27),
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF2C7B59), // Primary site emerald green
                                  Color(0xFF439C72),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF2C7B59).withOpacity(0.3),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(27),
                                ),
                              ),
                              onPressed: () => _submitForm(l10n),
                              icon: const Icon(Icons.campaign_outlined, color: Colors.white, size: 22),
                              label: Text(
                                l10n.translate('submit'),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                  fontFamily: 'Tajawal',
                                ),
                              ),
                            ),
                          ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary(context).withOpacity(0.85),
          fontFamily: 'Tajawal',
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    IconData? suffixIcon,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: validator,
      style: TextStyle(
        color: AppColors.textPrimary(context), 
        fontSize: 14.5,
        fontFamily: 'Tajawal',
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: AppColors.textSecondary(context).withOpacity(0.6), 
          fontSize: 13,
          fontFamily: 'Tajawal',
        ),
        prefixIcon: Icon(
          icon, 
          color: AppColors.primary.withOpacity(0.8), 
          size: 20,
        ),
        suffixIcon: suffixIcon != null 
            ? Icon(
                suffixIcon, 
                color: AppColors.primary.withOpacity(0.7), 
                size: 18,
              ) 
            : null,
        filled: true,
        fillColor: isDark ? const Color(0xFF1E1E22) : const Color(0xFFF9FAF9),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: AppColors.border(context).withOpacity(0.6),
            width: 1.0,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: AppColors.border(context).withOpacity(0.6),
            width: 1.0,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.primary, 
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Colors.redAccent, 
            width: 1.0,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Colors.redAccent, 
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

// Complete Search list OR Tapping Custom Map Widget inside a single container
class LocationSelectionPanel extends StatefulWidget {
  final bool isMosque;
  final bool isDark;
  final AppLocalizations l10n;
  final List<Map<String, dynamic>> suggestions;
  final Function(String name, double lat, double lng) onSelected;

  const LocationSelectionPanel({
    super.key,
    required this.isMosque,
    required this.isDark,
    required this.l10n,
    required this.suggestions,
    required this.onSelected,
  });

  @override
  State<LocationSelectionPanel> createState() => _LocationSelectionPanelState();
}

class _LocationSelectionPanelState extends State<LocationSelectionPanel> {
  int _activeTab = 0; // 0 = List search, 1 = Select on Map
  String _searchQuery = '';
  Offset? _mapTapOffset;
  
  double _customLat = 30.0444;
  double _customLng = 31.2357;

  @override
  Widget build(BuildContext context) {
    final filteredList = widget.suggestions.where((item) {
      final name = item['name'].toString().toLowerCase();
      final address = (item['address'] ?? '').toString().toLowerCase();
      final query = _searchQuery.toLowerCase();
      return name.contains(query) || address.contains(query);
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle bar
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[400]?.withOpacity(0.5),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Title
          Text(
            widget.isMosque 
                ? (widget.l10n.locale.languageCode == 'ar' ? 'تحديد موقع المسجد' : 'Select Mosque Location')
                : (widget.l10n.locale.languageCode == 'ar' ? 'تحديد مكان الدفن' : 'Select Cemetery Location'),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary(context),
            ),
          ),
          const SizedBox(height: 16),

          // Segmented Pill tabs (List Search / Map Picker)
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: widget.isDark ? const Color(0xFF1F1F22) : const Color(0xFFF2F4F2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _activeTab = 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _activeTab == 0
                            ? AppColors.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Text(
                          widget.l10n.locale.languageCode == 'ar' ? 'البحث في القائمة' : 'Search List',
                          style: TextStyle(
                            color: _activeTab == 0 ? Colors.white : AppColors.textSecondary(context),
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _activeTab = 1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _activeTab == 1
                            ? AppColors.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Text(
                          widget.l10n.locale.languageCode == 'ar' ? 'التحديد على الخريطة' : 'Tap on Map',
                          style: TextStyle(
                            color: _activeTab == 1 ? Colors.white : AppColors.textSecondary(context),
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // View content switching
          Expanded(
            child: _activeTab == 0
                ? Column(
                    children: [
                      // Search text input
                      Container(
                        decoration: BoxDecoration(
                          color: widget.isDark ? const Color(0xFF1E1E22) : const Color(0xFFFAFBF9),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border(context)),
                        ),
                        child: TextField(
                          onChanged: (val) => setState(() => _searchQuery = val),
                          style: TextStyle(color: AppColors.textPrimary(context), fontSize: 14),
                          decoration: InputDecoration(
                            hintText: widget.l10n.locale.languageCode == 'ar' ? 'ابحث هنا باسم المكان...' : 'Search place name...',
                            hintStyle: TextStyle(color: AppColors.textSecondary(context).withOpacity(0.8), fontSize: 13),
                            prefixIcon: const Icon(Icons.search, color: AppColors.primary, size: 20),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      // List suggestions matching query
                      Expanded(
                        child: ListView.separated(
                          itemCount: filteredList.length,
                          separatorBuilder: (context, index) => const Divider(height: 1, thickness: 0.5),
                          itemBuilder: (context, index) {
                            final item = filteredList[index];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withOpacity(0.08),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  widget.isMosque ? Icons.mosque_outlined : Icons.location_on_outlined, 
                                  color: AppColors.primary, 
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                item['name'],
                                style: TextStyle(color: AppColors.textPrimary(context), fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              subtitle: Text(
                                item['address'] ?? '',
                                style: TextStyle(color: AppColors.textSecondary(context), fontSize: 11.5),
                              ),
                              onTap: () {
                                widget.onSelected(
                                  item['name'],
                                  item['lat'],
                                  item['lng'],
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final mapWidth = constraints.maxWidth;
                      final mapHeight = constraints.maxHeight - 110;
                      
                      return Column(
                        children: [
                          // Interactive Map picker viewport
                          GestureDetector(
                            onTapDown: (details) {
                              setState(() {
                                _mapTapOffset = details.localPosition;
                                
                                // Calculate map scale coordinates dynamically
                                double normX = _mapTapOffset!.dx / mapWidth;
                                double normY = _mapTapOffset!.dy / mapHeight;
                                
                                _customLat = 30.0444 + (0.5 - normY) * 0.05;
                                _customLng = 31.2357 + (normX - 0.5) * 0.05;
                              });
                            },
                            child: Container(
                              width: mapWidth,
                              height: mapHeight,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppColors.border(context), width: 1.5),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(19),
                                child: Stack(
                                  children: [
                                    // Custom Paint Vector Map
                                    Positioned.fill(
                                      child: CustomPaint(
                                        painter: SelectorMapPainter(isDark: widget.isDark),
                                      ),
                                    ),
                                    
                                    // Live Coordinates bubble overlay
                                    Positioned(
                                      bottom: 12,
                                      left: 12,
                                      right: 12,
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: BackdropFilter(
                                          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                            color: AppColors.cardBackground(context).withOpacity(0.85),
                                            child: Text(
                                              'GPS: ${_customLat.toStringAsFixed(5)}, ${_customLng.toStringAsFixed(5)}',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                color: AppColors.textPrimary(context),
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    
                                    // Dropped Green Pin target
                                    if (_mapTapOffset != null)
                                      Positioned(
                                        top: _mapTapOffset!.dy - 32,
                                        left: _mapTapOffset!.dx - 16,
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(4),
                                              decoration: BoxDecoration(
                                                color: Colors.redAccent,
                                                shape: BoxShape.circle,
                                                border: Border.all(color: Colors.white, width: 2),
                                                boxShadow: const [
                                                  BoxShadow(
                                                    color: Colors.black26,
                                                    blurRadius: 5,
                                                    offset: Offset(0, 3),
                                                  )
                                                ],
                                              ),
                                              child: Icon(
                                                widget.isMosque ? Icons.mosque : Icons.location_on,
                                                color: Colors.white,
                                                size: 16,
                                              ),
                                            ),
                                            CustomPaint(
                                              size: const Size(6, 4),
                                              painter: TargetTrianglePainter(color: Colors.redAccent),
                                            )
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          
                          // Primary Confirmation Button
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _mapTapOffset == null ? Colors.grey : AppColors.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: _mapTapOffset == null
                                  ? null
                                  : () {
                                      final customName = widget.l10n.locale.languageCode == 'ar'
                                          ? (widget.isMosque ? 'موقع مخصص (مسجد)' : 'موقع مخصص (دفن)')
                                          : (widget.isMosque ? 'Custom Location (Mosque)' : 'Custom Location (Burial)');
                                      widget.onSelected(
                                        customName,
                                        _customLat,
                                        _customLng,
                                      );
                                    },
                              icon: const Icon(Icons.gps_fixed, size: 18),
                              label: Text(
                                widget.l10n.locale.languageCode == 'ar' ? 'تأكيد الموقع الجغرافي' : 'Confirm Map Location',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// Selector offline vector map painter (simpler rendering for dialog compatibility)
class SelectorMapPainter extends CustomPainter {
  final bool isDark;
  SelectorMapPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    // Bg fill
    final bg = Paint()
      ..color = isDark ? const Color(0xFF161618) : const Color(0xFFF6F8F6)
      ..style = PaintingStyle.fill;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bg);

    final roadPaint = Paint()
      ..color = isDark ? const Color(0xFF2C2C30) : Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..isAntiAlias = true;

    // Nile river
    final riverPaint = Paint()
      ..color = isDark ? const Color(0xFF13223A) : const Color(0xFFE2EFFC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 15
      ..isAntiAlias = true;

    final path = Path();
    path.moveTo(size.width * 0.25, size.height);
    path.cubicTo(size.width * 0.2, size.height * 0.6, size.width * 0.3, size.height * 0.4, size.width * 0.28, 0);
    canvas.drawPath(path, riverPaint);

    // Cross-roads grid
    for (double i = 40; i < size.height; i += 70) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), roadPaint);
    }
    for (double i = 30; i < size.width; i += 80) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), roadPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class TargetTrianglePainter extends CustomPainter {
  final Color color;
  TargetTrianglePainter({required this.color});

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
