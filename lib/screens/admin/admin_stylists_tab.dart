import 'package:flutter/material.dart';
import '../../models/stylist.dart';
import '../../services/api_service.dart';
import '../../widgets/common.dart';
import 'stylist_form_screen.dart';

/// Stylists CRUD: list (GET), CREATE (POST), EDIT (PUT), DEL (DELETE).
class AdminStylistsTab extends StatefulWidget {
  const AdminStylistsTab({super.key});

  @override
  State<StatefulWidget> createState() {
    return _AdminStylistsTabState();
  }
}

class _AdminStylistsTabState extends State<AdminStylistsTab> {
  List<Stylist> _stylists = [];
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

  Future<void> _openForm([Stylist? stylist]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
          builder: (context) => StylistFormScreen(stylist: stylist)),
    );
    if (saved == true) _fetchStylists();
  }

  Future<void> _delete(Stylist s, int index) async {
    final ok = await confirmDialog(context,
        title: 'Delete stylist?', message: 'Remove ${s.name} from the salon?');
    if (!ok) return;
    try {
      await ApiService.deleteStylist(s.id);
      if (!mounted) return;
      setState(() => _stylists.removeAt(index));
      showMessage(context, 'Stylist deleted');
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('CREATE'),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return ErrorView(message: _error!, onRetry: _fetchStylists);
    }
    if (_stylists.isEmpty) {
      return const EmptyView(icon: Icons.content_cut, text: 'No stylists yet');
    }
    return RefreshIndicator(
      onRefresh: _fetchStylists,
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 8, bottom: 88),
        itemCount: _stylists.length,
        itemBuilder: (context, index) {
          final s = _stylists[index];
          return Card(
            child: ListTile(
              leading: SalonAvatar(url: s.avatar, name: s.name, size: 48),
              title: Text(s.name),
              subtitle: Text(s.specialty),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit',
                    icon: const Icon(Icons.edit_outlined, color: Colors.blue),
                    onPressed: () => _openForm(s),
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _delete(s, index),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
