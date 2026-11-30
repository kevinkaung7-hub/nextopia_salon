import 'package:flutter/material.dart';
import '../../models/booking.dart';
import '../../services/api_service.dart';
import '../../services/session.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// All bookings (GET /bookings). Admin can change status (PUT)
/// or delete (DELETE).
class AdminBookingsTab extends StatefulWidget {
  const AdminBookingsTab({super.key});

  @override
  State<StatefulWidget> createState() {
    return _AdminBookingsTabState();
  }
}

class _AdminBookingsTabState extends State<AdminBookingsTab> {
  List<Booking> _bookings = [];
  String _filter = 'all';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchBookings();
  }

  Future<void> _fetchBookings() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiService.getAllBookings();
      if (!mounted) return;
      setState(() {
        _bookings = data;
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

  List<Booking> get _filtered => _filter == 'all'
      ? _bookings
      : _bookings.where((b) => b.status == _filter).toList();

  Future<void> _changeStatus(Booking b) async {
    String selected = b.status;
    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Update status'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${b.customerName} · ${b.serviceName}\n'
                  '${formatDate(b.date)} at ${b.time}'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: Booking.statuses
                    .map((s) => ChoiceChip(
                          label: Text(s[0].toUpperCase() + s.substring(1)),
                          selected: selected == s,
                          selectedColor: AppColors.clay,
                          labelStyle: TextStyle(
                              color: selected == s
                                  ? Colors.white
                                  : AppColors.ink),
                          onSelected: (_) =>
                              setDialogState(() => selected = s),
                        ))
                    .toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Save changes')),
          ],
        ),
      ),
    );
    if (save != true || selected == b.status) return;
    try {
      await ApiService.updateBooking({'id': b.id, 'status': selected});
      Session.notifyBookingsChanged();
      if (!mounted) return;
      showMessage(context, 'Status updated');
      _fetchBookings();
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    }
  }

  Future<void> _delete(Booking b) async {
    final ok = await confirmDialog(context,
        title: 'Delete booking?',
        message: 'This permanently removes booking #${b.id}.');
    if (!ok) return;
    try {
      await ApiService.deleteBooking(b.id);
      Session.notifyBookingsChanged();
      if (!mounted) return;
      setState(() => _bookings.removeWhere((x) => x.id == b.id));
      showMessage(context, 'Booking deleted');
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            children: ['all', ...Booking.statuses].map((s) {
              final count = s == 'all'
                  ? _bookings.length
                  : _bookings.where((b) => b.status == s).length;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('${s[0].toUpperCase()}${s.substring(1)} ($count)'),
                  selected: _filter == s,
                  selectedColor: AppColors.clay,
                  labelStyle: TextStyle(
                      color: _filter == s ? Colors.white : AppColors.ink),
                  onSelected: (_) => setState(() => _filter = s),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(child: _buildList()),
      ],
    );
  }

  Widget _buildList() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return ErrorView(message: _error!, onRetry: _fetchBookings);
    }
    final list = _filtered;
    if (list.isEmpty) {
      return EmptyView(
          icon: Icons.event_busy_rounded, text: 'No bookings here',
          action: ElevatedButton(onPressed: _fetchBookings, child: const Text('Refresh')));
    }
    return RefreshIndicator(
      onRefresh: _fetchBookings,
      child: ListView.builder(
        itemCount: list.length,
        itemBuilder: (context, index) {
          final b = list[index];
          return Card(
            child: ListTile(
              title: Text('${b.customerName} · ${b.serviceName}',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                    '${formatDate(b.date)} · ${b.time}\nwith ${b.stylistName}'),
              ),
              isThreeLine: true,
              onTap: () => _changeStatus(b),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusChip(status: b.status),
                  InkWell(
                    onTap: () => _delete(b),
                    child: const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Icon(Icons.delete_outline,
                          size: 20, color: Colors.red),
                    ),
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
