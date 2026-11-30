import 'package:flutter/material.dart';
import '../models/app_user.dart';
import '../models/salon_service.dart';
import '../models/stylist.dart';
import '../services/api_service.dart';
import '../services/session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'book_appointment_screen.dart';
import 'login_screen.dart';
import 'stylist_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<StatefulWidget> createState() {
    return _HomeScreenState();
  }
}

class _HomeScreenState extends State<HomeScreen> {
  List<SalonService> _services = [];
  List<Stylist> _stylists = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final services = await ApiService.getServices();
      final stylists = await ApiService.getStylists();
      stylists.sort((a, b) => b.rating.compareTo(a.rating));
      if (!mounted) return;
      setState(() {
        _services = services;
        _stylists = stylists;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _book({Stylist? stylist, SalonService? service}) async {
    final ok = await ensureLoggedIn(context);
    if (!ok || !mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BookAppointmentScreen(
          initialStylistId: stylist?.id,
          initialServiceId: service?.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _fetchData,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _buildHeader(),
          _buildHero(),
          const SizedBox(height: 24),
          _sectionTitle('Our services'),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            ErrorView(message: _error!, onRetry: _fetchData)
          else ...[
            ..._services.map(_serviceTile),
            const SizedBox(height: 24),
            _sectionTitle('Top stylists'),
            SizedBox(
              height: 170,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _stylists.length,
                itemBuilder: (context, i) => _stylistCard(_stylists[i]),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
                color: AppColors.clay, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: const Text('N',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 10),
          const Text('NEXTOPIA SALON',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                  color: AppColors.ink)),
          const Spacer(),
          ValueListenableBuilder<AppUser?>(
            valueListenable: Session.user,
            builder: (context, user, _) {
              if (user != null) {
                return Text('Hi, ${user.fname}',
                    style: const TextStyle(color: AppColors.muted));
              }
              return TextButton(
                onPressed: () => ensureLoggedIn(context),
                child: const Text('Sign in'),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Your hair, your moment.',
              style: TextStyle(color: AppColors.clay, fontSize: 14)),
          const SizedBox(height: 8),
          const Text(
            'Good hair days\nstart here.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              height: 1.15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'A little time for you. Find your next salon appointment.',
            style: TextStyle(color: AppColors.sand, fontSize: 14),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: () => _book(),
                icon: const Icon(Icons.calendar_month_rounded, size: 18),
                label: const Text('Book appointment'),
              ),
              OutlinedButton(
                onPressed: () => DefaultTabController.of(context).animateTo(1),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                ),
                child: const Text('Explore stylists ↗'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Text(text,
          style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.ink)),
    );
  }

  Widget _serviceTile(SalonService s) {
    return Card(
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: AppColors.sand,
          child: Icon(Icons.spa_rounded, color: AppColors.clay),
        ),
        title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${s.durationMinutes} min · ${s.description}',
            maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: Text(formatPrice(s.price),
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: AppColors.clay)),
        onTap: () => _book(service: s),
      ),
    );
  }

  Widget _stylistCard(Stylist s) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => StylistDetailPage(id: s.id)),
      ),
      child: Container(
        width: 130,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.sand),
        ),
        child: Column(
          children: [
            SalonAvatar(url: s.avatar, name: s.name, size: 64),
            const SizedBox(height: 8),
            Text(s.name.split(' ').first,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(s.specialty,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.star_rounded, size: 16, color: Colors.amber),
                Text(s.rating.toStringAsFixed(1),
                    style: const TextStyle(fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
