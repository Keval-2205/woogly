import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:timelines/timelines.dart';

import '../service/api_service.dart';
import '../widgets/app_snackbar.dart';


class ProfileScreen extends StatefulWidget {
  final String id;

  final List<Widget> actions;
  final String currentUserId; // the person who is logged in

  const ProfileScreen({
    super.key,
    required this.id,
    this.actions = const [],
    required this.currentUserId,
  });

  @override
  State<ProfileScreen> createState() => _ProfileState();
}

class _ProfileState extends State<ProfileScreen> {
  Map<String, dynamic>? user;
  List history = [];

  bool busy = true;
  String error = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  // Load user profile
  Future<void> load() async {
    setState(() {
      busy = true;
      error = '';
    });

    try {
      final r = await ApiService.profile(widget.id);

      if (!mounted) return;

      setState(() {
        busy = false;

        if (r['status'] == true && r['user'] is Map) {
          user = Map<String, dynamic>.from(r['user']);

          history = r['history'] is List ? r['history'] : [];
        } else {
          error = '${r['message'] ?? 'Profile unavailable'}';
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        busy = false;
        error = 'Database not reachable';
      });
    }
  }

  // Edit user profile
  Future<void> edit() async {
    final n = TextEditingController(text: '${user?['name'] ?? ''}');

    final city = TextEditingController(text: '${user?['city'] ?? ''}');

    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Edit Profile'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: n,
              decoration: const InputDecoration(
                labelText: 'Name',
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: city,
              decoration: const InputDecoration(
                labelText: 'City',
                prefixIcon: Icon(Icons.location_city),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    final name = n.text.trim();
    final place = city.text.trim();

    if (ok != true || !mounted) return;

    if (name.isEmpty) {
      showMessage(context, 'Name is required');
      return;
    }

    final r = await ApiService.update(widget.id, name, place);

    if (!mounted) return;

    if (r['status'] == true) {
      showMessage(context, 'Profile updated', success: true);
      load();
    } else {
      showMessage(context, '${r['message'] ?? 'Update failed'}');
    }
  }

  // Deactivate user
  Future<void> deactivateUser() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Deactivate User?'),
        content: const Text('This user will no longer be able to log in.'),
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

    final r = await ApiService.deactivate(widget.id);

    if (!mounted) return;

    if (r['status'] == true) {
      showMessage(context, 'User deactivated', success: true);
      Navigator.pop(context);
    } else {
      showMessage(context, '${r['message'] ?? 'Deactivation failed'}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Profile'),
        centerTitle: true,
        actions: widget.actions,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: buildBody(),
          ),
        ),
      ),
    );
  }

  Widget buildBody() {
    if (busy) {
      return const SpinKitThreeBounce(color: Colors.blue, size: 32);
    }

    if (error.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(error),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: load, child: const Text('Retry')),
          ],
        ),
      );
    }

    if (user == null) {
      return const Center(child: Text('User not found'));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Colors.teal.shade100,
                  child: const Icon(Icons.person, size: 36, color: Colors.teal),
                ),
                const SizedBox(height: 12),
                Text(
                  '${user!['name'] ?? ''}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text('Email: ${user!['email'] ?? ''}'),
                Text('Mobile: ${user!['mobile'] ?? ''}'),
                Text('City: ${user!['city'] ?? ''}'),
                Text('Status: ${user!['status'] ?? ''}'),
                Text('Created: ${user!['created_at'] ?? ''}'),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: [
                    ElevatedButton.icon(
                      onPressed: edit,
                      icon: const Icon(Icons.edit),
                      label: const Text('Edit'),
                    ),
                    if (widget.id != widget.currentUserId &&
                        user!['status'] == 'active')
                      ElevatedButton.icon(
                      onPressed: deactivateUser,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.block),
                      label: const Text('Deactivate'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        Text(
          'Last 10 Login Attempts',
          style: Theme.of(context).textTheme.titleLarge,
        ),

        const SizedBox(height: 12),

        if (history.isEmpty) const Text('No login history'),

        for (final h in history.take(10))
          TimelineTile(
            nodeAlign: TimelineNodeAlign.start,
            contents: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                '${h['attempted_at'] ?? ''} · '
                '${'${h['success']}' == '1' ? 'Success' : 'Failed'}',
              ),
            ),
            node: TimelineNode(
              indicator: const DotIndicator(color: Colors.blue),
              endConnector: const SolidLineConnector(color: Colors.grey),
            ),
          ),
      ],
    );
  }
}
