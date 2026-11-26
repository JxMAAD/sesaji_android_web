import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_client.dart';
import '../../core/image_compressor.dart';
import '../../models/app_user.dart';
import '../../models/food_listing.dart';
import '../../providers/auth_provider.dart';
import '../../providers/impact_notification_provider.dart';
import '../../providers/listing_provider.dart';
import '../../providers/request_provider.dart';
import '../../providers/volunteer_provider.dart';

class AndroidHomeScreen extends StatefulWidget {
  const AndroidHomeScreen({super.key});

  @override
  State<AndroidHomeScreen> createState() => _AndroidHomeScreenState();
}

class _AndroidHomeScreenState extends State<AndroidHomeScreen> {
  int _tab = 0;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _load() {
    final role = context.read<AuthProvider>().user?.role.toUpperCase() ?? '';
    if (role.startsWith('DONOR')) {
      context.read<ListingProvider>().fetchListings(ownOnly: true);
      context.read<RequestProvider>().fetchRequests();
    } else if (role == 'RECEIVER') {
      context.read<ListingProvider>().fetchListings(ownOnly: true);
      context.read<RequestProvider>().fetchRequests();
    } else if (role == 'VOLUNTEER') {
      context.read<VolunteerProvider>().fetchTasks();
    }
    context.read<ImpactNotificationProvider>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user!;
    final role = user.role.toUpperCase();
    final isVolunteer = role == 'VOLUNTEER';
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.volunteer_activism, color: Color(0xFF124B3D)),
            SizedBox(width: 9),
            Text(
              'SESAJI',
              style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.2),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifikasi',
            onPressed: () => _showNotifications(context),
            icon: const Icon(Icons.notifications_none),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: context.read<AuthProvider>().signOut,
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _load(),
        child: IndexedStack(
          index: _tab,
          children: [
            _home(user.fullName, role),
            isVolunteer ? _tasks() : _explore(),
            _requests(),
            _profile(user.fullName, role, user.accountStatus),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Jelajahi',
          ),
          NavigationDestination(
            icon: Icon(Icons.inbox_outlined),
            selectedIcon: Icon(Icons.inbox),
            label: 'Aktivitas',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _home(String name, String role) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
    children: [
      Text(
        'Halo, ${name.split(' ').first} 👋',
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w800,
          color: const Color(0xFF173D32),
        ),
      ),
      const SizedBox(height: 5),
      Text(_roleLabel(role), style: const TextStyle(color: Color(0xFF65736C))),
      const SizedBox(height: 20),
      _verificationBanner(role),
      const SizedBox(height: 18),
      if (role == 'RECEIVER') _impactCard(),
      if (role == 'VOLUNTEER') _volunteerStatus(),
      if (role.startsWith('DONOR')) _donorCallout(),
      const SizedBox(height: 22),
      Row(
        children: [
          Expanded(
            child: Text(
              role == 'VOLUNTEER'
                  ? 'Tugas di sekitar'
                  : role == 'DONOR_INDIVIDUAL' || role == 'DONOR_BUSINESS'
                  ? 'Listing saya'
                  : 'Rekomendasi untuk Anda',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _tab = 1),
            child: const Text('Lihat semua'),
          ),
        ],
      ),
      const SizedBox(height: 10),
      role == 'VOLUNTEER' ? _tasks(preview: true) : _listingPreview(),
    ],
  );

  String _roleLabel(String role) => switch (role) {
    'DONOR_INDIVIDUAL' => 'Donatur individu',
    'DONOR_BUSINESS' => 'Donatur bisnis',
    'RECEIVER' => 'Lembaga penerima',
    'VOLUNTEER' => 'Relawan pengantar',
    _ => 'Pengguna SESAJI',
  };

  Widget _verificationBanner(String role) {
    final status = context
        .watch<AuthProvider>()
        .user!
        .accountStatus
        .toUpperCase();
    final needsVerification =
        (role == 'DONOR_BUSINESS' || role == 'RECEIVER') &&
        status != 'VERIFIED';
    if (!needsVerification) return const SizedBox.shrink();
    return Semantics(
      label: 'Status verifikasi akun: ${_statusLabel(status)}',
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF2DF),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.pending_actions, color: Color(0xFF8A5813)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Verifikasi ${_statusLabel(status)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF68410F),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Akun Anda dalam mode lihat saja. Aksi transaksi terbuka setelah dokumen disetujui.',
                    style: TextStyle(color: Color(0xFF68410F), height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _statusLabel(String status) => switch (status) {
    'PENDING' => 'menunggu',
    'REJECTED' => 'ditolak',
    'SUSPENDED' => 'ditangguhkan',
    _ => 'belum terverifikasi',
  };

  Widget _donorCallout() => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: const Color(0xFF124B3D),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ada makanan berlebih?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Bagikan dengan komunitas di sekitar.',
                style: TextStyle(color: Color(0xFFD2E1D8)),
              ),
            ],
          ),
        ),
        FilledButton(
          onPressed: _createListing,
          child: const Text('Buat donasi'),
        ),
      ],
    ),
  );

  Widget _impactCard() => Consumer<ImpactNotificationProvider>(
    builder: (context, provider, _) {
      final portions = provider.impact['fulfilled_portions'] ?? '—';
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFEAF3DE),
                child: Icon(Icons.eco_outlined, color: Color(0xFF124B3D)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Dampak bersama',
                      style: TextStyle(color: Color(0xFF65736C)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$portions porsi tersalurkan',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: Color(0xFF173D32),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 16),
            ],
          ),
        ),
      );
    },
  );

  Widget _volunteerStatus() => Consumer<VolunteerProvider>(
    builder: (context, provider, _) => Card(
      child: SwitchListTile(
        title: const Text(
          'Siap bertugas',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: const Text('Tugas baru di sekitar akan muncul di sini.'),
        value: provider.isAvailable,
        onChanged: (value) async {
          try {
            await provider.setAvailability(value);
          } catch (error) {
            if (context.mounted) {
              _message(context.read<ApiClient>().messageFor(error));
            }
          }
        },
        secondary: const CircleAvatar(
          backgroundColor: Color(0xFFEAF3DE),
          child: Icon(Icons.delivery_dining, color: Color(0xFF124B3D)),
        ),
      ),
    ),
  );

  Widget _listingPreview() => Consumer<ListingProvider>(
    builder: (context, provider, _) => _listingState(provider, preview: true),
  );

  Widget _explore() => ListView(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
    children: [
      Text(
        'Jelajahi makanan',
        style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: _search,
        onSubmitted: (value) =>
            context.read<ListingProvider>().fetchListings(query: value),
        decoration: InputDecoration(
          hintText: 'Cari makanan',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(
            tooltip: 'Cari',
            onPressed: () => context.read<ListingProvider>().fetchListings(
              query: _search.text,
            ),
            icon: const Icon(Icons.arrow_forward),
          ),
        ),
      ),
      const SizedBox(height: 16),
      Consumer<ListingProvider>(
        builder: (context, provider, _) => _listingState(provider),
      ),
    ],
  );

  Widget _listingState(ListingProvider provider, {bool preview = false}) {
    if (provider.isLoading && provider.listings.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(36),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (provider.errorMessage != null && provider.listings.isEmpty) {
      return _retry(provider.errorMessage!, provider.fetchListings);
    }
    if (provider.listings.isEmpty) {
      return _empty(
        'Belum ada makanan tersedia. Coba lagi nanti.',
        Icons.ramen_dining_outlined,
      );
    }
    final rows = preview
        ? provider.listings.take(3).toList()
        : provider.listings;
    return Column(children: rows.map(_listingCard).toList());
  }

  Future<void> _createListing() async {
    final user = context.read<AuthProvider>().user!;
    if (user.role == 'DONOR_INDIVIDUAL' && !user.isIndividualVerified) {
      _message('Verifikasi email atau nomor HP Anda sebelum membuat donasi.');
      return;
    }
    if ((user.role == 'DONOR_BUSINESS' || user.role == 'RECEIVER') &&
        !user.isVerified) {
      _message('Aksi transaksi terbuka setelah akun terverifikasi.');
      return;
    }
    if (user.role == 'DONOR_INDIVIDUAL') {
      final activeCount = context
          .read<ListingProvider>()
          .listings
          .where((listing) => listing.status == 'ACTIVE')
          .length;
      if (activeCount >= 3) {
        _message('Donatur individu dapat memiliki maksimal 3 listing aktif.');
        return;
      }
    }
    final created = await context.push<bool>('/listing/new');
    if (created == true && mounted) {
      context.read<ListingProvider>().fetchListings(ownOnly: true);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _openListing(FoodListing listing) async {
    final user = context.read<AuthProvider>().user!;
    if (user.role != 'RECEIVER') {
      _message('Detail listing tersedia untuk akun penerima.');
      return;
    }
    if (!user.isVerified) {
      _message('Aksi transaksi terbuka setelah akun penerima terverifikasi.');
      return;
    }
    final requests = context.read<RequestProvider>();
    final activeCount = requests.requests
        .where(
          (request) => const {
            'PENDING',
            'APPROVED',
            'IN_PROGRESS',
          }.contains(request['status']),
        )
        .length;
    if (activeCount >= 2) {
      _message(
        'Anda sudah memiliki 2 permintaan aktif. Selesaikan salah satunya terlebih dahulu.',
      );
      return;
    }
    final quantity = TextEditingController(text: '1');
    var method = 'SELF_PICKUP';
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Minta ${listing.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${listing.availablePortions} porsi tersedia'),
              const SizedBox(height: 12),
              TextField(
                controller: quantity,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Jumlah porsi'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: method,
                decoration: const InputDecoration(
                  labelText: 'Metode penerimaan',
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'SELF_PICKUP',
                    child: Text('Ambil sendiri'),
                  ),
                  DropdownMenuItem(
                    value: 'VOLUNTEER_DELIVERY',
                    child: Text('Diantar relawan'),
                  ),
                ],
                onChanged: (value) =>
                    setDialogState(() => method = value ?? method),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final amount = int.tryParse(quantity.text) ?? 0;
                if (amount < 1 || amount > listing.availablePortions) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Jumlah porsi melebihi stok tersedia.'),
                    ),
                  );
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Kirim permintaan'),
            ),
          ],
        ),
      ),
    );
    if (submitted != true || !mounted) return;
    try {
      await requests.createRequest(
        listingId: listing.id,
        quantity: int.parse(quantity.text),
        fulfillmentMethod: method,
      );
      if (mounted) _message('Permintaan berhasil dikirim kepada donatur.');
    } catch (error) {
      if (mounted) _message(context.read<ApiClient>().messageFor(error));
    }
  }

  Widget _listingCard(FoodListing listing) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Card(
      child: InkWell(
        onTap: () => _openListing(listing),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3DE),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: listing.imageUrl == null
                    ? const Icon(Icons.ramen_dining, color: Color(0xFF50745C))
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.network(
                          listing.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stack) =>
                              const Icon(Icons.ramen_dining),
                        ),
                      ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      listing.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF173D32),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      listing.categoryName ?? listing.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFF65736C)),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.restaurant,
                          size: 15,
                          color: Color(0xFF6B7D71),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${listing.availablePortions} porsi tersedia',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF65736C),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Icon(
                          Icons.access_time,
                          size: 15,
                          color: Color(0xFF6B7D71),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _deadline(listing.pickupDeadline),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF65736C),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Color(0xFF829087)),
            ],
          ),
        ),
      ),
    ),
  );

  String _deadline(DateTime? deadline) {
    if (deadline == null) return '—';
    final remaining = deadline.difference(DateTime.now());
    if (remaining.isNegative) return 'Kedaluwarsa';
    if (remaining.inHours > 0) return '${remaining.inHours} jam lagi';
    return '${remaining.inMinutes} menit lagi';
  }

  Widget _tasks({bool preview = false}) => Consumer<VolunteerProvider>(
    builder: (context, provider, _) {
      if (provider.currentTask != null) {
        return _assignedTask(provider.currentTask!);
      }
      if (provider.isLoading && provider.tasks.isEmpty) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(30),
            child: CircularProgressIndicator(),
          ),
        );
      }
      if (provider.errorMessage != null && provider.tasks.isEmpty) {
        return _retry(provider.errorMessage!, provider.fetchTasks);
      }
      if (provider.tasks.isEmpty) {
        return _empty(
          'Belum ada tugas di sekitar Anda.',
          Icons.delivery_dining,
        );
      }
      final rows = preview ? provider.tasks.take(2) : provider.tasks;
      return Column(
        children: rows
            .map(
              (task) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFF2DF),
                    child: Icon(
                      Icons.delivery_dining,
                      color: Color(0xFF8A5813),
                    ),
                  ),
                  title: Text(
                    task['listing_name']?.toString() ?? 'Pengantaran donasi',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Area ${task['area_summary'] ?? 'sekitar Anda'} · ${task['quantity_portions'] ?? '—'} porsi',
                  ),
                  trailing: FilledButton(
                    onPressed: task['status'] == 'OPEN'
                        ? () => _claimTask(task['id'].toString())
                        : null,
                    child: Text(task['status'] == 'OPEN' ? 'Ambil' : 'Lihat'),
                  ),
                ),
              ),
            )
            .toList(),
      );
    },
  );

  Widget _assignedTask(Map<String, dynamic> task) {
    final status = task['status']?.toString() ?? 'ASSIGNED';
    final nextStatus = switch (status) {
      'ASSIGNED' => 'PICKED_UP',
      'PICKED_UP' => 'DELIVERED',
      _ => null,
    };
    final taskId = task['id']?.toString() ?? '';
    final location = task['pickup_location'] is Map<String, dynamic>
        ? task['pickup_location'] as Map<String, dynamic>
        : <String, dynamic>{};
    final latitude = location['latitude'];
    final longitude = location['longitude'];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.delivery_dining, color: Color(0xFF124B3D)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    task['listing_name']?.toString() ?? 'Tugas pengantaran',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                ),
                _taskStatus(status),
              ],
            ),
            const SizedBox(height: 14),
            Text('Donatur: ${task['donor_name'] ?? 'Informasi tersedia'}'),
            const SizedBox(height: 4),
            Text('Penerima: ${task['receiver_name'] ?? 'Informasi tersedia'}'),
            const SizedBox(height: 4),
            Text(
              'Alamat: ${location['address'] ?? task['pickup_address'] ?? 'Alamat tersedia setelah tugas diambil'}',
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: [
                if (latitude != null && longitude != null)
                  OutlinedButton.icon(
                    onPressed: () => launchUrl(
                      Uri.parse(
                        'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude',
                      ),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.navigation_outlined),
                    label: const Text('Navigasi'),
                  ),
                if (nextStatus != null)
                  FilledButton(
                    onPressed: () => _updateTask(taskId, nextStatus),
                    child: Text(switch (nextStatus) {
                      'PICKED_UP' => 'Makanan diambil',
                      _ => 'Makanan diantar',
                    }),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _taskStatus(String status) {
    final label = switch (status) {
      'ASSIGNED' => 'Ditugaskan',
      'PICKED_UP' => 'Diambil',
      'DELIVERED' => 'Diantar',
      _ => status,
    };
    return Semantics(
      label: 'Status tugas: $label',
      child: Chip(
        avatar: const Icon(Icons.circle, size: 10, color: Color(0xFF27834D)),
        label: Text(label),
      ),
    );
  }

  Future<void> _updateTask(String id, String status) async {
    final code = TextEditingController();
    Uint8List? evidence;
    final form = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Perbarui tugas'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (status == 'DELIVERED')
                TextField(
                  controller: code,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: const InputDecoration(
                    labelText: 'Kode serah-terima 4 digit',
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () async {
                  final image = await ImageCompressor.pickPhoto();
                  if (image != null) setDialogState(() => evidence = image);
                },
                icon: Icon(
                  evidence == null
                      ? Icons.add_a_photo_outlined
                      : Icons.check_circle_outline,
                ),
                label: Text(
                  evidence == null ? 'Ambil foto bukti' : 'Foto bukti siap',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (status == 'DELIVERED' &&
                    !RegExp(r'^\d{4}$').hasMatch(code.text)) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Masukkan kode serah-terima 4 digit.'),
                    ),
                  );
                  return;
                }
                if (evidence == null) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Foto bukti wajib dilampirkan.'),
                    ),
                  );
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Kirim'),
            ),
          ],
        ),
      ),
    );
    if (form != true || !mounted) return;
    try {
      await context.read<VolunteerProvider>().updateTaskStatus(
        id,
        status,
        handoverCode: status == 'DELIVERED' ? code.text : null,
        evidence: evidence,
      );
    } catch (error) {
      if (mounted) _message(context.read<ApiClient>().messageFor(error));
    }
  }

  Future<void> _claimTask(String taskId) async {
    try {
      await context.read<VolunteerProvider>().claimTask(taskId);
      if (mounted) {
        _message(
          'Tugas berhasil diambil. Alamat lengkap kini tersedia di detail tugas.',
        );
      }
    } catch (error) {
      if (mounted) _message(context.read<ApiClient>().messageFor(error));
    }
  }

  Widget _requests() => Consumer<RequestProvider>(
    builder: (context, provider, _) {
      if (provider.isLoading && provider.requests.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }
      if (provider.errorMessage != null && provider.requests.isEmpty) {
        return _retry(provider.errorMessage!, provider.fetchRequests);
      }
      if (provider.requests.isEmpty) {
        return _empty(
          'Aktivitas permintaan akan tampil di sini.',
          Icons.inbox_outlined,
        );
      }
      return ListView(
        padding: const EdgeInsets.all(20),
        children: provider.requests
            .map(
              (request) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFEAF1E8),
                    child: Icon(Icons.receipt_long, color: Color(0xFF124B3D)),
                  ),
                  title: Text(
                    request['listing_name']?.toString() ?? 'Permintaan donasi',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${request['quantity_portions'] ?? '—'} porsi · ${_status(request['status']?.toString() ?? '')}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _requestActions(
                        request,
                        provider,
                        context.read<AuthProvider>().user!,
                      ),
                      IconButton(
                        tooltip: 'Laporkan masalah',
                        onPressed: () => context.push('/reports/new', extra: {
                          'listing_id': request['listing_id'],
                          'user_id': request['donor_user_id'],
                        }),
                        icon: const Icon(Icons.flag_outlined),
                      ),
                    ],
                  ),
                  onLongPress: () => context.push('/reports/new', extra: {
                    'listing_id': request['listing_id'],
                    'user_id': request['donor_user_id'],
                  }),
                ),
              ),
            )
            .toList(),
      );
    },
  );

  Widget _requestActions(
    Map<String, dynamic> request,
    RequestProvider provider,
    AppUser user,
  ) {
    final status = request['status']?.toString() ?? '';
    if (user.role.startsWith('DONOR') && status == 'PENDING') {
      return Wrap(
        children: [
          IconButton(
            tooltip: 'Setujui permintaan',
            onPressed:
                (user.role == 'DONOR_INDIVIDUAL'
                    ? user.isIndividualVerified
                    : user.isVerified)
                ? () => _respondToRequest(request, provider, approve: true)
                : null,
            icon: const Icon(
              Icons.check_circle_outline,
              color: Color(0xFF27834D),
            ),
          ),
          IconButton(
            tooltip: 'Tolak permintaan',
            onPressed:
                (user.role == 'DONOR_INDIVIDUAL'
                    ? user.isIndividualVerified
                    : user.isVerified)
                ? () => _respondToRequest(request, provider, approve: false)
                : null,
            icon: const Icon(Icons.cancel_outlined, color: Color(0xFFAD4733)),
          ),
        ],
      );
    }
    if (user.role == 'RECEIVER' &&
        const {'APPROVED', 'IN_PROGRESS'}.contains(status)) {
      final code = request['handover_code']?.toString();
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (code != null && code.isNotEmpty)
            Text(
              'Kode $code',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          TextButton(
            onPressed: user.isVerified
                ? () async {
                    try {
                      await provider.confirmReceived(request['id'].toString());
                      if (mounted) {
                        _message('Penerimaan berhasil dikonfirmasi.');
                      }
                    } catch (error) {
                      if (mounted) {
                        _message(context.read<ApiClient>().messageFor(error));
                      }
                    }
                  }
                : null,
            child: const Text('Konfirmasi terima'),
          ),
        ],
      );
    }
    if (user.role.startsWith('DONOR') && status == 'IN_PROGRESS') {
      return TextButton(
        onPressed: () async {
          try {
            await provider.confirmHandover(request['id'].toString());
            if (mounted) _message('Serah-terima berhasil dikonfirmasi.');
          } catch (error) {
            if (mounted) _message(context.read<ApiClient>().messageFor(error));
          }
        },
        child: const Text('Konfirmasi serah'),
      );
    }
    return Chip(label: Text(_status(status)));
  }

  Future<void> _respondToRequest(
    Map<String, dynamic> request,
    RequestProvider provider, {
    required bool approve,
  }) async {
    DateTime? start;
    DateTime? end;
    String? reason;
    if (approve) {
      final selectedDate = await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 60)),
      );
      if (selectedDate == null || !mounted) return;
      final selectedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );
      if (selectedTime == null || !mounted) return;
      start = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
        selectedTime.hour,
        selectedTime.minute,
      );
      end = start.add(const Duration(hours: 1));
    } else {
      final controller = TextEditingController();
      reason = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Tolak permintaan'),
          content: TextField(
            controller: controller,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Alasan penolakan'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Tolak'),
            ),
          ],
        ),
      );
      if (reason == null || reason.isEmpty || !mounted) return;
    }
    try {
      await provider.respond(
        requestId: request['id'].toString(),
        approve: approve,
        scheduledStart: start,
        scheduledEnd: end,
        rejectionReason: reason,
      );
      if (mounted) {
        _message(
          approve
              ? 'Permintaan disetujui dan jadwal ditetapkan.'
              : 'Permintaan ditolak.',
        );
      }
    } catch (error) {
      if (mounted) _message(context.read<ApiClient>().messageFor(error));
    }
  }

  String _status(String status) => switch (status) {
    'PENDING' => 'Menunggu',
    'APPROVED' => 'Disetujui',
    'REJECTED' => 'Ditolak',
    'COMPLETED' => 'Selesai',
    _ => status,
  };

  Widget _profile(String name, String role, String accountStatus) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Card(
        child: ListTile(
          minTileHeight: 82,
          leading: const CircleAvatar(
            radius: 26,
            backgroundColor: Color(0xFFEAF1E8),
            child: Icon(Icons.person, color: Color(0xFF124B3D)),
          ),
          title: Text(
            name,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          subtitle: Text(_roleLabel(role)),
        ),
      ),
      Card(
        child: ListTile(
          title: const Text('Status akun'),
          subtitle: Text(_status(accountStatus)),
          leading: const Icon(Icons.verified_user_outlined),
        ),
      ),
      if ((role == 'DONOR_BUSINESS' || role == 'RECEIVER') &&
          accountStatus.toUpperCase() != 'VERIFIED')
        Card(
          child: ListTile(
            title: const Text('Kirim dokumen verifikasi'),
            subtitle: const Text('Unggah dokumen usaha atau lembaga untuk ditinjau.'),
            leading: const Icon(Icons.upload_file),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/verification/new'),
          ),
        ),
      Card(
        child: ListTile(
          title: const Text('Pusat bantuan'),
          subtitle: const Text(
            'Hubungi tim SESAJI jika Anda membutuhkan bantuan.',
          ),
          leading: const Icon(Icons.help_outline),
        ),
      ),
    ],
  );

  Widget _empty(String text, IconData icon) => Container(
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      children: [
        Icon(icon, size: 36, color: const Color(0xFF829087)),
        const SizedBox(height: 10),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF65736C)),
        ),
      ],
    ),
  );

  Widget _retry(String text, Future<void> Function() onRetry) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      children: [
        const Icon(
          Icons.cloud_off_outlined,
          size: 38,
          color: Color(0xFFAD4733),
        ),
        const SizedBox(height: 10),
        Text(text, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Coba Lagi'),
        ),
      ],
    ),
  );

  Future<void> _showNotifications(BuildContext context) async {
    await context.read<ImpactNotificationProvider>().refresh();
    if (!context.mounted) return;
    final notifications = context
        .read<ImpactNotificationProvider>()
        .notifications;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: 440,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Notifikasi',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
                ),
              ),
              Expanded(
                child: notifications.isEmpty
                    ? const Center(child: Text('Belum ada notifikasi.'))
                    : ListView(
                        children: notifications
                            .map(
                              (item) => ListTile(
                                leading: const Icon(Icons.notifications_none),
                                title: Text(
                                  item['title']?.toString() ?? 'Pemberitahuan',
                                ),
                                subtitle: Text(item['body']?.toString() ?? ''),
                              ),
                            )
                            .toList(),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
