import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_client.dart';
import '../../core/api_config.dart';
import '../../core/image_compressor.dart';
import '../../providers/auth_provider.dart';

class CreateListingScreen extends StatefulWidget {
  const CreateListingScreen({super.key});

  @override
  State<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends State<CreateListingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _portions = TextEditingController(text: '1');
  final _storage = TextEditingController();
  final _notes = TextEditingController();
  final _address = TextEditingController();
  final _mapController = MapController();
  int _step = 0;
  int _categoryIndex = 0;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _foodTags = [];
  final Set<String> _tags = {};
  Uint8List? _photo;
  DateTime _productionAt = DateTime.now();
  DateTime _deadline = DateTime.now().add(const Duration(hours: 2));
  LatLng _location = const LatLng(-6.2000, 106.8167);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCategories());
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _portions.dispose();
    _storage.dispose();
    _notes.dispose();
    _address.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final api = context.read<ApiClient>();
      final results = await Future.wait([
        api.dio.get<dynamic>(ApiRoutes.foodCategories),
        api.dio.get<dynamic>(ApiRoutes.foodTags),
      ]);
      if (!mounted) return;
      setState(() {
        _categories = _items(results[0].data);
        _foodTags = _items(results[1].data);
      });
    } catch (error) {
      if (mounted) {
        setState(() => _error = context.read<ApiClient>().messageFor(error));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> _items(dynamic value) {
    final rows = value is List
        ? value
        : (value is Map ? value['items'] as List? ?? [] : []);
    return rows.whereType<Map<String, dynamic>>().toList();
  }

  Future<void> _pickPhoto() async {
    try {
      final bytes = await ImageCompressor.pickPhoto();
      if (mounted && bytes != null) setState(() => _photo = bytes);
    } catch (error) {
      if (mounted) _message(error.toString().replaceFirst('Bad state: ', ''));
    }
  }

  Future<void> _locateMe() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _message('Izin lokasi tidak tersedia. Pilih titik langsung di peta.');
        return;
      }
      final position = await Geolocator.getCurrentPosition();
      final point = LatLng(position.latitude, position.longitude);
      if (!mounted) return;
      setState(() => _location = point);
      _mapController.move(point, 15);
    } catch (_) {
      if (mounted) {
        _message('Lokasi tidak dapat ditemukan. Pilih titik langsung di peta.');
      }
    }
  }

  bool _canContinue() {
    if (_step == 0) {
      if (_photo == null) {
        _message('Tambahkan foto makanan terlebih dahulu.');
        return false;
      }
      if (_name.text.trim().isEmpty || _categoryIndex >= _categories.length) {
        _message('Isi nama makanan dan pilih kategori terlebih dahulu.');
        return false;
      }
      return true;
    }
    if (_step == 1) {
      final portions = int.tryParse(_portions.text) ?? 0;
      if (portions <= 0) {
        _message('Jumlah porsi harus lebih dari 0.');
        return false;
      }
      if (context.read<AuthProvider>().user!.role == 'DONOR_INDIVIDUAL' &&
          portions > 20) {
        _message(
          'Donatur individu dapat memberikan maksimal 20 porsi per listing.',
        );
        return false;
      }
      if (_deadline.isBefore(_productionAt)) {
        _message('Batas pengambilan harus setelah waktu produksi.');
        return false;
      }
      final storageMethod = _storage.text.toLowerCase();
      final needsCoolingLimit =
          !storageMethod.contains('pendingin') &&
          !storageMethod.contains('refriger') &&
          !storageMethod.contains('beku');
      if (needsCoolingLimit &&
          _deadline.difference(_productionAt) > const Duration(hours: 4)) {
        _message(
          'Makanan matang tanpa pendingin harus diambil maksimal 4 jam setelah diproduksi.',
        );
        return false;
      }
      return true;
    }
    if (_address.text.trim().isEmpty) {
      _message('Masukkan alamat lengkap lokasi pengambilan.');
      return false;
    }
    return true;
  }

  Future<void> _submit() async {
    if (!_canContinue()) return;
    setState(() => _saving = true);
    try {
      final api = context.read<ApiClient>();
      await api.dio.post<void>(
        ApiRoutes.foodListings,
        data: FormData.fromMap({
          'name': _name.text.trim(),
          'description': _description.text.trim(),
          'category_id': _categories[_categoryIndex]['id'].toString(),
          'total_portions': int.parse(_portions.text),
          'storage_method': _storage.text.trim(),
          'notes': _notes.text.trim(),
          'production_at': _productionAt.toUtc().toIso8601String(),
          'pickup_deadline': _deadline.toUtc().toIso8601String(),
          'pickup_location': {
            'address': _address.text.trim(),
            'latitude': _location.latitude,
            'longitude': _location.longitude,
          },
          'tag_ids': _foodTags
              .where((tag) => _tags.contains(tag['name']?.toString()))
              .map((tag) => tag['id'].toString())
              .toList(),
          'photo': MultipartFile.fromBytes(
            _photo!,
            filename: 'sesaji-donation.jpg',
          ),
        }),
      );
      if (!mounted) return;
      _message('Donasi berhasil dipublikasikan.');
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) _message(context.read<ApiClient>().messageFor(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(
        'Buat donasi',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null && _categories.isEmpty
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _loading = true;
                        _error = null;
                      });
                      _loadCategories();
                    },
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          )
        : Form(
            key: _formKey,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Row(
                    children: List.generate(
                      3,
                      (index) => Expanded(
                        child: Container(
                          margin: const EdgeInsets.only(right: 6),
                          height: 4,
                          decoration: BoxDecoration(
                            color: index <= _step
                                ? const Color(0xFF124B3D)
                                : const Color(0xFFDDE4DC),
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      _step == 0
                          ? _foodStep()
                          : _step == 1
                          ? _detailsStep()
                          : _locationStep(),
                    ],
                  ),
                ),
                _footer(),
              ],
            ),
          ),
  );

  Widget _foodStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '1. Ceritakan makanan',
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 14),
      InkWell(
        onTap: _pickPhoto,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 180,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF3DE),
            borderRadius: BorderRadius.circular(18),
          ),
          child: _photo == null
              ? const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_a_photo_outlined,
                      size: 34,
                      color: Color(0xFF50745C),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Tambah foto makanan',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Foto dikompres otomatis hingga di bawah 500 KB',
                      style: TextStyle(fontSize: 12, color: Color(0xFF65736C)),
                    ),
                  ],
                )
              : ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Image.memory(_photo!, fit: BoxFit.cover),
                ),
        ),
      ),
      const SizedBox(height: 16),
      TextFormField(
        controller: _name,
        decoration: const InputDecoration(
          labelText: 'Nama makanan',
          hintText: 'Contoh: Nasi kotak ayam',
        ),
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _description,
        minLines: 2,
        maxLines: 3,
        decoration: const InputDecoration(labelText: 'Deskripsi singkat'),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<int>(
        initialValue: _categories.isEmpty ? null : _categoryIndex,
        decoration: const InputDecoration(labelText: 'Kategori'),
        items: List.generate(
          _categories.length,
          (index) => DropdownMenuItem(
            value: index,
            child: Text(_categories[index]['name']?.toString() ?? 'Kategori'),
          ),
        ),
        onChanged: (value) => setState(() => _categoryIndex = value ?? 0),
      ),
    ],
  );

  Widget _detailsStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '2. Porsi dan keamanan pangan',
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _portions,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: 'Jumlah porsi',
          prefixIcon: Icon(Icons.restaurant),
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _storage,
        decoration: const InputDecoration(
          labelText: 'Cara penyimpanan',
          hintText: 'Contoh: tanpa pendingin, dalam wadah tertutup',
        ),
      ),
      const SizedBox(height: 16),
      const Text(
        'Label makanan',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      Wrap(
        spacing: 8,
        children: _foodTags.map((tag) {
          final name = tag['name']?.toString() ?? '';
          return FilterChip(
            label: Text(name),
            selected: _tags.contains(name),
            onSelected: (selected) =>
                setState(() => selected ? _tags.add(name) : _tags.remove(name)),
          );
        }).toList(),
      ),
      const SizedBox(height: 8),
      _dateRow(
        'Waktu produksi',
        _productionAt,
        (value) => setState(() => _productionAt = value),
      ),
      _dateRow(
        'Batas pengambilan',
        _deadline,
        (value) => setState(() => _deadline = value),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _notes,
        maxLines: 2,
        decoration: const InputDecoration(labelText: 'Catatan tambahan'),
      ),
      const SizedBox(height: 8),
      const Text(
        'Pastikan makanan tersimpan dengan aman dan informasi alergen dicantumkan.',
        style: TextStyle(color: Color(0xFF65736C), height: 1.4),
      ),
    ],
  );

  Widget _dateRow(
    String label,
    DateTime selected,
    ValueChanged<DateTime> onSelect,
  ) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.schedule, color: Color(0xFF124B3D)),
    title: Text(label),
    subtitle: Text(
      '${selected.day.toString().padLeft(2, '0')}/${selected.month.toString().padLeft(2, '0')}/${selected.year} · ${selected.hour.toString().padLeft(2, '0')}.${selected.minute.toString().padLeft(2, '0')}',
    ),
    trailing: const Icon(Icons.edit_calendar_outlined),
    onTap: () async {
      final date = await showDatePicker(
        context: context,
        initialDate: selected,
        firstDate: DateTime.now().subtract(const Duration(days: 1)),
        lastDate: DateTime.now().add(const Duration(days: 365)),
      );
      if (date == null || !mounted) return;
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(selected),
      );
      if (time != null) {
        onSelect(
          DateTime(date.year, date.month, date.day, time.hour, time.minute),
        );
      }
    },
  );

  Widget _locationStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '3. Titik pengambilan',
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      const Text(
        'Geser peta lalu ketuk lokasi pengambilan makanan.',
        style: TextStyle(color: Color(0xFF65736C)),
      ),
      const SizedBox(height: 14),
      ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: 300,
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _location,
                  initialZoom: 13,
                  onTap: (tapPosition, point) =>
                      setState(() => _location = point),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.sesaji_android_web',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _location,
                        width: 48,
                        height: 48,
                        child: const Icon(
                          Icons.location_pin,
                          size: 44,
                          color: Color(0xFFB64F37),
                        ),
                      ),
                    ],
                  ),
                  RichAttributionWidget(
                    attributions: [
                      TextSourceAttribution(
                        '© OpenStreetMap contributors',
                        onTap: () => launchUrl(
                          Uri.parse('https://www.openstreetmap.org/copyright'),
                          mode: LaunchMode.externalApplication,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Positioned(
                right: 12,
                top: 12,
                child: FloatingActionButton.small(
                  heroTag: 'locate-me',
                  tooltip: 'Gunakan lokasi saya',
                  onPressed: _locateMe,
                  child: const Icon(Icons.my_location),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _address,
        maxLines: 2,
        decoration: const InputDecoration(
          labelText: 'Alamat lengkap',
          hintText: 'Jalan, nomor, kelurahan, kecamatan',
        ),
      ),
      const SizedBox(height: 6),
      Text(
        'Koordinat: ${_location.latitude.toStringAsFixed(5)}, ${_location.longitude.toStringAsFixed(5)}',
        style: const TextStyle(color: Color(0xFF65736C), fontSize: 12),
      ),
    ],
  );

  Widget _footer() => Container(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: Color(0xFFE8ECE5))),
    ),
    child: Row(
      children: [
        if (_step > 0)
          OutlinedButton(
            onPressed: _saving ? null : () => setState(() => _step--),
            child: const Text('Kembali'),
          ),
        const Spacer(),
        FilledButton(
          onPressed: _saving
              ? null
              : () {
                  if (_step < 2) {
                    if (_canContinue()) setState(() => _step++);
                  } else {
                    _submit();
                  }
                },
          child: _saving
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_step == 2 ? 'Publikasikan donasi' : 'Lanjutkan'),
        ),
      ],
    ),
  );
}
