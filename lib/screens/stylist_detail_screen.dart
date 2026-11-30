import 'package:flutter/material.dart';
import '../models/stylist.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'book_appointment_screen.dart';
import 'login_screen.dart';

/// Detail page — receives an id and calls GET /stylists/{id}.
class StylistDetailPage extends StatefulWidget {
  final int id;
  const StylistDetailPage({super.key, required this.id});

  @override
  State<StatefulWidget> createState() {
    return _StylistDetailPageState();
  }
}

class _StylistDetailPageState extends State<StylistDetailPage> {
  Stylist? _stylist;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchStylist();
  }

  Future<void> _fetchStylist() async {
    setState(() => _error = null);
    try {
      final s = await ApiService.getStylist(widget.id);
      if (!mounted) return;
      setState(() => _stylist = s);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  Future<void> _book() async {
    final ok = await ensureLoggedIn(context);
    if (!ok || !mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            BookAppointmentScreen(initialStylistId: widget.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Stylist')),
      body: _error != null
          ? ErrorView(message: _error!, onRetry: _fetchStylist)
          : _stylist == null
              ? const Center(child: CircularProgressIndicator())
              : _buildDetail(_stylist!),
      bottomNavigationBar: _stylist == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton(
                  onPressed: _book,
                  child: Text('Book with ${_stylist!.name.split(' ').first}'),
                ),
              ),
            ),
    );
  }

  Widget _buildDetail(Stylist s) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          SalonAvatar(url: s.avatar, name: s.name, size: 140),
          const SizedBox(height: 16),
          Text(s.name,
              style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink)),
          const SizedBox(height: 4),
          Text(s.specialty,
              style: const TextStyle(color: AppColors.clay, fontSize: 16)),
          const SizedBox(height: 20),
          Row(
            children: [
              _stat(Icons.star_rounded, s.rating.toStringAsFixed(1), 'Rating'),
              const SizedBox(width: 12),
              _stat(Icons.workspace_premium_rounded, '${s.experienceYears}',
                  'Years'),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.sand),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('About',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                Text(s.bio, style: const TextStyle(height: 1.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(IconData icon, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.sand,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.clay),
            const SizedBox(height: 4),
            Text(value,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            Text(label,
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
