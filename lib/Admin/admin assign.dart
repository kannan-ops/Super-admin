import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../utils/cache_manager.dart';

class AdminAssignPage extends StatefulWidget {
  final String? token;
  const AdminAssignPage({super.key, this.token});

  @override
  State<AdminAssignPage> createState() => _AdminAssignPageState();
}

class _AdminAssignPageState extends State<AdminAssignPage> {
  // Data lists
  List<dynamic> admins = [];
  List<dynamic> roles = [];
  
  // Selection states
  Map<String, dynamic>? selectedAdmin;
  List<int> selectedRoleIds = [];

  // Controllers
  final TextEditingController newPermissionController = TextEditingController();
  final ScrollController mainScrollController = ScrollController();

  // Loading states
  bool isAdminsLoading = true;
  bool isRolesLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  void dispose() {
    newPermissionController.dispose();
    mainScrollController.dispose();
    super.dispose();
  }

  // Load admins and roles
  Future<void> loadData() async {
    fetchAdmins();
    fetchRoles();
  }

  Map<String, String> get headers {
    final Map<String, String> headerMap = {
      "Accept": "application/json",
      "Content-Type": "application/json",
    };
    if (widget.token != null && widget.token!.isNotEmpty) {
      headerMap["Authorization"] = "Bearer ${widget.token}";
    }
    return headerMap;
  }

  // Fetch admin list
  Future<void> fetchAdmins() async {
    setState(() {
      isAdminsLoading = true;
    });
    try {
      debugPrint("--- [API REQUEST] GET https://superadmin.srivagroups.in/api/admins/list ---");
      debugPrint("HEADERS: $headers");
      final response = await http.get(
        Uri.parse("https://superadmin.srivagroups.in/api/admins/list"),
        headers: headers,
      ).timeout(const Duration(seconds: 30));

      debugPrint("--- [API RESPONSE] GET https://superadmin.srivagroups.in/api/admins/list ---");
      debugPrint("STATUS CODE: ${response.statusCode}");
      debugPrint("BODY: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<dynamic> adminList = [];
        if (data is Map && data.containsKey("data") && data["data"] is List) {
          adminList = data["data"];
        } else if (data is List) {
          adminList = data;
        }

        setState(() {
          admins = adminList;
          isAdminsLoading = false;
        });

        // Cache the list for list page reuse
        CacheManager.set('admins_list', adminList);
      } else {
        throw Exception("Server status code: ${response.statusCode}");
      }
    } catch (e) {
      setState(() {
        isAdminsLoading = false;
      });
      debugPrint("Error fetching admins: $e");
    }
  }

  // Fetch roles list
  Future<void> fetchRoles() async {
    setState(() {
      isRolesLoading = true;
    });
    try {
      debugPrint("--- [API REQUEST] GET https://superadmin.srivagroups.in/api/admin/roles ---");
      debugPrint("HEADERS: $headers");
      final response = await http.get(
        Uri.parse("https://superadmin.srivagroups.in/api/admin/roles"),
        headers: headers,
      ).timeout(const Duration(seconds: 30));

      debugPrint("--- [API RESPONSE] GET https://superadmin.srivagroups.in/api/admin/roles ---");
      debugPrint("STATUS CODE: ${response.statusCode}");
      debugPrint("BODY: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<dynamic> roleList = [];
        if (data is Map && data.containsKey("data") && data["data"] is List) {
          roleList = data["data"];
        } else if (data is List) {
          roleList = data;
        }

        setState(() {
          roles = roleList;
          isRolesLoading = false;
        });
      } else {
        throw Exception("Server status code: ${response.statusCode}");
      }
    } catch (e) {
      setState(() {
        isRolesLoading = false;
      });
      debugPrint("Error fetching roles: $e");
    }
  }

  // Add a new permission/role
  Future<void> addPermission(String name) async {
    if (name.isEmpty) return;

    try {
      final url = "https://superadmin.srivagroups.in/api/admin/roles/add";
      final body = jsonEncode({"name": name});
      debugPrint("--- [API REQUEST] POST $url ---");
      debugPrint("HEADERS: $headers");
      debugPrint("BODY: $body");

      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: body,
      ).timeout(const Duration(seconds: 30));

      debugPrint("--- [API RESPONSE] POST $url ---");
      debugPrint("STATUS CODE: ${response.statusCode}");
      debugPrint("BODY: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        newPermissionController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Permission added successfully!"), backgroundColor: Colors.green),
        );
        fetchRoles(); // Refresh the list
      } else {
        final errorMsg = jsonDecode(response.body)["message"] ?? "Failed to add permission";
        throw Exception(errorMsg);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error adding permission: $e"), backgroundColor: Colors.red),
      );
    }
  }

  // Edit a permission/role name
  Future<void> editPermission(dynamic role, String newName) async {
    final roleId = role['id'];
    if (roleId == null || newName.isEmpty) return;

    try {
      final url = "https://superadmin.srivagroups.in/api/admin/roles/$roleId";
      final body = jsonEncode({"name": newName});
      debugPrint("--- [API REQUEST] POST $url ---");
      debugPrint("HEADERS: $headers");
      debugPrint("BODY: $body");

      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: body,
      ).timeout(const Duration(seconds: 30));

      debugPrint("--- [API RESPONSE] POST $url ---");
      debugPrint("STATUS CODE: ${response.statusCode}");
      debugPrint("BODY: ${response.body}");

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Permission updated successfully!"), backgroundColor: Colors.green),
        );
        fetchRoles();
      } else {
        throw Exception("Server returned code: ${response.statusCode}");
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error updating permission: $e"), backgroundColor: Colors.red),
      );
    }
  }

  // Delete a permission/role
  Future<void> deletePermission(dynamic role) async {
    final roleId = role['id'];
    if (roleId == null) return;

    try {
      final url = "https://superadmin.srivagroups.in/api/admin/roles/$roleId";
      debugPrint("--- [API REQUEST] DELETE $url ---");
      debugPrint("HEADERS: $headers");

      final response = await http.delete(
        Uri.parse(url),
        headers: headers,
      ).timeout(const Duration(seconds: 30));

      debugPrint("--- [API RESPONSE] DELETE $url ---");
      debugPrint("STATUS CODE: ${response.statusCode}");
      debugPrint("BODY: ${response.body}");

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Permission deleted successfully!"), backgroundColor: Colors.green),
        );
        setState(() {
          selectedRoleIds.remove(int.tryParse(roleId.toString()));
        });
        fetchRoles();
      } else {
        throw Exception("Server returned code: ${response.statusCode}");
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error deleting permission: $e"), backgroundColor: Colors.red),
      );
    }
  }

  // Save Assignments
  Future<void> saveAssignments() async {
    if (selectedAdmin == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select an administrator first."), backgroundColor: Colors.orange),
      );
      return;
    }

    final adminIdStr = selectedAdmin!['id'] ?? selectedAdmin!['admin_id'] ?? selectedAdmin!['adminId'];
    if (adminIdStr == null) return;
    final adminId = int.tryParse(adminIdStr.toString());
    if (adminId == null) return;

    setState(() {
      isSaving = true;
    });

    try {
      // Get the names of the selected roles to send to the assign API
      List<String> selectedRoleNames = [];
      for (var id in selectedRoleIds) {
        final r = roles.firstWhere((item) => item['id'] == id, orElse: () => null);
        if (r != null) {
          final rName = r['name'] ?? r['role'] ?? r['title'];
          if (rName != null) {
            selectedRoleNames.add(rName.toString());
          }
        }
      }

      // 1. Save for each selected role ID (using PUT as Express returned 404 for POST)
      for (var id in selectedRoleIds) {
        try {
          final url = "https://superadmin.srivagroups.in/api/admin/roles/$id";
          final body = jsonEncode({
            "admin_id": adminId,
            "adminId": adminId,
          });
          debugPrint("--- [API REQUEST] PUT $url ---");
          debugPrint("HEADERS: $headers");
          debugPrint("BODY: $body");

          final res = await http.put(
            Uri.parse(url),
            headers: headers,
            body: body,
          ).timeout(const Duration(seconds: 15));

          debugPrint("--- [API RESPONSE] PUT $url ---");
          debugPrint("STATUS CODE: ${res.statusCode}");
          debugPrint("BODY: ${res.body}");
        } catch (e) {
          debugPrint("Error updating role $id: $e");
        }
      }

      // 2. Call global assign endpoint
      final assignUrl = "https://superadmin.srivagroups.in/api/admin/roles/assign";
      final assignBody = jsonEncode({
        "admin_id": adminId,
        "adminId": adminId,
        "role_ids": selectedRoleIds,
        "roleIds": selectedRoleIds,
        "roles": selectedRoleNames,
        "permissions": selectedRoleNames,
      });
      debugPrint("--- [API REQUEST] POST $assignUrl ---");
      debugPrint("HEADERS: $headers");
      debugPrint("BODY: $assignBody");

      final assignResponse = await http.post(
        Uri.parse(assignUrl),
        headers: headers,
        body: assignBody,
      ).timeout(const Duration(seconds: 30));

      debugPrint("--- [API RESPONSE] POST $assignUrl ---");
      debugPrint("STATUS CODE: ${assignResponse.statusCode}");
      debugPrint("BODY: ${assignResponse.body}");

      if (assignResponse.statusCode == 200 || assignResponse.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Assignments saved successfully!"), backgroundColor: Colors.green),
        );
        loadData(); // Refresh both admins and roles
      } else {
        throw Exception("Assign API returned status code: ${assignResponse.statusCode}");
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error saving assignments: $e"), backgroundColor: Colors.red),
      );
    } finally {
      setState(() {
        isSaving = false;
      });
    }
  }

  // Clear assignments for an administrator
  Future<void> clearAssignments(Map<String, dynamic> admin) async {
    final adminIdStr = admin['id'] ?? admin['admin_id'] ?? admin['adminId'];
    if (adminIdStr == null) return;
    final adminId = int.tryParse(adminIdStr.toString());
    if (adminId == null) return;

    setState(() {
      isSaving = true;
    });

    try {
      final url = "https://superadmin.srivagroups.in/api/admin/roles/assign";
      final body = jsonEncode({
        "admin_id": adminId,
        "adminId": adminId,
        "role_ids": <int>[],
        "roles": <int>[],
      });
      debugPrint("--- [API REQUEST] POST $url (CLEAR) ---");
      debugPrint("HEADERS: $headers");
      debugPrint("BODY: $body");

      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: body,
      ).timeout(const Duration(seconds: 30));

      debugPrint("--- [API RESPONSE] POST $url (CLEAR) ---");
      debugPrint("STATUS CODE: ${response.statusCode}");
      debugPrint("BODY: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Assignments cleared successfully!"), backgroundColor: Colors.green),
        );
        fetchAdmins();
      } else {
        throw Exception("Server returned code: ${response.statusCode}");
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error clearing assignments: $e"), backgroundColor: Colors.red),
      );
    } finally {
      setState(() {
        isSaving = false;
      });
    }
  }

  // Helpers to display admin fields
  String _getAdminName(Map<String, dynamic> admin) {
    final name = admin['fullName'] ?? admin['fullNameemail'] ?? admin['full_name'] ?? admin['name'];
    if (name != null && name.toString().isNotEmpty) {
      return name.toString();
    }
    return admin['email']?.toString() ?? "N/A";
  }

  String _getAdminEmail(Map<String, dynamic> admin) {
    return admin['email']?.toString() ?? "";
  }

  // Extract all values recursively from a JSON object
  Set<String> _extractAllValuesLower(dynamic json) {
    final Set<String> results = {};
    if (json is Map) {
      for (var entry in json.entries) {
        results.addAll(_extractAllValuesLower(entry.value));
      }
    } else if (json is List) {
      for (var item in json) {
        results.addAll(_extractAllValuesLower(item));
      }
    } else if (json != null) {
      results.add(json.toString().trim().toLowerCase());
    }
    return results;
  }

  // Parse assigned roles for displaying in the bottom table
  List<String> _getAssignedRoleNames(Map<String, dynamic> admin) {
    var rolesData = admin['roles'] ?? admin['permissions'] ?? admin['role'] ?? admin['assigned_roles'];
    
    // Parse JSON array string fallback (e.g. '["o6"]')
    if (rolesData is String && rolesData.trim().startsWith('[')) {
      try {
        rolesData = jsonDecode(rolesData);
      } catch (e) {
        debugPrint("Error decoding rolesData string: $e");
      }
    }

    final List<String> names = [];
    
    // Method 1: Key based list search
    if (rolesData is List) {
      for (var item in rolesData) {
        if (item is Map) {
          final nameVal = item['name'] ?? item['role'] ?? item['title'];
          if (nameVal != null) names.add(nameVal.toString());
        } else if (item != null) {
          names.add(item.toString());
        }
      }
    } else if (rolesData is Map) {
      final nameVal = rolesData['name'] ?? rolesData['role'] ?? rolesData['title'];
      if (nameVal != null) names.add(nameVal.toString());
    } else if (rolesData is String && rolesData.isNotEmpty) {
      names.addAll(rolesData.split(',').map((s) => s.trim()));
    }

    // Method 2: Recursive search fallback using fetched roles
    if (names.isEmpty && roles.isNotEmpty) {
      final allValues = _extractAllValuesLower(admin);
      for (var r in roles) {
        if (r is Map) {
          final rName = (r['name'] ?? r['role'] ?? r['title'])?.toString().trim();
          if (rName != null && rName.isNotEmpty) {
            if (allValues.contains(rName.toLowerCase())) {
              names.add(rName);
            }
          }
        }
      }
    }

    return names.toSet().toList(); // Remove duplicates
  }

  // Initialize selected checkboxes from admin's assigned roles
  void _populateAssignedRolesForSelectedAdmin(Map<String, dynamic> admin) {
    var rolesData = admin['roles'] ?? admin['permissions'] ?? admin['role'] ?? admin['assigned_roles'];
    
    // Parse JSON array string fallback (e.g. '["o6"]')
    if (rolesData is String && rolesData.trim().startsWith('[')) {
      try {
        rolesData = jsonDecode(rolesData);
      } catch (e) {
        debugPrint("Error decoding rolesData string in populate: $e");
      }
    }

    final List<int> ids = [];

    // Method 1: Key based lookups
    if (rolesData is List) {
      for (var item in rolesData) {
        if (item is Map) {
          final idVal = item['id'] ?? item['role_id'];
          if (idVal != null) {
            final idInt = int.tryParse(idVal.toString());
            if (idInt != null) ids.add(idInt);
          }
        } else if (item is int) {
          ids.add(item);
        } else if (item is String) {
          final matched = roles.firstWhere(
            (r) => r is Map && (r['name']?.toString().toLowerCase() == item.toLowerCase() || r['role']?.toString().toLowerCase() == item.toLowerCase()),
            orElse: () => null,
          );
          if (matched != null && matched is Map) {
            final idVal = matched['id'];
            if (idVal != null) {
              final idInt = int.tryParse(idVal.toString());
              if (idInt != null) ids.add(idInt);
            }
          }
        }
      }
    } else if (rolesData is Map) {
      final idVal = rolesData['id'] ?? rolesData['role_id'];
      if (idVal != null) {
        final idInt = int.tryParse(idVal.toString());
        if (idInt != null) ids.add(idInt);
      }
    } else if (rolesData is String && rolesData.isNotEmpty) {
      final names = rolesData.split(',').map((s) => s.trim().toLowerCase());
      for (var name in names) {
        final matched = roles.firstWhere(
          (r) => r is Map && (r['name']?.toString().toLowerCase() == name || r['role']?.toString().toLowerCase() == name),
          orElse: () => null,
        );
        if (matched != null && matched is Map) {
          final idVal = matched['id'];
          if (idVal != null) {
            final idInt = int.tryParse(idVal.toString());
            if (idInt != null) ids.add(idInt);
          }
        }
      }
    }

    // Method 2: Recursive search fallback using role names
    if (ids.isEmpty && roles.isNotEmpty) {
      final allValues = _extractAllValuesLower(admin);
      for (var r in roles) {
        if (r is Map) {
          final rName = (r['name'] ?? r['role'] ?? r['title'])?.toString().trim();
          final rIdVal = r['id'];
          if (rName != null && rName.isNotEmpty && rIdVal != null) {
            if (allValues.contains(rName.toLowerCase())) {
              final idInt = int.tryParse(rIdVal.toString());
              if (idInt != null && !ids.contains(idInt)) {
                ids.add(idInt);
              }
            }
          }
        }
      }
    }

    setState(() {
      selectedRoleIds = ids;
    });
  }

  // Open Searchable Dropdown Popup BottomSheet
  void _showSearchableAdminDropdown() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            final queryController = TextEditingController();
            List<dynamic> filtered = List.from(admins);

            void filter(String query) {
              final q = query.toLowerCase().trim();
              setModalState(() {
                filtered = admins.where((admin) {
                  final name = _getAdminName(admin).toLowerCase();
                  final email = _getAdminEmail(admin).toLowerCase();
                  return name.contains(q) || email.contains(q);
                }).toList();
              });
            }

            return Container(
              padding: EdgeInsets.only(
                top: 20,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Select Administrator",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: queryController,
                    onChanged: filter,
                    decoration: InputDecoration(
                      hintText: "Search administrator...",
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.4,
                    ),
                    child: filtered.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Text("No administrators found", style: TextStyle(color: Colors.grey)),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) => Divider(color: Colors.grey.shade100, height: 1),
                            itemBuilder: (context, index) {
                              final admin = filtered[index];
                              final name = _getAdminName(admin);
                              final email = _getAdminEmail(admin);

                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                                title: Text(
                                  name,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
                                ),
                                subtitle: email.isNotEmpty
                                    ? Text(
                                        email,
                                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                                      )
                                    : null,
                                onTap: () {
                                  Navigator.pop(context);
                                  setState(() {
                                    selectedAdmin = admin;
                                  });
                                  _populateAssignedRolesForSelectedAdmin(admin);
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // Show a dialog to Edit Role/Permission name
  void _showEditRoleDialog(dynamic role) {
    final currentName = role['name'] ?? role['role'] ?? "";
    final controller = TextEditingController(text: currentName.toString());

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Edit Permission"),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(hintText: "Permission Name"),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                final name = controller.text.trim();
                if (name.isNotEmpty) {
                  Navigator.pop(context);
                  editPermission(role, name);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.black),
              child: const Text("Save", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F6FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xffF5F6FA),
        iconTheme: const IconThemeData(color: Colors.black),
        title: const Text(
          "Admin Assign",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: loadData,
            color: Colors.black,
            child: SingleChildScrollView(
              controller: mainScrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // CARD 1: Assign Admin Roles Form
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.015),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          "Assign Admin Roles",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Select an administrator and assign specific permissions or roles.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Dropdown selection label
                        const Text(
                          "Select Administrator",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Searchable Dropdown Field UI
                        InkWell(
                          onTap: _showSearchableAdminDropdown,
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    selectedAdmin != null
                                        ? "${_getAdminName(selectedAdmin!)} (${_getAdminEmail(selectedAdmin!)})"
                                        : "Choose an administrator...",
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: selectedAdmin != null ? Colors.black87 : Colors.grey.shade500,
                                      fontWeight: selectedAdmin != null ? FontWeight.w600 : FontWeight.normal,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Icon(Icons.keyboard_arrow_down, color: Colors.grey.shade500),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // New Permission textfield and Add Button row
                        Row(
                          children: [
                            const Text(
                              "Assign\nPermissions",
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: newPermissionController,
                                decoration: InputDecoration(
                                  hintText: "New Permission...",
                                  hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(color: Colors.grey.shade200),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(color: Colors.grey.shade400),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              onPressed: () {
                                final text = newPermissionController.text.trim();
                                if (text.isNotEmpty) {
                                  addPermission(text);
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.black,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                elevation: 0,
                              ),
                              child: const Text(
                                "Add",
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Role checklist loading or content
                        if (isRolesLoading)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(16.0),
                              child: CircularProgressIndicator(color: Colors.black),
                            ),
                          )
                        else if (roles.isEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            alignment: Alignment.center,
                            child: Text(
                              "No permissions available. Add one above.",
                              style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                            ),
                          )
                        else
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: roles.length,
                            itemBuilder: (context, index) {
                              final role = roles[index];
                              final roleIdStr = role['id']?.toString() ?? "";
                              final roleId = int.tryParse(roleIdStr) ?? -1;
                              final roleName = role['name'] ?? role['role'] ?? "N/A";

                              final isChecked = selectedRoleIds.contains(roleId);

                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: isChecked ? Colors.grey.shade400 : Colors.grey.shade200),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  child: Row(
                                    children: [
                                      Checkbox(
                                        value: isChecked,
                                        activeColor: Colors.black,
                                        onChanged: (bool? val) {
                                          if (roleId == -1) return;
                                          setState(() {
                                            if (val == true) {
                                              if (!selectedRoleIds.contains(roleId)) {
                                                selectedRoleIds.add(roleId);
                                              }
                                            } else {
                                              selectedRoleIds.remove(roleId);
                                            }
                                          });
                                        },
                                      ),
                                      Expanded(
                                        child: Text(
                                          roleName,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ),
                                      // Edit role icon button
                                      IconButton(
                                        icon: Icon(Icons.edit_outlined, size: 18, color: Colors.grey.shade400),
                                        onPressed: () => _showEditRoleDialog(role),
                                      ),
                                      // Delete role icon button
                                      IconButton(
                                        icon: Icon(Icons.close_rounded, size: 18, color: Colors.grey.shade400),
                                        onPressed: () {
                                          showDialog(
                                            context: context,
                                            builder: (context) => AlertDialog(
                                              title: const Text("Delete Permission"),
                                              content: Text("Are you sure you want to delete '$roleName'?"),
                                              actions: [
                                                TextButton(
                                                  onPressed: () => Navigator.pop(context),
                                                  child: const Text("Cancel"),
                                                ),
                                                TextButton(
                                                  onPressed: () {
                                                    Navigator.pop(context);
                                                    deletePermission(role);
                                                  },
                                                  child: const Text("Delete", style: TextStyle(color: Colors.red)),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        const SizedBox(height: 24),

                        // Save Assignments Button
                        ElevatedButton(
                          onPressed: isSaving ? null : saveAssignments,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            elevation: 0,
                          ),
                          child: isSaving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Text(
                                  "Save Assignments",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // CARD 2: Current Assignments Section
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.015),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          "Current Assignments",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Table Headings
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                "ADMINISTRATOR",
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade500, letterSpacing: 0.5),
                              ),
                            ),
                            Expanded(
                              flex: 4,
                              child: Text(
                                "ASSIGNED ROLES/PERMISSIONS",
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade500, letterSpacing: 0.5),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  "ACTIONS",
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade500, letterSpacing: 0.5),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Divider(color: Colors.grey.shade100, height: 1),
                        const SizedBox(height: 10),

                        // Table Rows List
                        if (isAdminsLoading)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: CircularProgressIndicator(color: Colors.black),
                            ),
                          )
                        else if (admins.isEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            alignment: Alignment.center,
                            child: const Text("No administrator data found.", style: TextStyle(color: Colors.grey)),
                          )
                        else
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: admins.length,
                            separatorBuilder: (context, index) => Divider(color: Colors.grey.shade100, height: 16),
                            itemBuilder: (context, index) {
                              final admin = admins[index];
                              final name = _getAdminName(admin);
                              final roleTitle = admin['panel_name']?.toString() ?? "ADMIN";
                              final assignedRoles = _getAssignedRoleNames(admin);

                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8.0),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    // Col 1: Administrator
                                    Expanded(
                                      flex: 3,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            roleTitle.toUpperCase(),
                                            style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.bold, fontSize: 10),
                                          ),
                                        ],
                                      ),
                                    ),
                                    // Col 2: Assigned Roles/Permissions Badges
                                    Expanded(
                                      flex: 4,
                                      child: Wrap(
                                        spacing: 4,
                                        runSpacing: 4,
                                        children: assignedRoles.isEmpty
                                            ? [
                                                Text(
                                                  "No permissions assigned",
                                                  style: TextStyle(color: Colors.grey.shade400, fontStyle: FontStyle.italic, fontSize: 11),
                                                )
                                              ]
                                            : assignedRoles.map((roleName) {
                                                return Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                  decoration: BoxDecoration(
                                                    color: Colors.grey.shade100,
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    roleName,
                                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.black87),
                                                  ),
                                                );
                                              }).toList(),
                                      ),
                                    ),
                                    // Col 3: Actions
                                    Expanded(
                                      flex: 3,
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          // Edit Action
                                          InkWell(
                                            onTap: () {
                                              setState(() {
                                                selectedAdmin = admin;
                                              });
                                              _populateAssignedRolesForSelectedAdmin(admin);
                                              // Scroll smoothly back to top form
                                              mainScrollController.animateTo(
                                                0,
                                                duration: const Duration(milliseconds: 400),
                                                curve: Curves.easeOut,
                                              );
                                            },
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                              decoration: BoxDecoration(
                                                color: Colors.black,
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: const Text(
                                                "Edit",
                                                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          // Clear Action
                                          InkWell(
                                            onTap: () {
                                              showDialog(
                                                context: context,
                                                builder: (context) => AlertDialog(
                                                  title: const Text("Clear Assignments"),
                                                  content: Text("Are you sure you want to clear all permissions for '$name'?"),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () => Navigator.pop(context),
                                                      child: const Text("Cancel"),
                                                    ),
                                                    TextButton(
                                                      onPressed: () {
                                                        Navigator.pop(context);
                                                        clearAssignments(admin);
                                                      },
                                                      child: const Text("Clear", style: TextStyle(color: Colors.red)),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            },
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                border: Border.all(color: Colors.red.shade300),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                "Clear",
                                                style: TextStyle(color: Colors.red.shade400, fontSize: 11, fontWeight: FontWeight.bold),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isSaving)
            Container(
              color: Colors.black.withOpacity(0.15),
              child: const Center(
                child: CircularProgressIndicator(color: Colors.black),
              ),
            ),
        ],
      ),
    );
  }
}
