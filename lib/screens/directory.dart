import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import '../service/api_service.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/legacy_host.dart';
import 'profile.dart';

class DirectoryScreen extends StatefulWidget {
  final List<Widget> actions;

  final String currentUserId; // the person who is logged in

  const DirectoryScreen({
    super.key,
    required this.currentUserId,
    this.actions = const [],
  });

  @override
  State<DirectoryScreen> createState() => _DirectoryState();
}

class _DirectoryState extends State<DirectoryScreen> {
  Timer? timer;

  bool loading = false;

  String q = '';
  String city = '';
  String status = '';
  String error = '';

  List<Map<String, dynamic>> rows = [];
  List<int> cursors = [0];

  int page = 0;
  int request = 0;

  Map<String, dynamic>? stats;
  int statsRequest = 0;

  @override
  void initState() {
    super.initState();
    load();
    loadStats();
  }

  // Record counts. Loaded separately so the list never waits for them.
  Future<void> loadStats() async {
    final token = ++statsRequest;
    final r = await ApiService.stats(city: city, status: status);
    if (!mounted || token != statsRequest) return;
    setState(() => stats = r['status'] == true ? r : null);
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  // Reset pagination and load filtered users
  void reset() {
    timer?.cancel();

    setState(() {
      page = 0;
      cursors = [0];
    });

    load();
    loadStats();
  }

  // Fetch users from PHP API
  Future<void> load() async {
    final token = ++request;

    setState(() {
      loading = true;
      error = '';
    });

    try {
      final r = await ApiService.users(
        after: cursors[page],
        q: q,
        city: city,
        status: status,
      );

      if (!mounted || token != request) return;

      setState(() {
        loading = false;

        if (r['status'] == true && r['users'] is List) {
          rows = (r['users'] as List)
              .whereType<Map<String, dynamic>>()
              .toList();
        } else {
          rows = [];
          error = '${r['message'] ?? 'Directory unavailable'}';
        }
      });
    } catch (e) {
      if (!mounted || token != request) return;

      setState(() {
        loading = false;
        rows = [];
        error = 'Failed to load users. Please try again.';
      });
    }
  }

  // Search debounce
  void searchChanged() {
    timer?.cancel();

    timer = Timer(const Duration(milliseconds: 400), reset);
  }

  // Previous page
  void previousPage() {
    if (loading || page == 0) return;

    setState(() {
      page--;
    });

    load();
  }

  // Next page
  void nextPage() {
    if (loading || rows.length < 25) return;

    final id = int.tryParse('${rows.last['id']}');

    if (id == null) return;

    setState(() {
      if (cursors.length > page + 1) {
        cursors = cursors.sublist(0, page + 1);
      }

      cursors.add(id);
      page++;
    });

    load();
  }

  // Open user profile
  Future<void> openProfile(Map<String, dynamic> user) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          id: '${user['id']}',
          currentUserId: widget.currentUserId,
        ),
      ),
    );
    if (!mounted) return;
    load(); // show edits and deactivation
    loadStats();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User directory'),
        actions: widget.actions,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(child: buildHeader()),
                      buildUserList(),
                    ],
                  ),
                ),
                buildPager(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Deactivate from the list (swipe). Never offered for your own row.
  Future<void> deactivateFromList(Map<String, dynamic> user) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Deactivate User?'),
        content: Text('${user['name']} will no longer be able to log in.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text(
              'Deactivate',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final r = await ApiService.deactivate('${user['id']}');
    if (!mounted) return;
    final done = r['status'] == true;
    showMessage(
      context,
      done ? 'User deactivated' : '${r['message'] ?? 'Deactivation failed'}',
      success: done,
    );
    if (done) {
      load();
      loadStats();
    }
  }

  // Which records are on this page, for example 1 - 25
  String showingText() {
    final first = page * 25 + 1;
    final last = page * 25 + rows.length;
    // The total is not known for a text search
    final total = q.isEmpty ? (stats?['matching'] ?? stats?['total']) : null;
    final of = total == null ? '' : ' of ${indianNumber(total)}';
    return 'Showing ${indianNumber(first)} - ${indianNumber(last)}$of';
  }

  // Counts, search box and filters
  Widget buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          if (stats != null) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                countChip('Total users', stats!['total']),
                countChip('Active', stats!['active']),
                countChip('Inactive', stats!['inactive']),
                countChip('Login records', stats!['logins']),
                if (stats!['matching'] != null)
                  countChip('Matching filters', stats!['matching']),
              ],
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            decoration: const InputDecoration(
              labelText: 'Name, email or mobile prefix',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (v) {
              q = v.trim();
              searchChanged();
            },
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(
              labelText: 'City (exact match)',
              prefixIcon: Icon(Icons.location_city),
              border: OutlineInputBorder(),
            ),
            onChanged: (v) {
              city = v.trim();
              searchChanged();
            },
          ),
          const SizedBox(height: 8),
          DropdownButton<String>(
            value: status,
            isExpanded: true,
            items: const [
              DropdownMenuItem(value: '', child: Text('All statuses')),
              DropdownMenuItem(value: 'active', child: Text('Active')),
              DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
            ],
            onChanged: (v) {
              status = v ?? '';
              reset();
            },
          ),
        ],
      ),
    );
  }

  // Indian grouping: last 3 digits, then pairs (1000200 -> 10,00,200)
  String indianNumber(Object? value) => '$value'.replaceAllMapped(
    RegExp(r'(\d)(?=(\d\d)+\d$)'),
    (m) => '${m[1]},',
  );

  Widget countChip(String label, Object? value) =>
      Chip(label: Text('$label: ${indianNumber(value)}'));

  Widget buildPager() {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (!loading && rows.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(showingText()),
            ),
          TextButton(
            onPressed: loading || page == 0 ? null : previousPage,
            child: const Text('Previous'),
          ),
          const SizedBox(width: 8),
          Text('Page ${page + 1}'),
          const SizedBox(width: 8),
          TextButton(
            onPressed: loading || rows.length < 25 ? null : nextPage,
            child: const Text('Next'),
          ),
        ],
      ),
    );
  }

  // Loading, error, empty or the 25 users of this page
  Widget buildUserList() {
    if (loading) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: SpinKitThreeBounce(color: Colors.blue, size: 32)),
      );
    }

    if (error.isNotEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48),
              Text(error, textAlign: TextAlign.center),
              TextButton(
                onPressed: () {
                  load();
                  loadStats();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (rows.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: Text('No results')),
      );
    }

    return SliverList.builder(
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final user = rows[index];

        return LegacyHost(
          child: Slidable(
            key: ValueKey(user['id']),
            endActionPane: ActionPane(
              motion: const DrawerMotion(),
              children: [
                SlidableAction(
                  onPressed: (_) => openProfile(user),
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  icon: Icons.person,
                  label: 'Profile',
                ),
                if ('${user['id']}' != widget.currentUserId &&
                    user['status'] == 'active')
                  SlidableAction(
                    onPressed: (_) => deactivateFromList(user),
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    icon: Icons.block,
                    label: 'Deactivate',
                  ),
              ],
            ),
            child: Card(
              child: ListTile(
                // record number: 1-25 on page 1, 26-50 on page 2
                leading: CircleAvatar(
                  child: FittedBox(
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Text('${page * 25 + index + 1}'),
                    ),
                  ),
                ),
                title: Text('${user['name']}'),
                subtitle: Text('${user['email']}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openProfile(user),
              ),
            ),
          ),
        );
      },
    );
  }
}
