import 'package:flutter/material.dart';
import '../theme.dart';
import 'home_screen.dart';
import 'stylists_screen.dart';
import 'my_bookings_screen.dart';
import 'profile_screen.dart';

/// The main menu of the customer app: 4 tabs at the bottom
/// (DefaultTabController + TabBar + TabBarView, as in class).
class MainTabs extends StatelessWidget {
  const MainTabs({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        body: const SafeArea(
          child: TabBarView(
            physics: NeverScrollableScrollPhysics(),
            children: [
              HomeScreen(),
              StylistsScreen(),
              MyBookingsScreen(),
              ProfileScreen(),
            ],
          ),
        ),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.sand)),
          ),
          child: const SafeArea(
            child: TabBar(
              dividerColor: Colors.transparent,
              indicatorColor: Colors.transparent,
              labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              unselectedLabelStyle: TextStyle(fontSize: 12),
              tabs: [
                Tab(icon: Icon(Icons.home_rounded), text: 'Home'),
                Tab(icon: Icon(Icons.content_cut_rounded), text: 'Stylists'),
                Tab(icon: Icon(Icons.event_note_rounded), text: 'My Booking'),
                Tab(icon: Icon(Icons.person_rounded), text: 'Account'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
