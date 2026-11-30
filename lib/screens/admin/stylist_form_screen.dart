import 'package:flutter/material.dart';
import '../../models/stylist.dart';
import '../../services/api_service.dart';
import '../../widgets/common.dart';

/// Create (stylist == null) or Edit (stylist != null) form.
class StylistFormScreen extends StatefulWidget {
  final Stylist? stylist;
  const StylistFormScreen({super.key, this.stylist});

  @override
  State<StatefulWidget> createState() {
    return StylistFormScreenState();
  }
}

class StylistFormScreenState extends State<StylistFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _specialtyController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  final TextEditingController _avatarController = TextEditingController();
  final TextEditingController _ratingController = TextEditingController();
  final TextEditingController _expController = TextEditingController();
  bool _saving = false;

  bool get _isEdit => widget.stylist != null;

  @override
  void initState() {
    super.initState();
    final s = widget.stylist;
    if (s != null) {
      _nameController.text = s.name;
      _specialtyController.text = s.specialty;
      _bioController.text = s.bio;
      _avatarController.text = s.avatar;
      _ratingController.text = s.rating.toString();
      _expController.text = s.experienceYears.toString();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _specialtyController.dispose();
    _bioController.dispose();
    _avatarController.dispose();
    _ratingController.dispose();
    _expController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final Map<String, dynamic> body = {
      'name': _nameController.text.trim(),
      'specialty': _specialtyController.text.trim(),
      'bio': _bioController.text.trim(),
      'avatar': _avatarController.text.trim(),
      'rating': double.tryParse(_ratingController.text) ?? 5.0,
      'experience_years': int.tryParse(_expController.text) ?? 0,
    };

    try {
      if (_isEdit) {
        body['id'] = widget.stylist!.id;
        await ApiService.updateStylist(body);
      } else {
        await ApiService.createStylist(body);
      }
      if (!mounted) return;
      showMessage(context, _isEdit ? 'Update stylist success' : 'Create stylist success');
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
      appBar: AppBar(title: Text(_isEdit ? 'Edit Stylist' : 'Create Stylist')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Please enter a name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _specialtyController,
              decoration: const InputDecoration(labelText: 'Specialty'),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Please enter a specialty'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _bioController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Bio'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _avatarController,
              decoration:
                  const InputDecoration(labelText: 'Avatar image URL'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _ratingController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'Rating (1-5)'),
                    validator: (v) {
                      final r = double.tryParse(v ?? '');
                      if (r == null || r < 1 || r > 5) return '1 to 5';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _expController,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Years experience'),
                    validator: (v) =>
                        int.tryParse(v ?? '') == null ? 'Number only' : null,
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
