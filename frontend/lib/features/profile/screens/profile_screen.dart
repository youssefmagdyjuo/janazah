import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/janazah_service.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../core/localization/app_localizations.dart';
import '../../auth/screens/welcome_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _authService = AuthService();
  final _janazahService = JanazahService();
  
  Map<String, dynamic>? _userData;
  List<dynamic> _myJanazahs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final data = await _authService.getMe();
      List<dynamic> myJanazahs = [];
      
      if (data != null) {
        final allJanazahs = await _janazahService.getActiveJanazahs();
        if (allJanazahs != null) {
          myJanazahs = allJanazahs.where((j) => j['user_id'] == data['id']).toList();
        }
      }

      if (mounted) {
        setState(() {
          _userData = data;
          _myJanazahs = myJanazahs;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading user data profile: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _logout() async {
    await _authService.logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const WelcomeScreen()),
        (route) => false,
      );
    }
  }

  String _formatDateTime(String? dateStr, AppLocalizations l10n) {
    if (dateStr == null) return '';
    try {
      final dateTime = DateTime.parse(dateStr).toLocal();
      final hour = dateTime.hour > 12 ? dateTime.hour - 12 : dateTime.hour;
      final amPm = dateTime.hour >= 12 
          ? (l10n.locale.languageCode == 'ar' ? 'م' : 'PM') 
          : (l10n.locale.languageCode == 'ar' ? 'ص' : 'AM');
      final minute = dateTime.minute.toString().padLeft(2, '0');
      return '${dateTime.year}/${dateTime.month}/${dateTime.day} - $hour:$minute $amPm';
    } catch (e) {
      return dateStr;
    }
  }

  void _showSettingsSheet(BuildContext context) {
    final l10n = ref.read(localizationsProvider);
    final settings = ref.read(settingsProvider);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Directionality(
        textDirection: l10n.locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.cardBackground(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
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
              Text(
                l10n.translate('settings'),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary(context),
                ),
              ),
              const SizedBox(height: 24),
              
              // Dark Mode Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        settings.themeMode == ThemeMode.dark ? Icons.dark_mode : Icons.light_mode,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        l10n.translate('dark_mode'),
                        style: TextStyle(
                          fontSize: 16,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                    ],
                  ),
                  Switch(
                    value: settings.themeMode == ThemeMode.dark,
                    activeColor: AppColors.primary,
                    onChanged: (value) {
                      ref.read(settingsProvider.notifier).toggleTheme(value);
                    },
                  ),
                ],
              ),
              const Divider(height: 32),
              
              // Language Selector Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.language, color: AppColors.primary),
                      const SizedBox(width: 12),
                      Text(
                        l10n.translate('language'),
                        style: TextStyle(
                          fontSize: 16,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                    ],
                  ),
                  DropdownButton<String>(
                    value: settings.locale.languageCode,
                    dropdownColor: AppColors.cardBackground(context),
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(
                        value: 'ar',
                        child: Text('العربية', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      DropdownMenuItem(
                        value: 'en',
                        child: Text('English', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                    onChanged: (langCode) {
                      if (langCode != null) {
                        ref.read(settingsProvider.notifier).setLanguage(langCode);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(localizationsProvider);

    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.background(context),
        body: const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    final userName = _userData?['name'] ?? l10n.translate('unregistered');
    final memberSince = _userData != null ? l10n.translate('member_active') : l10n.translate('unregistered');
    
    final int prayersAttended = _userData?['prayers_count'] ?? 0;
    final int burialsAttended = _userData?['burials_count'] ?? 0;
    final int qiratCount = _userData?['total_qirat'] ?? 0;

    return Directionality(
      textDirection: l10n.locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.background(context),
        appBar: AppBar(
          backgroundColor: AppColors.cardBackground(context),
          elevation: 0,
          centerTitle: true,
          title: Text(
            l10n.translate('dashboard'),
            style: TextStyle(
              color: AppColors.textPrimary(context),
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          leading: IconButton(
            icon: Icon(Icons.settings, color: AppColors.textPrimary(context)),
            onPressed: () => _showSettingsSheet(context),
          ), 
          actions: [
            IconButton(
              icon: Icon(Icons.logout, color: AppColors.textPrimary(context)),
              onPressed: _logout,
            ),
          ],
        ),
        body: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _loadUserData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(left: 24.0, right: 24.0, top: 24.0, bottom: 120.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile Card
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF2C7B59),
                        Color(0xFF439C72),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                userName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white24,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  memberSince,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.white24,
                              shape: BoxShape.circle,
                            ),
                            child: const CircleAvatar(
                              radius: 28,
                              backgroundColor: Colors.white,
                              child: Icon(Icons.person, size: 36, color: AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: _buildStatBox(prayersAttended.toString(), l10n.translate('prayers_attended'))),
                          const SizedBox(width: 8),
                          Expanded(child: _buildStatBox(burialsAttended.toString(), l10n.translate('burials_attended'))),
                          const SizedBox(width: 8),
                          Expanded(child: _buildStatBox(qiratCount.toString(), l10n.translate('qirat_balance'))),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                
                // Hadith Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight(context),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.primary.withOpacity(0.1)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.locale.languageCode == 'ar' ? 'فضل اتباع الجنائز' : 'Virtue of Funeral Attendance',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              l10n.translate('hadith'),
                              style: TextStyle(
                                color: AppColors.textSecondary(context),
                                fontSize: 13,
                                height: 1.6,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '- ${l10n.translate('hadith_narrator')}',
                              style: TextStyle(
                                color: AppColors.textSecondary(context).withOpacity(0.8),
                                fontSize: 11,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.cardBackground(context),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.02),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: const Icon(Icons.book_outlined, color: AppColors.primary, size: 28),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                
                // Contributed Janazahs Title Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.translate('contributed_janazahs'),
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary(context)),
                    ),
                    if (_myJanazahs.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight(context),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${_myJanazahs.length} ${l10n.locale.languageCode == 'ar' ? 'جنازة' : 'Janazah'}',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                
                if (_myJanazahs.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    decoration: BoxDecoration(
                      color: AppColors.cardBackground(context),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border(context)),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.location_on_outlined, size: 48, color: AppColors.textSecondary(context)),
                        const SizedBox(height: 16),
                        Text(
                          l10n.translate('no_janazahs'),
                          style: TextStyle(color: AppColors.textSecondary(context), fontSize: 14),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _myJanazahs.length,
                    itemBuilder: (context, index) {
                      final janazah = _myJanazahs[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.cardBackground(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border(context)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.01),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  janazah['deceased_name'] ?? 'متوفى',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary(context),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight(context),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    l10n.locale.languageCode == 'ar' ? 'نشطة' : 'Active',
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(Icons.mosque_outlined, size: 16, color: AppColors.textSecondary(context)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    janazah['mosque_name'] ?? 'مسجد',
                                    style: TextStyle(color: AppColors.textSecondary(context), fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.access_time, size: 16, color: AppColors.textSecondary(context)),
                                const SizedBox(width: 8),
                                Text(
                                  _formatDateTime(janazah['prayer_time'], l10n),
                                  style: TextStyle(color: AppColors.textSecondary(context), fontSize: 13),
                                ),
                              ],
                            ),
                            if (janazah['burial_name'] != null && janazah['burial_name'].toString().isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.location_on_outlined, size: 16, color: AppColors.textSecondary(context)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${l10n.translate('cemetery')}: ${janazah['burial_name']}',
                                      style: TextStyle(color: AppColors.textSecondary(context), fontSize: 13),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatBox(String number, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            number,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
