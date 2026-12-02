import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/locale_provider.dart'; // Import LocaleProvider
import '../../../../core/utils/app_error_handler.dart';
import '../../../../core/widgets/app_error_view.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../../auth/providers/user_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'manage_addresses_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _notificationsEnabled = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final userAsync = ref.watch(userProvider);
    
    // Split titles that have English subtitles
    String getMainTitle(String text) => text.split('•').first.trim();
    String getSubTitle(String text) => text.contains('•') ? text.split('•').last.trim() : '';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          children: [
            Text(getMainTitle(l10n.settings), style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 18)),
            if (getSubTitle(l10n.settings).isNotEmpty)
              Text(getSubTitle(l10n.settings), style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ],
        ),
      ),
      body: userAsync.when(
        data: (user) {
          if (user == null) return const Center(child: Text("User not found"));
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // User Brief
                Container(
                   padding: const EdgeInsets.all(12),
                   decoration: BoxDecoration(
                     color: Colors.white,
                     borderRadius: BorderRadius.circular(12),
                     border: Border.all(color: Colors.grey.shade200),
                   ),
                   child: Row(
                     children: [
                       Stack(
                         children: [
                           Container(
                             padding: const EdgeInsets.all(2),
                             decoration: const BoxDecoration(
                               gradient: LinearGradient(colors: [Color(0xFF7C4DFF), Color(0xFF536DFE)]),
                               shape: BoxShape.circle,
                             ),
                           child: CircleAvatar(
                               radius: 24,
                               backgroundColor: Colors.grey.shade200,
                               backgroundImage: NetworkImage(user.photoUrl ?? "https://i.pravatar.cc/150"),
                               onBackgroundImageError: (_, __) {},
                               child: user.photoUrl == null ? const Icon(Icons.person, color: Colors.grey) : null,
                             ),
                           ),
                            Positioned(
                              right: 0, 
                              bottom: 0,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(color: Color(0xFF006A4E), shape: BoxShape.circle),
                                child: const Icon(Icons.camera_alt, color: Colors.white, size: 10),
                              ),
                            ),
                         ],
                       ),
                       const SizedBox(width: 12),
                       Column(
                         crossAxisAlignment: CrossAxisAlignment.start,
                         children: [
                           Text(user.displayName ?? 'Orbit User', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                           Text(user.email ?? user.phoneNumber ?? '', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                           GestureDetector(
                             onTap: () => _showEditProfileDialog(context, user.displayName),
                             child: Text(l10n.editProfile, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12)),
                           ),
                         ],
                       ),
                     ],
                   ),
                ),
                const SizedBox(height: 24),
                
                // Account Section
                _SectionHeader(title: l10n.account),
                _SettingsContainer(
                  children: [
                    _SettingsTile(
                      icon: Icons.person, 
                      title: l10n.personalInfo,
                      onTap: () => _showEditProfileDialog(context, user.displayName),
                    ),
                    _Divider(),
                    _SettingsTile(
                      icon: Icons.location_on, 
                      title: l10n.manageAddresses,
                      onTap: () => _showManageAddressesDialog(context),
                    ),
                  ],
                ),
                
                 // Preferences Section
                _SectionHeader(title: l10n.preferences),
                _SettingsContainer(
                  children: [
                    // Language Tile with Toggle
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(color: Color(0xFFFFF3E0), shape: BoxShape.circle),
                            child: const Icon(Icons.translate, color: Color(0xFFFFB800), size: 18),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(getMainTitle(l10n.language), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                const Text('বাংলা / English', style: TextStyle(fontSize: 12, color: Colors.grey)),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () {
                              // Toggle Language
                              final currentLocale = ref.read(localeProvider);
                              final newLocale = currentLocale == AppLocales.english ? AppLocales.bangla : AppLocales.english;
                              ref.read(localeProvider.notifier).setLocale(newLocale);
                            },
                             style: ElevatedButton.styleFrom(
                               backgroundColor: const Color(0xFF006A4E),
                               foregroundColor: Colors.white,
                               minimumSize: const Size(0, 30),
                               padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                             ),
                            child: Text(l10n.change, style: const TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                     _Divider(),
                    
                     // Notification Tile with Switch
                     Padding(
                       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                       child: Row(
                         children: [
                           Container(
                             padding: const EdgeInsets.all(8),
                             decoration: const BoxDecoration(color: Color(0xFFFFEBEE), shape: BoxShape.circle),
                             child: const Icon(Icons.notifications, color: Color(0xFFFF5A5F), size: 18),
                           ),
                           const SizedBox(width: 16),
                            Expanded(child: Text(l10n.notifications, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14))),
                           Switch(
                             value: _notificationsEnabled,
                             onChanged: (val) {
                                setState(() => _notificationsEnabled = val);
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(val ? 'Notifications Enabled' : 'Notifications Disabled')));
                             },
                             activeColor: AppColors.primary,
                           ),
                         ],
                       ),
                     ),
                  ],
                ),
                
                 // Help Section
                _SectionHeader(title: l10n.helpSupport),
                _SettingsContainer(
                  children: [
                    _SettingsTile(
                      icon: Icons.help_outline, 
                      iconColor: Colors.blue, 
                      iconBg: Colors.blue.shade50, 
                      title: l10n.helpCenter,
                      onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Help Center coming soon'))),
                    ),
                     _Divider(),
                    _SettingsTile(
                      icon: Icons.support_agent, 
                      iconColor: Colors.pink, 
                      iconBg: Colors.pink.shade50, 
                      title: l10n.customerSupport,
                      onTap: () => _showCustomerSupportDialog(context),
                    ),
                  ],
                ),
                
                // Legal Section
                _SectionHeader(title: l10n.legal),
                _SettingsContainer(
                  children: [
                     _SettingsTile(
                       icon: Icons.description, 
                       title: l10n.termsConditions,
                       onTap: () => _showLegalDialog(context, l10n.termsConditions),
                     ),
                      _Divider(),
                     _SettingsTile(
                       icon: Icons.lock, 
                       title: l10n.privacyPolicy,
                       onTap: () => _showLegalDialog(context, l10n.privacyPolicy),
                     ),
                  ],
                ),
                

                
                // Footer
                Center(
                  child: Column(
                    children: [
                      Text(l10n.version, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      const Text('© 2025 Orbit Bangladesh', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => AppErrorView(error: err),
      ),
    );
  }

  void _showEditProfileDialog(BuildContext context, String? currentName) {
    final controller = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Profile'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Display Name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
               final trimmed = controller.text.trim();
               if (trimmed.isEmpty) return;
               final uid = ref.read(userProvider).value?.uid;
               if (uid == null) return;
               try {
                 await FirebaseFirestore.instance.collection('users').doc(uid).update({
                   'displayName': trimmed,
                 });
                 if (context.mounted) {
                   Navigator.pop(context);
                   AppErrorHandler.showSuccess(context, 'Profile updated');
                 }
               } catch (e) {
                 if (context.mounted) AppErrorHandler.showError(context, e);
               }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showManageAddressesDialog(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ManageAddressesScreen()),
    );
  }

  void _showCustomerSupportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Customer Support'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('How can we help you today?', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.phone, color: Colors.green),
              title: const Text('Call Us'),
              subtitle: const Text('01873008665'),
              onTap: () {},
            ),
            ListTile(
              leading: const Icon(Icons.email, color: Colors.blue),
              title: const Text('Email Support'),
              subtitle: const Text('asifmahmud053@gmail.com'),
              onTap: () {},
            ),
            ListTile(
              leading: const Icon(Icons.chat, color: Colors.grey),
              title: const Text('Live Chat'),
              subtitle: const Text('Coming Soon'),
              onTap: () {},
            ),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
      ),
    );
  }



  void _showLegalDialog(BuildContext context, String title) {
    String content = "";
    if (title.contains('Terms') || title.contains('শর্তাবলী')) {
      content = """
**Orbit Terms and Conditions**

**IMPORTANT WARNING: FRAUD NOTICE**
**The app company (Orbit) will NOT be responsible for any fraud, financial loss, or defective products. All transactions are between buyers and sellers directly. Please be careful and verify items before payment. Meeting in public places is highly recommended.**

1. **Acceptance of Terms**
By accessing and using Orbit, you agree to comply with and be bound by these terms.

2. **User Responsibility**
You are solely responsible for your interactions with other users. Orbit does not verify every user or item.

3. **Buying and Selling**
Orbit is a platform provider, not a retailer. We disclaim all liability for items sold.

4. **Prohibited Conduct**
Fraudulent activities, posting illegal items, or harassment will result in a permanent ban.

5. **Fees**
Fees paid for services (e.g., boosting) are non-refundable.

6. **Governing Law**
These terms are governed by the laws of Bangladesh.

(Last updated: December 2025)
""";
    } else {
      content = """
**Orbit Privacy Policy**

**Strict Privacy & Fraud Prevention**
We take your privacy seriously. However, please note that **Orbit is not responsible for any fraud or misuse of your data by other users if you share it voluntarily.**

**1. Information We Collect**
We collect necessary details like name, contact info, and usage logs to operate the service.

**2. How We Use It**
- To connect buyers and sellers.
- To improve our app.
- We DO NOT sell your data to third parties.

**3. Safety Advice**
Never share your password or OTP. Be careful when sharing address details with strangers.

**4. Data Security**
We use standard encryption, but no system is impenetrable.

(Effective Date: December 2025)
""";
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Text(content),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
      ),
    );
  }
}

// ... _SectionHeader (same) ...
class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    String getMainTitle(String text) => text.split('•').first.trim();
    String getSubTitle(String text) => text.contains('•') ? text.split('•').last.trim() : '';
    
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: RichText(
        text: TextSpan(
          text: getMainTitle(title).toUpperCase(),
          style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1),
          children: [
             if (getSubTitle(title).isNotEmpty)
                TextSpan(text: ' • ${getSubTitle(title)}', style: const TextStyle(color: Colors.grey, fontSize: 10)),
          ],
        ),
      ),
    );
  }
}

class _SettingsContainer extends StatelessWidget {
  final List<Widget> children;
  const _SettingsContainer({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? iconColor;
  final Color? iconBg;
  final VoidCallback? onTap;

  const _SettingsTile({required this.icon, required this.title, this.subtitle, this.iconColor, this.iconBg, this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconBg ?? const Color(0xFFE3F2FD),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: iconColor ?? const Color(0xFF1976D2), size: 18),
      ),
      title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
      subtitle: subtitle != null ? Text(subtitle!, style: const TextStyle(fontSize: 12, color: Colors.grey)) : null,
      trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
      onTap: onTap,
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, indent: 60, color: Color(0xFFF3F4F6));
  }
}
