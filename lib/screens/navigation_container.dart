import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/target_provider.dart';
import '../theme/app_theme.dart';
import 'dashboard_screen.dart';
import 'weight_entry_screen.dart';
import 'settings_screen.dart';

class NavigationContainer extends StatefulWidget {
  const NavigationContainer({super.key});

  @override
  State<NavigationContainer> createState() => _NavigationContainerState();
}

class _NavigationContainerState extends State<NavigationContainer> {
  int _currentIndex = 0;

  final FocusNode _weightFocusNode = FocusNode();
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      DashboardScreen(
        onQuickAddTap: () {
          setState(() {
            _currentIndex = 1;
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _weightFocusNode.requestFocus();
          });
        },
      ),
      WeightEntryScreen(weightFocusNode: _weightFocusNode),
      const SettingsScreen(),
    ];
  }

  @override
  void dispose() {
    _weightFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<TargetProvider>(context);

    if (provider.isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.primaryGold),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.champagneWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(
            color: AppTheme.surfaceContainerHighest,
            height: 1.0,
          ),
        ),
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.surfaceContainerHigh,
                border: Border.all(color: AppTheme.outlineVariantGold),
              ),
              child: const Icon(
                Icons.person,
                size: 20,
                color: AppTheme.primaryGold,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Eltarget',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppTheme.primaryGold,
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (int index) {
          setState(() {
            _currentIndex = index;
          });
        },
        backgroundColor: AppTheme.champagneWhite,
        indicatorColor: AppTheme.metallicGold,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard, color: AppTheme.obsidianGrey),
            selectedIcon: Icon(Icons.dashboard, color: Color(0xFF554300)),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle, color: AppTheme.obsidianGrey),
            selectedIcon: Icon(Icons.add_circle, color: Color(0xFF554300)),
            label: 'Weight Entry',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings, color: AppTheme.obsidianGrey),
            selectedIcon: Icon(Icons.settings, color: Color(0xFF554300)),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
