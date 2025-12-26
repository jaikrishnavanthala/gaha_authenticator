import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
// import 'package:google_sign_in/google_sign_in.dart'; // REMOVED: Logic moved to ViewModel
import '../viewmodels/main_view_model.dart';
import 'account_card.dart';
import 'qr_scanner_screen.dart';
import 'how_it_works_screen.dart';
// import 'transfer_screen.dart'; // REMOVED: Export/Import is now in SettingsScreen

class MainScreen extends StatefulWidget {
  final VoidCallback onLogout;
  const MainScreen({super.key, required this.onLogout});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";

  // Controllers for Manual Entry / Edit
  final _issuerController = TextEditingController();
  final _nameController = TextEditingController();
  final _secretController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final vm = Provider.of<MainViewModel>(context, listen: false);
      if (!vm.isUnlocked) await vm.authenticateUser();
      if (vm.isUnlocked) vm.initializeData();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _issuerController.dispose();
    _nameController.dispose();
    _secretController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      Provider.of<MainViewModel>(context, listen: false).lockApp();
    }
  }

  // --- ACTIONS ---

  // NOTE: Export/Import logic has been moved to SettingsScreen.
  // NOTE: Logout logic has been moved to SettingsScreen -> MainViewModel.

  // --- EDIT / DELETE / COPY ---
  void _showEditDialog(
      BuildContext context, String id, String issuer, String name) {
    _issuerController.text = issuer;
    _nameController.text = name;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Edit Account"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: _issuerController,
                decoration: const InputDecoration(labelText: "Service")),
            const SizedBox(height: 12),
            TextField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: "Account Name")),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              Provider.of<MainViewModel>(context, listen: false).renameAccount(
                  id, _issuerController.text, _nameController.text);
              Navigator.pop(ctx);
            },
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    return await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Delete Account?"),
            content: const Text("This action cannot be undone."),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text("Cancel")),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                  child: const Text("Delete")),
            ],
          ),
        ) ??
        false;
  }

  void _copyToClipboard(BuildContext context, String code) {
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text("Code copied"), duration: Duration(seconds: 1)));
  }

  void _showAddOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
                leading: const Icon(Icons.qr_code),
                title: const Text("Scan QR"),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const QRScannerScreen()));
                }),
            ListTile(
                leading: const Icon(Icons.keyboard),
                title: const Text("Manual Entry"),
                onTap: () {
                  Navigator.pop(ctx);
                  _showManualEntryDialog(context);
                }),
          ],
        ),
      ),
    );
  }

  void _showManualEntryDialog(BuildContext context) {
    _issuerController.clear();
    _nameController.clear();
    _secretController.clear();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Manual Entry"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: _issuerController,
                decoration: const InputDecoration(labelText: "Issuer")),
            TextField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: "Name")),
            TextField(
                controller: _secretController,
                decoration: const InputDecoration(labelText: "Secret")),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              if (_secretController.text.isNotEmpty) {
                Provider.of<MainViewModel>(context, listen: false).addAccount(
                    _issuerController.text,
                    _nameController.text,
                    _secretController.text);
                Navigator.pop(ctx);
              }
            },
            child: const Text("Save"),
          )
        ],
      ),
    );
  }

  // --- BUILD UI ---
  @override
  Widget build(BuildContext context) {
    final vm = Provider.of<MainViewModel>(context);
    final filteredAccounts = vm.accounts.where((acc) {
      final query = _searchQuery.toLowerCase();
      return acc.issuer.toLowerCase().contains(query) ||
          acc.accountName.toLowerCase().contains(query);
    }).toList();

    if (!vm.isUnlocked) {
      return Scaffold(
        body: Center(
            child: ElevatedButton(
                onPressed: vm.authenticateUser, child: const Text("Unlock"))),
      );
    }

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        final currentUser = snapshot.data;

        return Scaffold(
          key: _scaffoldKey,
          // DRAWER (Simplified: Removed Logout/Transfer here, moved to Settings)
          drawer: Drawer(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                UserAccountsDrawerHeader(
                  decoration: const BoxDecoration(
                    color: Color(0xFF6A0572), // GAHA Purple
                  ),
                  accountName:
                      Text(currentUser?.displayName ?? "GAHA Authenticator"),
                  accountEmail: Text(currentUser?.email ?? "Signed Out"),
                  currentAccountPicture: CircleAvatar(
                    backgroundColor: Colors.white,
                    backgroundImage: currentUser?.photoURL != null
                        ? NetworkImage(currentUser!.photoURL!)
                        : null,
                    child: currentUser?.photoURL == null
                        ? Text((currentUser?.email?[0] ?? "G").toUpperCase(),
                            style: const TextStyle(
                                fontSize: 40.0, color: Color(0xFF6A0572)))
                        : null,
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.cloud_done, color: Colors.green),
                  title: const Text("Backup is active"),
                  subtitle: const Text("Codes saved to Google Account"),
                  onTap: () {},
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.help_outline),
                  title: const Text("How it works"),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (ctx) => const HowItWorksScreen()));
                  },
                ),
              ],
            ),
          ),
          appBar: AppBar(
            title: const Text('GAHA Auth'),
            actions: [
              // CLOUD SYNC INDICATOR
              Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: Icon(
                  currentUser != null ? Icons.cloud_done : Icons.cloud_off,
                  color: currentUser != null ? Colors.green : Colors.grey,
                ),
              ),
              // NEW: SETTINGS BUTTON
              IconButton(
                icon: const Icon(Icons.settings),
                onPressed: () {
                  // Navigate to Settings Screen (defined in main.dart)
                  Navigator.of(context).pushNamed('/settings');
                },
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    hintText: "Search accounts...",
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
              ),
              Expanded(
                child: filteredAccounts.isEmpty
                    ? const Center(child: Text("No Accounts"))
                    : ListView.builder(
                        itemCount: filteredAccounts.length,
                        padding: const EdgeInsets.only(bottom: 80),
                        itemBuilder: (ctx, i) {
                          final acc = filteredAccounts[i];
                          return Dismissible(
                            key: ValueKey(acc.id),
                            background: Container(
                                color: Colors.blue,
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.only(left: 20),
                                child: const Icon(Icons.edit,
                                    color: Colors.white)),
                            secondaryBackground: Container(
                                color: Colors.red,
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                child: const Icon(Icons.delete,
                                    color: Colors.white)),
                            confirmDismiss: (dir) async {
                              if (dir == DismissDirection.startToEnd) {
                                _showEditDialog(context, acc.id, acc.issuer,
                                    acc.accountName);
                                return false;
                              } else {
                                return await _confirmDelete(context);
                              }
                            },
                            onDismissed: (dir) => vm.deleteAccount(acc.id),
                            child: GestureDetector(
                              onTap: () => _copyToClipboard(context,
                                  vm.currentCodes[acc.id] ?? "Wait..."),
                              child: AccountCard(
                                  account: acc,
                                  code: vm.currentCodes[acc.id] ?? "...",
                                  progress: vm.progress),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _showAddOptions(context),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}
