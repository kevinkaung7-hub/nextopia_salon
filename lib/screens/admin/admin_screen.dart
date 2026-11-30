import 'package:flutter/material.dart';
import 'admin_bookings_tab.dart';
import 'admin_services_tab.dart';
import 'admin_stylists_tab.dart';

/// Admin portal — only reachable for users with role 'admin'.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin portal'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.event_note_rounded), text: 'Bookings'),
              Tab(icon: Icon(Icons.content_cut_rounded), text: 'Stylists'),
              Tab(icon: Icon(Icons.spa_rounded), text: 'Services'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            AdminBookingsTab(),
            AdminStylistsTab(),
            AdminServicesTab(),
          ],
        ),
      ),
    );
  }
}
