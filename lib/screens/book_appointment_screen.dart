import 'package:flutter/material.dart';
import '../models/booking.dart';
import '../models/salon_service.dart';
import '../models/stylist.dart';
import '../services/api_service.dart';
import '../services/session.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// One form for both CREATE (POST /bookings) and EDIT/reschedule
/// (PUT /bookings). Pass [booking] to edit an existing one.
class BookAppointmentScreen extends StatefulWidget {
  final int? initialStylistId;
  final int? initialServiceId;
  final Booking? booking;

  const BookAppointmentScreen({
    super.key,
    this.initialStylistId,
    this.initialServiceId,
    this.booking,
  });

  @override
  State<StatefulWidget> createState() {
    return BookAppointmentScreenState();
  }
}

class BookAppointmentScreenState extends State<BookAppointmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _noteController = TextEditingController();

  static const List<String> _timeSlots = [
    '10:00', '11:00', '12:00', '13:00', '14:00',
    '15:00', '16:00', '17:00', '18:00',
  ];

  List<Stylist> _stylists = [];
  List<SalonService> _services = [];
  int? _stylistId;
  int? _serviceId;
  DateTime? _date;
  String? _time;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.booking != null;

  @override
  void initState() {
    super.initState();
    final b = widget.booking;
    if (b != null) {
      _stylistId = b.stylistId;
      _serviceId = b.serviceId;
      _date = DateTime.tryParse(b.date);
      _time = b.time;
      _noteController.text = b.note;
    } else {
      _stylistId = widget.initialStylistId;
      _serviceId = widget.initialServiceId;
    }
    _fetchOptions();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _fetchOptions() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final stylists = await ApiService.getStylists();
      final services = await ApiService.getServices();
      if (!mounted) return;
      setState(() {
        _stylists = stylists;
        _services = services;
        // Drop pre-selected ids that no longer exist.
        if (!_stylists.any((s) => s.id == _stylistId)) _stylistId = null;
        if (!_services.any((s) => s.id == _serviceId)) _serviceId = null;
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

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 90)),
      initialDate:
          (_date != null && !_date!.isBefore(today)) ? _date! : today,
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_date == null || _time == null) {
      showMessage(context, 'Please choose a date and time');
      return;
    }
    final user = Session.current;
    if (user == null) return;

    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await ApiService.updateBooking({
          'id': widget.booking!.id,
          'user_id': widget.booking!.userId,
          'stylist_id': _stylistId,
          'service_id': _serviceId,
          'date': toIsoDate(_date!),
          'time': _time,
          'note': _noteController.text,
          'status': widget.booking!.status,
        });
      } else {
        await ApiService.createBooking(
          userId: user.id,
          stylistId: _stylistId!,
          serviceId: _serviceId!,
          date: toIsoDate(_date!),
          time: _time!,
          note: _noteController.text,
        );
      }
      if (!mounted) return;
      Session.notifyBookingsChanged();
      showMessage(context,
          _isEdit ? 'Booking updated' : 'Booked! See it in My Booking.');
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, e.toString());
    }
  }

  SalonService? get _selectedService {
    for (final s in _services) {
      if (s.id == _serviceId) return s;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(_isEdit ? 'Reschedule booking' : 'Book appointment')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorView(message: _error!, onRetry: _fetchOptions)
              : _buildForm(),
    );
  }

  Widget _buildForm() {
    final service = _selectedService;
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _label('Stylist'),
         DropdownButtonFormField<int>(
  initialValue: _stylistId,
            isExpanded: true,
            hint: const Text('Choose a stylist'),
            items: _stylists
                .map((s) => DropdownMenuItem<int>(
                      value: s.id,
                      child: Text('${s.name} · ${s.specialty}',
                          overflow: TextOverflow.ellipsis),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _stylistId = v),
            validator: (v) => v == null ? 'Please choose a stylist' : null,
          ),
          const SizedBox(height: 16),
          _label('Service'),
          DropdownButtonFormField<int>(
            initialValue: _serviceId,
            isExpanded: true,
            hint: const Text('Choose a service'),
            items: _services
                .map((s) => DropdownMenuItem<int>(
                      value: s.id,
                      child: Text('${s.name} · ${formatPrice(s.price)}',
                          overflow: TextOverflow.ellipsis),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _serviceId = v),
            validator: (v) => v == null ? 'Please choose a service' : null,
          ),
          const SizedBox(height: 16),
          _label('Date'),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: const InputDecoration(
                  suffixIcon: Icon(Icons.calendar_today_rounded)),
              child: Text(
                _date == null ? 'Choose a date' : formatDate(toIsoDate(_date!)),
                style: TextStyle(
                    color: _date == null ? AppColors.muted : AppColors.ink),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _label('Time'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _timeSlots
                .map((t) => ChoiceChip(
                      label: Text(t),
                      selected: _time == t,
                      selectedColor: AppColors.clay,
                      labelStyle: TextStyle(
                          color: _time == t ? Colors.white : AppColors.ink),
                      onSelected: (_) => setState(() => _time = t),
                    ))
                .toList(),
          ),
          const SizedBox(height: 16),
          _label('Note for your stylist (optional)'),
          TextFormField(
            controller: _noteController,
            maxLines: 3,
            decoration:
                const InputDecoration(hintText: 'e.g. Soft caramel tones'),
          ),
          const SizedBox(height: 20),
          if (service != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.sand,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text('${service.name}\n${service.durationMinutes} minutes',
                        style: const TextStyle(height: 1.4)),
                  ),
                  Text(formatPrice(service.price),
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.clay)),
                ],
              ),
            ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : Text(_isEdit ? 'SAVE CHANGES' : 'CONFIRM BOOKING'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text,
          style: const TextStyle(
              fontWeight: FontWeight.w600, color: AppColors.ink)),
    );
  }
}
