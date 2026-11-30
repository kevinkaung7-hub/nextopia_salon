import 'package:flutter/material.dart';
import '../../models/salon_service.dart';
import '../../services/api_service.dart';
import '../../widgets/common.dart';

/// Create (service == null) or Edit (service != null) form.
class ServiceFormScreen extends StatefulWidget {
  final SalonService? service;
  const ServiceFormScreen({super.key, this.service});

  @override
  State<StatefulWidget> createState() {
    return ServiceFormScreenState();
  }
}

class ServiceFormScreenState extends State<ServiceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _durationController = TextEditingController();
  bool _saving = false;

  bool get _isEdit => widget.service != null;

  @override
  void initState() {
    super.initState();
    final s = widget.service;
    if (s != null) {
      _nameController.text = s.name;
      _descController.text = s.description;
      _priceController.text = s.price.toStringAsFixed(0);
      _durationController.text = s.durationMinutes.toString();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final Map<String, dynamic> body = {
      'name': _nameController.text.trim(),
      'description': _descController.text.trim(),
      'price': double.parse(_priceController.text),
      'duration_minutes': int.parse(_durationController.text),
    };

    try {
      if (_isEdit) {
        body['id'] = widget.service!.id;
        await ApiService.updateService(body);
      } else {
        await ApiService.createService(body);
      }
      if (!mounted) return;
      showMessage(context, _isEdit ? 'Update service success' : 'Create service success');
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Service' : 'Create Service')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Service name'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Please enter a name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _priceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Price (฿)'),
                    validator: (v) {
                      final p = double.tryParse(v ?? '');
                      if (p == null || p < 0) return 'Enter a price';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _durationController,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Duration (min)'),
                    validator: (v) {
                      final d = int.tryParse(v ?? '');
                      if (d == null || d <= 0) return 'Minutes';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: Text(_isEdit ? 'SAVE CHANGES' : 'CREATE'),
            ),
          ],
        ),
      ),
    );
  }
}
