import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../services/api/api_auth_service.dart';
import '../../services/api/api_notification_service.dart';
import '../../theme/app_theme.dart';
import '../../services/firebase/firestore_backup.dart';
import 'dart:convert';

/// Admin tab: broadcast notifications, view platform notifications and
/// activity log, and download a database backup.
class AdminActivityTab extends StatefulWidget {
  const AdminActivityTab({super.key});

  @override
  State<AdminActivityTab> createState() => _AdminActivityTabState();
}

class _AdminActivityTabState extends State<AdminActivityTab> {
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  String _audience = 'all';
  bool _sending = false;

  List<Map<String, dynamic>> _notifications = [];
  List<Map<String, dynamic>> _activity = [];
  bool _loading = true;
  String? _error;

  static const _audiences = {
    'all': 'Everyone',
    'student': 'Students only',
    'teacher': 'Teachers only',
    'admin': 'Admins only',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiNotificationService.instance.getAllForAdmin(),
        ApiNotificationService.instance.getActivity(),
      ]);
      if (!mounted) return;
      setState(() {
        _notifications = results[0];
        _activity = results[1];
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

  Future<void> _sendBroadcast() async {
    final title = _titleController.text.trim();
    final message = _messageController.text.trim();
    if (title.isEmpty || message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title and message are required.')),
      );
      return;
    }

    setState(() => _sending = true);
    try {
      final count = await ApiNotificationService.instance.broadcast(
        title: title,
        message: message,
        role: _audience == 'all' ? null : _audience,
      );
      _titleController.clear();
      _messageController.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Notification sent to $count user(s).')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not send notification: $e')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _downloadBackup() async {
    try {
      final token = await ApiAuthService.instance.getCurrentToken();
      if (token == null || token.isEmpty) {
        throw Exception('Please sign in again.');
      }
      final backup = await FirestoreBackup.exportAll();
      final bytes = Uint8List.fromList(utf8.encode(backup));
      final fileName = 'tilawa_backup_${DateTime.now().millisecondsSinceEpoch}.json';
      final uri = await FilePicker.saveFile(
        dialogTitle: 'Save database backup',
        fileName: fileName,
        bytes: bytes,
        mimeType: 'application/json',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(uri != null
              ? 'Backup saved to ${uri.scheme == 'file' ? uri.toFilePath() : uri.toString()}.'
              : 'Backup generated (${(bytes.length / 1024).toStringAsFixed(1)} KB) but the save was cancelled.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Backup failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Send announcement',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Title',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      labelText: 'Message',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _audience,
                    decoration: const InputDecoration(
                      labelText: 'Audience',
                      border: OutlineInputBorder(),
                    ),
                    items: _audiences.entries
                        .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                        .toList(),
                    onChanged: (v) => setState(() => _audience = v ?? 'all'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _sending ? null : _sendBroadcast,
                    icon: _sending
                        ? const SizedBox(
                            width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.send),
                    label: Text(_sending ? 'Sending…' : 'Send notification'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.backup_outlined, color: AppColors.emerald),
              title: const Text('Database backup'),
              subtitle: const Text('Download a full SQL backup of all data.'),
              trailing: FilledButton.tonal(
                onPressed: _downloadBackup,
                child: const Text('Download'),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
          else if (_error != null)
            Center(child: Text('Could not load: $_error'))
          else ...[
            const Text('Recent notifications',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (_notifications.isEmpty)
              const Text('No notifications sent yet.')
            else
              ..._notifications.take(20).map((n) => Card(
                    child: ListTile(
                      leading: Icon(
                        (n['is_read'] == 1 || n['is_read'] == true)
                            ? Icons.notifications_none
                            : Icons.notifications_active,
                        color: AppColors.emerald,
                      ),
                      title: Text((n['title'] ?? '').toString()),
                      subtitle: Text(
                        '${n['user_name'] ?? 'User'} · ${n['message'] ?? ''}\n${n['created_at'] ?? ''}',
                      ),
                      isThreeLine: true,
                    ),
                  )),
            const SizedBox(height: 16),
            const Text('Activity log',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (_activity.isEmpty)
              const Text('No admin activity recorded yet.')
            else
              ..._activity.take(30).map((a) => Card(
                    child: ListTile(
                      dense: true,
                      leading: const Icon(Icons.history, size: 20),
                      title: Text('${a['action'] ?? ''} — ${a['user_name'] ?? 'system'}'),
                      subtitle: Text('${a['details'] ?? ''}\n${a['created_at'] ?? ''}'),
                      isThreeLine: true,
                    ),
                  )),
          ],
        ],
      ),
    );
  }
}
