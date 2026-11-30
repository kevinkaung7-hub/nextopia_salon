import 'package:flutter/material.dart';
import '../../models/salon_service.dart';
import '../../services/api_service.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'service_form_screen.dart';

/// Services CRUD: list (GET), CREATE (POST), EDIT (PUT), DEL (DELETE).
class AdminServicesTab extends StatefulWidget {
  const AdminServicesTab({super.key});

  @override
  State<StatefulWidget> createState() {
    return _AdminServicesTabState();
  }
}

class _AdminServicesTabState extends State<AdminServicesTab> {
  List<SalonService> _services = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchServices();
  }

  Future<void> _fetchServices() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiService.getServices();
      if (!mounted) return;
      setState(() {
        _services = data;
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

  Future<void> _openForm([SalonService? service]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
          builder: (context) => ServiceFormScreen(service: service)),
    );
    if (saved == true) _fetchServices();
  }

  Future<void> _delete(SalonService s, int index) async {
    final ok = await confirmDialog(context,
        title: 'Delete service?', message: 'Remove "${s.name}"?');
    if (!ok) return;
    try {
      await ApiService.deleteService(s.id);
      if (!mounted) return;
      setState(() => _services.removeAt(index));
      showMessage(context, 'Service deleted');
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
      return ErrorView(message: _error!, onRetry: _fetchServices);
    }
    if (_services.isEmpty) {
      return const EmptyView(icon: Icons.spa, text: 'No services yet');
    }
    return RefreshIndicator(
      onRefresh: _fetchServices,
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 8, bottom: 88),
        itemCount: _services.length,
        itemBuilder: (context, index) {
          final s = _services[index];
          return Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.sand,
                child: Icon(Icons.spa_rounded, color: AppColors.clay),
              ),
              title: Text(s.name),
              subtitle:
                  Text('${formatPrice(s.price)} · ${s.durationMinutes} min'),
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
