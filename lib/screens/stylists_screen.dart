import 'package:flutter/material.dart';
import '../models/stylist.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'stylist_detail_screen.dart';

/// "Find a stylist" — list from GET /stylists with a search box.
class StylistsScreen extends StatefulWidget {
  const StylistsScreen({super.key});

  @override
  State<StatefulWidget> createState() {
    return _StylistsScreenState();
  }
}

class _StylistsScreenState extends State<StylistsScreen> {
  List<Stylist> _stylists = [];
  String _search = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchStylists();
  }

  Future<void> _fetchStylists() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiService.getStylists();
      if (!mounted) return;
      setState(() {
        _stylists = data;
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

  List<Stylist> get _filtered {
    if (_search.isEmpty) return _stylists;
    final q = _search.toLowerCase();
    return _stylists
        .where((s) =>
            s.name.toLowerCase().contains(q) ||
            s.specialty.toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 4),
          child: Text('Find a stylist',
              style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Search by name or specialty',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) => setState(() => _search = value),
          ),
        ),
        Expanded(child: _buildList()),
      ],
    );
  }

  Widget _buildList() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return ErrorView(message: _error!, onRetry: _fetchStylists);
    }
    final list = _filtered;
    if (list.isEmpty) {
      return const EmptyView(
          icon: Icons.person_search_rounded, text: 'No stylists found');
    }
    return RefreshIndicator(
      onRefresh: _fetchStylists,
      child: ListView.builder(
        itemCount: list.length,
        itemBuilder: (context, index) {
          final stylist = list[index];
          return Card(
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              leading: SalonAvatar(url: stylist.avatar, name: stylist.name),
              title: Text(stylist.name,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                  '${stylist.specialty}\n${stylist.experienceYears} years experience'),
              isThreeLine: true,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star_rounded, color: Colors.amber, size: 18),
                  Text(stylist.rating.toStringAsFixed(1)),
                ],
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => StylistDetailPage(id: stylist.id)),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
