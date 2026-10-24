import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../attachment_scanner/attachment_scanner_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../scan_history/scan_history_screen.dart';
import '../settings/settings_screen.dart';

class MainNavScreen extends StatefulWidget {
  final int initialIndex;

  const MainNavScreen({super.key, this.initialIndex = 0});

  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _onTabSelected(int index) {
    if (_currentIndex != index) {
      setState(() {
        _currentIndex = index;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          DashboardScreen(
            onNavigateTab: (idx) => _onTabSelected(idx),
          ),
          const ScanHistoryScreen(),
          const AttachmentScannerScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(
            top: BorderSide(color: AppColors.borderSubtle, width: 1.0),
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x08000000),
              offset: Offset(0, -2),
              blurRadius: 8.0,
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 60.0,
            child: BottomNavigationBar(
              currentIndex: _currentIndex,
              onTap: _onTabSelected,
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.transparent,
              elevation: 0,
              selectedItemColor: AppColors.primary,
              unselectedItemColor: AppColors.textMuted,
              selectedFontSize: 11.5,
              unselectedFontSize: 11.5,
              selectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.1,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w500,
                letterSpacing: -0.1,
              ),
              items: const [
                BottomNavigationBarItem(
                  icon: Padding(
                    padding: EdgeInsets.only(bottom: 2.0),
                    child: Icon(Icons.shield_outlined, size: 22.0),
                  ),
                  activeIcon: Padding(
                    padding: EdgeInsets.only(bottom: 2.0),
                    child: Icon(Icons.shield, size: 22.0),
                  ),
                  label: 'Home',
                ),
                BottomNavigationBarItem(
                  icon: Padding(
                    padding: EdgeInsets.only(bottom: 2.0),
                    child: Icon(Icons.manage_search_rounded, size: 23.0),
                  ),
                  activeIcon: Padding(
                    padding: EdgeInsets.only(bottom: 2.0),
                    child: Icon(Icons.manage_search_rounded, size: 23.0),
                  ),
                  label: 'Scans',
                ),
                BottomNavigationBarItem(
                  icon: Padding(
                    padding: EdgeInsets.only(bottom: 2.0),
                    child: Icon(Icons.gpp_maybe_outlined, size: 22.0),
                  ),
                  activeIcon: Padding(
                    padding: EdgeInsets.only(bottom: 2.0),
                    child: Icon(Icons.gpp_maybe_rounded, size: 22.0),
                  ),
                  label: 'Vault',
                ),
                BottomNavigationBarItem(
                  icon: Padding(
                    padding: EdgeInsets.only(bottom: 2.0),
                    child: Icon(Icons.tune_rounded, size: 22.0),
                  ),
                  activeIcon: Padding(
                    padding: EdgeInsets.only(bottom: 2.0),
                    child: Icon(Icons.tune_rounded, size: 22.0),
                  ),
                  label: 'Settings',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
