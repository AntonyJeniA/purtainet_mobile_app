import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/diary_provider.dart';
import '../../core/helpers/fuctions/toast_helper.dart';
import '../tickets_page/feedback_page.dart';

class DiaryTagListView extends StatefulWidget {
  final Map<String, dynamic> diaryItem;

  const DiaryTagListView({super.key, required this.diaryItem});

  @override
  State<DiaryTagListView> createState() => _DiaryTagListViewState();
}

class _DiaryTagListViewState extends State<DiaryTagListView> {
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _allUsers = [];
  List<dynamic> _filteredUsers = [];
  List<dynamic> _sharedUsers = [];
  bool _isLoading = true;

  // State to track selections
  // Key: uid, Value: Map with {selected: bool, auth: String, shareCode: String?}
  final Map<String, Map<String, dynamic>> _userSelections = {};

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final provider = context.read<DiaryProvider>();
    final code = widget.diaryItem['code']?.toString() ?? '';

    // Fetch parallelly
    final results = await Future.wait([
      provider.getProjectUsers(),
      provider.getSharedUsers(code),
    ]);

    final projectUsersResult = results[0];
    final sharedUsersResult = results[1];

    if (mounted) {
      if (projectUsersResult['success']) {
        _allUsers = projectUsersResult['data'] ?? [];
        _filteredUsers = List.from(_allUsers);
        
        // Initialize selections
        for (var user in _allUsers) {
          final uid = user['uid']?.toString() ?? '';
          
          // Disable logic based on user status
          final isBanned = user['banned_users']?.toString() == '1';
          final isVerified = user['verified_user']?.toString() == '1';
          final isDeactivated = user['deactivated_user']?.toString() == '1';
          final isEnabled = !isBanned && isVerified && !isDeactivated;

          _userSelections[uid] = {
            'selected': false,
            'auth': '1', // Default to View (1)
            'shareCode': null,
            'isEnabled': isEnabled,
          };
        }
      }

      if (sharedUsersResult['success']) {
        _sharedUsers = sharedUsersResult['data'] ?? [];
        
        // Update selections based on shared status
        for (var shared in _sharedUsers) {
          final uid = shared['user_id']?.toString() ?? '';
          if (_userSelections.containsKey(uid)) {
            _userSelections[uid]!['selected'] = true;
            _userSelections[uid]!['auth'] = shared['auth_level']?.toString() ?? '1';
            _userSelections[uid]!['shareCode'] = shared['code']?.toString();
          }
        }
      }

      setState(() => _isLoading = false);
    }
  }

  void _onSearchChanged(String query) {
    setState(() {
      _filteredUsers = _allUsers.where((user) {
        final name = user['name']?.toString().toLowerCase() ?? '';
        return name.contains(query.toLowerCase());
      }).toList();
    });
  }

  Future<void> _handleShare() async {
    final provider = context.read<DiaryProvider>();
    final code = widget.diaryItem['code']?.toString() ?? '';

    // Collect only selected users
    final List<Map<String, dynamic>> selectedUsersList = [];
    _userSelections.forEach((uid, data) {
      if (data['selected'] == true) {
        selectedUsersList.add({
          "user_id": uid,
          "auth": data['auth'],
        });
      }
    });

    if (selectedUsersList.isEmpty && _sharedUsers.isEmpty) {
      ToastHelper.showError(context, "Please select at least one user to share");
      return;
    }

    setState(() => _isLoading = true);
    final result = await provider.shareDiary(
      code: code,
      users: selectedUsersList,
    );

    if (mounted) {
      setState(() => _isLoading = false);
      if (result['success']) {
        ToastHelper.showSuccess(context, result['message']);
        Navigator.pop(context, true); // Return true to refresh main list
      } else {
        ToastHelper.showError(context, result['message']);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.primaryColor;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // CUSTOM COMPACT HEADER (Height 44) - Matching DiaryAddView
          Container(
            height: 44,
            width: double.infinity,
            color: primaryColor,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                IconButton(
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(8),
                  icon: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Tagging Model',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                // 3-DOT MENU
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: Colors.white, size: 20),
                  onSelected: (value) {
                    if (value == 'Feedback') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const FeedbackPage()),
                      );
                    }
                  },
                  itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                    const PopupMenuItem<String>(
                      value: 'Feedback',
                      child: Text('Feedback'),
                    ),
                  ],
                ),
                IconButton(
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(8),
                  icon: const Icon(Icons.close, color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Search User',
                hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
                prefixIcon: const Icon(Icons.search, size: 18),
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
              ),
            ),
          ),

          // User List with Pull to Refresh
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _fetchData,
                    child: _filteredUsers.isEmpty
                        ? const Center(child: Text('No users found'))
                        : ListView.builder(
                            itemCount: _filteredUsers.length,
                            padding: const EdgeInsets.only(bottom: 80), // Space for FAB
                            itemBuilder: (context, index) {
                              final user = _filteredUsers[index];
                              final uid = user['uid']?.toString() ?? '';
                              final name = user['name']?.toString() ?? 'Unknown User';
                              final selection = _userSelections[uid];

                              return _buildUserTile(name, uid, selection!, primaryColor, user);
                            },
                          ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _isLoading ? null : _handleShare,
        backgroundColor: primaryColor,
        child: const Icon(Icons.share, color: Colors.white),
      ),
    );
  }

  Widget _buildUserTile(String name, String uid, Map<String, dynamic> selection, Color primaryColor, dynamic user) {
    final isSelected = selection['selected'] as bool;
    final isEnabled = selection['isEnabled'] as bool? ?? true;
    final auth = selection['auth'] as String;

    return Opacity(
      opacity: isEnabled ? 1.0 : 0.5,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        padding: const EdgeInsets.symmetric(vertical: 0, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? primaryColor.withOpacity(0.3) : Colors.grey[200]!),
        ),
        child: Column(
        children: [
          Row(
            children: [
              Transform.scale(
                scale: 0.85,
                child: Checkbox(
                  value: isSelected,
                  activeColor: primaryColor,
                  visualDensity: VisualDensity.compact,
                  onChanged: !isEnabled ? null : (val) {
                    if (isSelected && val == false && selection['shareCode'] != null) {
                      // This user was already shared on the server, ask confirmation to remove
                      _showRemoveSharedConfirmation(context, name, selection['shareCode'], uid);
                    } else {
                      setState(() {
                        selection['selected'] = val ?? false;
                      });
                    }
                  },
                ),
              ),
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? primaryColor : Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          if (isSelected)
            Padding(
              padding: const EdgeInsets.only(left: 48, top: 4, bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildPermissionRadio('View', '1', auth, uid, primaryColor, isEnabled),
                  _buildPermissionRadio('Add', '2', auth, uid, primaryColor, isEnabled),
                  _buildPermissionRadio('Edit', '3', auth, uid, primaryColor, isEnabled),
                  _buildPermissionRadio('Delete', '4', auth, uid, primaryColor, isEnabled),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

  Widget _buildPermissionRadio(String label, String value, String currentAuth, String uid, Color primaryColor, bool userEnabled) {
    final isActive = currentAuth == value;
    return InkWell(
      onTap: !userEnabled ? null : () {
        setState(() {
          _userSelections[uid]!['auth'] = value;
        });
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: isActive ? primaryColor : Colors.grey[400]!, width: 1.5),
            ),
            child: isActive
                ? Center(
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: primaryColor),
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isActive ? primaryColor : Colors.grey[600],
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  void _showRemoveSharedConfirmation(BuildContext context, String name, String shareCode, String uid) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Access'),
        content: Text('Are you sure you want to remove diary access for $name?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final provider = context.read<DiaryProvider>();
              Navigator.pop(dialogContext); // Close dialog
              
              setState(() => _isLoading = true);
              final result = await provider.removeSharedAccess(shareCode);
              
              if (mounted) {
                if (result['success']) {
                  ToastHelper.showSuccess(context, result['message']);
                  // Once remove that should automatically refresh go to the diary list page
                  Navigator.pop(context, true); 
                } else {
                  setState(() => _isLoading = false);
                  ToastHelper.showError(context, result['message']);
                }
              }
            },
            child: const Text('Remove', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
