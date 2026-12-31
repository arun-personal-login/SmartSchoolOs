import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/ui.dart';
import 'app_controller.dart';

class UserManagementScreen extends StatefulWidget {
  final AppController c;
  const UserManagementScreen({super.key, required this.c});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  late Future<List<AuthUser>> _future;
  static const _roles = ['Admin','Teacher','Parent','Student','Principal','HOD','Accountant','Transport','Super Admin'];

  @override
  void initState() { super.initState(); _reload(); }
  void _reload() { _future = widget.c.api.listUsers(); }

  Future<void> _refresh() async { setState(_reload); }

  Future<void> _create() async {
    final name = TextEditingController();
    final email = TextEditingController();
    final phone = TextEditingController();
    final pass = TextEditingController();
    String role = 'Teacher';
    final ok = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) =>
      AlertDialog(title: const Text('Add user'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
        TextField(controller: email, decoration: const InputDecoration(labelText: 'Email')),
        TextField(controller: phone, decoration: const InputDecoration(labelText: 'Phone')),
        DropdownButtonFormField<String>(value: role, items: _roles.map((r)=>DropdownMenuItem(value:r,child:Text(r))).toList(), onChanged: (v)=>setD(()=>role=v??role), decoration: const InputDecoration(labelText:'Role')),
        TextField(controller: pass, decoration: const InputDecoration(labelText: 'Temporary password')),
      ])), actions: [
        TextButton(onPressed: ()=>Navigator.pop(ctx,false), child: const Text('Cancel')),
        FilledButton(onPressed: ()=>Navigator.pop(ctx,true), child: const Text('Create')),
      ])));
    if (ok != true) return;
    try {
      await widget.c.api.createUser(name: name.text.trim(), email: email.text.trim(), phone: phone.text.trim(), password: pass.text, role: role);
      widget.c.notify('User created');
      _refresh();
    } catch (e) { widget.c.notify('Error: $e'); }
  }

  Future<void> _edit(AuthUser u) async {
    final name = TextEditingController(text: u.name);
    final email = TextEditingController(text: u.email);
    final phone = TextEditingController(text: u.phone);
    final pass = TextEditingController();
    String role = u.role;
    bool active = u.active;
    final ok = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) =>
      AlertDialog(title: Text('Edit ${u.name}'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
        TextField(controller: email, decoration: const InputDecoration(labelText: 'Email')),
        TextField(controller: phone, decoration: const InputDecoration(labelText: 'Phone')),
        DropdownButtonFormField<String>(value: role, items: _roles.map((r)=>DropdownMenuItem(value:r,child:Text(r))).toList(), onChanged: (v)=>setD(()=>role=v??role), decoration: const InputDecoration(labelText:'Role')),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Active'), value: active, onChanged: (v)=>setD(()=>active=v)),
        TextField(controller: pass, decoration: const InputDecoration(labelText: 'New password (optional)')),
      ])), actions: [
        TextButton(onPressed: ()=>Navigator.pop(ctx,false), child: const Text('Cancel')),
        FilledButton(onPressed: ()=>Navigator.pop(ctx,true), child: const Text('Save')),
      ])));
    if (ok != true) return;
    try {
      await widget.c.api.updateUser(u.id, name: name.text.trim(), email: email.text.trim(), phone: phone.text.trim(), role: role, active: active, newPassword: pass.text);
      widget.c.notify('User updated');
      _refresh();
    } catch (e) { widget.c.notify('Error: $e'); }
  }

  Future<void> _delete(AuthUser u) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Delete user?'),
      content: Text('Delete ${u.name} (${u.email})? This cannot be undone.'),
      actions: [TextButton(onPressed: ()=>Navigator.pop(ctx,false), child: const Text('Cancel')),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: kBad), onPressed: ()=>Navigator.pop(ctx,true), child: const Text('Delete'))]));
    if (ok != true) return;
    try { await widget.c.api.deleteUser(u.id); widget.c.notify('User deleted'); _refresh(); }
    catch (e) { widget.c.notify('Error: $e'); }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'User management', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Manage real login accounts (stored in Supabase Postgres). Admin/Super Admin only.', style: TextStyle(color: kMuted)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          PillButton(label: 'Add user', onPressed: _create),
          PillButton(label: 'Refresh', onPressed: _refresh),
        ]),
      ])),
      FutureBuilder<List<AuthUser>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()));
          if (snap.hasError) return SectionCard(title: 'Users', child: Text('Could not load users: ${snap.error}', style: const TextStyle(color: kBad)));
          final users = snap.data ?? const <AuthUser>[];
          return SectionCard(title: 'Users (${users.length})', child: Column(children: users.map((u) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              CircleAvatar(backgroundColor: (kHue[u.role] ?? kInk).withOpacity(.15), child: Text(u.name.isNotEmpty ? u.name[0].toUpperCase() : '?', style: TextStyle(color: kHue[u.role] ?? kInk, fontWeight: FontWeight.w800))),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(u.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text('${u.email} • ${u.role}${u.active ? '' : ' • disabled'}', style: const TextStyle(fontSize: 12, color: kMuted)),
              ])),
              IconButton(onPressed: ()=>_edit(u), icon: const Icon(Icons.edit_outlined)),
              IconButton(onPressed: ()=>_delete(u), icon: const Icon(Icons.delete_outline, color: kBad)),
            ]),
          )).toList()));
        },
      ),
    ]);
  }
}
