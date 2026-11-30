import 'package:flutter/material.dart';
import '../models/booking.dart';
import '../services/api_service.dart';
import '../services/session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'book_appointment_screen.dart';
import 'login_screen.dart';

/// "My Booking" — GET /bookings?user_id=X
/// Reschedule = PUT, Cancel = PUT status 'cancelled', Remove = DELETE.
class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<StatefulWidget> createState() {
    return _MyBookingsScreenState();
  }
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  List<Booking> _bookings = [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    Session.user.addListener(_fetchBookings);
    Session.bookingsChanged.addListener(_fetchBookings);
    _fetchBookings();
  }

  @override
  void dispose() {
    Session.user.removeListener(_fetchBookings);
    Session.bookingsChanged.removeListener(_fetchBookings);
    super.dispose();
  }

  Future<void> _fetchBookings() async {
    final user = Session.current;
    if (user == null) {
      setState(() { _bookings = []; _loading = false; _error = null; });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiService.getMyBookings(user.id);
      if (!mounted || Session.current?.id != user.id) return;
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

  Future<void> _cancel(Booking b) async {
    final ok = await confirmDialog(context,
        title: 'Cancel booking?',
        message: '${b.serviceName} on ${formatDate(b.date)} at ${b.time}',
        yes: 'Cancel booking');
    if (!ok) return;
    try {
      await ApiService.updateBooking({'id': b.id, 'status': 'cancelled'});
      if (!mounted) return;
      showMessage(context, 'Booking cancelled');
      _fetchBookings();
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    }
  }

  Future<void> _delete(Booking b, int index) async {
    try {
      await ApiService.deleteBooking(b.id);
      if (!mounted) return;
      setState(() => _bookings.removeAt(index));
      showMessage(context, 'Removed from history');
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    }
  }

  Future<void> _reschedule(Booking b) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (context) => BookAppointmentScreen(booking: b)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 12, 8),
          child: Row(
            children: [
              const Expanded(
                child: Text('My Booking',
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink)),
              ),
              if (Session.isLoggedIn)
                IconButton(icon: const Icon(Icons.refresh), onPressed: _fetchBookings),
              if (Session.isLoggedIn)
                IconButton(
                  icon: const Icon(Icons.add_circle_rounded,
                      color: AppColors.clay, size: 32),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const BookAppointmentScreen()),
                  ),
                ),
            ],
          ),
        ),
        Expanded(child: _buildBody()),
      ],
    );
  }

  Widget _buildBody() {
    if (!Session.isLoggedIn) {
      return EmptyView(
        icon: Icons.lock_outline_rounded,
        text: 'Sign in to see your appointments',
        action: ElevatedButton(
          onPressed: () => ensureLoggedIn(context),
          child: const Text('Sign in'),
        ),
      );
    }
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return ErrorView(message: _error!, onRetry: _fetchBookings);
    }
    if (_bookings.isEmpty) {
      return EmptyView(
        icon: Icons.event_busy_rounded,
        text: 'No bookings yet',
        action: ElevatedButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (context) => const BookAppointmentScreen()),
          ),
          child: const Text('Book appointment'),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _fetchBookings,
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 16),
        itemCount: _bookings.length,
        itemBuilder: (context, index) => _bookingCard(_bookings[index], index),
      ),
    );
  }

  Widget _bookingCard(Booking b, int index) {
    final active = b.status == 'pending' || b.status == 'confirmed';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(b.serviceName,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                ),
                StatusChip(status: b.status),
              ],
            ),
            const SizedBox(height: 8),
            _infoRow(Icons.person_outline_rounded, b.stylistName),
            _infoRow(Icons.calendar_today_rounded,
                '${formatDate(b.date)} · ${b.time}'),
            if (b.price > 0) _infoRow(Icons.payments_outlined, formatPrice(b.price)),
            if (b.note.isNotEmpty) _infoRow(Icons.notes_rounded, b.note),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: active
                  ? [
                      TextButton(
                        onPressed: () => _cancel(b),
                        style:
                            TextButton.styleFrom(foregroundColor: Colors.red),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 4),
                      ElevatedButton(
                        onPressed: () => _reschedule(b),
                        child: const Text('Reschedule'),
                      ),
                    ]
                  : [
                      TextButton.icon(
                        onPressed: () => _delete(b, index),
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('Remove'),
                        style: TextButton.styleFrom(
                            foregroundColor: AppColors.muted),
                      ),
                    ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.muted),
          const SizedBox(width: 8),
          Expanded(
              child: Text(text, style: const TextStyle(color: AppColors.ink))),
        ],
      ),
    );
  }
}
