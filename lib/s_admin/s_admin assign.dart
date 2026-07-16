import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:http/http.dart' as http;
import '../utils/cache_manager.dart';

class SAdminAssignPage extends StatefulWidget {
  final String? token;
  const SAdminAssignPage({super.key, this.token});

  @override
  State<SAdminAssignPage> createState() => _SAdminAssignPageState();
}

class _SAdminAssignPageState extends State<SAdminAssignPage> {
  // Data lists
  List<dynamic> sAdmins = [];
  List<dynamic> privileges = [];

  // Selection states
  Map<String, dynamic>? selectedSAdmin;
  List<int> selectedPrivilegeIds = [];

  // Controllers
  final TextEditingController newPrivilegeController = TextEditingController();
  final ScrollController mainScrollController = ScrollController();

  // Loading states
  bool isSAdminsLoading = true;
  bool isPrivilegesLoading = true;
  bool isSaving = false;
  bool _isBottomCardVisible = true;

  @override
  void initState() {
    super.initState();
    loadData();
    mainScrollController.addListener(() {
      if (mainScrollController.position.userScrollDirection == ScrollDirection.reverse) {
        if (_isBottomCardVisible) {
          setState(() {
            _isBottomCardVisible = false;
          });
        }
      } else if (mainScrollController.position.userScrollDirection == ScrollDirection.forward) {
        if (!_isBottomCardVisible) {
          setState(() {
            _isBottomCardVisible = true;
          });
        }
      }
    });
  }

  @override
  void dispose() {
    newPrivilegeController.dispose();
    mainScrollController.dispose();
    super.dispose();
  }

  // Load super admins and system privileges
  Future<void> loadData() async {
    fetchSAdmins();
    fetchPrivileges();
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

  // Fetch s-admin list
  Future<void> fetchSAdmins() async {
    setState(() {
      isSAdminsLoading = true;
    });
    try {
      const String url = "https://superadmin.srivagroups.in/api/s-admins/list";
      debugPrint("--- [API REQUEST] GET $url ---");
      debugPrint("HEADERS: $headers");
      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      ).timeout(const Duration(seconds: 30));

      debugPrint("--- [API RESPONSE] GET $url ---");
      debugPrint("STATUS CODE: ${response.statusCode}");
      debugPrint("BODY: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<dynamic> list = [];
        if (data is Map && data.containsKey("data") && data["data"] is List) {
          list = data["data"];
        } else if (data is List) {
          list = data;
        }

        setState(() {
          sAdmins = list;
          isSAdminsLoading = false;
        });

        // Cache the list
        CacheManager.set('s_admins_list', list);

        // If we currently have a selected admin, update it from the refreshed list
        if (selectedSAdmin != null) {
          final updatedAdmin = list.firstWhere(
            (item) => item['id']?.toString() == selectedSAdmin!['id']?.toString(),
            orElse: () => null,
          );
          if (updatedAdmin != null) {
            setState(() {
              selectedSAdmin = updatedAdmin;
            });
            _populatePrivilegesForSelectedSAdmin(updatedAdmin);
          }
        }
      } else {
        throw Exception("Server returned code: ${response.statusCode}");
      }
    } catch (e) {
      setState(() {
        isSAdminsLoading = false;
      });
      debugPrint("Error fetching s-admins: $e");
    }
  }

  // Fetch system-wide privileges list
  Future<void> fetchPrivileges() async {
    setState(() {
      isPrivilegesLoading = true;
    });
    try {
      const String url = "https://superadmin.srivagroups.in/api/s-admin/privileges";
      debugPrint("--- [API REQUEST] GET $url ---");
      debugPrint("HEADERS: $headers");
      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      ).timeout(const Duration(seconds: 30));

      debugPrint("--- [API RESPONSE] GET $url ---");
      debugPrint("STATUS CODE: ${response.statusCode}");
      debugPrint("BODY: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<dynamic> list = [];
        if (data is Map && data.containsKey("data") && data["data"] is List) {
          list = data["data"];
        } else if (data is List) {
          list = data;
        }

        setState(() {
          privileges = list;
          isPrivilegesLoading = false;
        });
      } else {
        throw Exception("Server returned code: ${response.statusCode}");
      }
    } catch (e) {
      setState(() {
        isPrivilegesLoading = false;
      });
      debugPrint("Error fetching privileges: $e");
    }
  }

  // Add new system-wide privilege
  Future<void> addPrivilege(String name) async {
    if (name.isEmpty) return;

    try {
      const url = "https://superadmin.srivagroups.in/api/s-admin/privileges/add";
      final body = jsonEncode({
        "name": name,
        "privilege": name,
        "title": name,
      });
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
        newPrivilegeController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Privilege added successfully!"), backgroundColor: Colors.green),
        );
        fetchPrivileges(); // Refresh checklist
      } else {
        final errorMsg = jsonDecode(response.body)["message"] ?? "Failed to add privilege";
        throw Exception(errorMsg);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error adding privilege: $e"), backgroundColor: Colors.red),
      );
    }
  }

  // Save S_Admin Privileges Assignment
  Future<void> savePrivileges() async {
    if (selectedSAdmin == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a Super Administrator first."), backgroundColor: Colors.orange),
      );
      return;
    }

    final sAdminIdStr = selectedSAdmin!['id'];
    if (sAdminIdStr == null) return;
    final sAdminId = int.tryParse(sAdminIdStr.toString());
    if (sAdminId == null) return;

    setState(() {
      isSaving = true;
    });

    try {
      // Get the names of the selected privileges to send
      List<String> selectedNames = [];
      for (var id in selectedPrivilegeIds) {
        final item = privileges.firstWhere(
          (p) => p['id'] == id,
          orElse: () => null,
        );
        if (item != null) {
          final pName = item['name'] ?? item['privilege'] ?? item['title'] ?? item['role'];
          if (pName != null) {
            selectedNames.add(pName.toString());
          }
        }
      }

      const assignUrl = "https://superadmin.srivagroups.in/api/s-admin/privileges/assign";
      final assignBody = jsonEncode({
        "s_admin_id": sAdminId,
        "sAdminId": sAdminId,
        "admin_id": sAdminId,
        "adminId": sAdminId,
        "id": sAdminId,
        "privilege_ids": selectedPrivilegeIds,
        "privilegeIds": selectedPrivilegeIds,
        "privileges": selectedNames,
        "role_ids": selectedPrivilegeIds,
        "roleIds": selectedPrivilegeIds,
        "roles": selectedNames,
        "permissions": selectedNames,
      });

      debugPrint("--- [API REQUEST] POST $assignUrl ---");
      debugPrint("HEADERS: $headers");
      debugPrint("BODY: $assignBody");

      final response = await http.post(
        Uri.parse(assignUrl),
        headers: headers,
        body: assignBody,
      ).timeout(const Duration(seconds: 30));

      debugPrint("--- [API RESPONSE] POST $assignUrl ---");
      debugPrint("STATUS CODE: ${response.statusCode}");
      debugPrint("BODY: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Privileges assigned successfully!"), backgroundColor: Colors.green),
        );
        loadData(); // Reload both lists
      } else {
        throw Exception("Server returned code: ${response.statusCode}");
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error saving privileges: $e"), backgroundColor: Colors.red),
      );
    } finally {
      setState(() {
        isSaving = false;
      });
    }
  }

  // Clear privileges assignments
  Future<void> clearPrivileges(Map<String, dynamic> sAdmin) async {
    final sAdminIdStr = sAdmin['id'];
    if (sAdminIdStr == null) return;
    final sAdminId = int.tryParse(sAdminIdStr.toString());
    if (sAdminId == null) return;

    setState(() {
      isSaving = true;
    });

    try {
      const url = "https://superadmin.srivagroups.in/api/s-admin/privileges/assign";
      final body = jsonEncode({
        "s_admin_id": sAdminId,
        "sAdminId": sAdminId,
        "admin_id": sAdminId,
        "adminId": sAdminId,
        "id": sAdminId,
        "privilege_ids": <int>[],
        "privilegeIds": <int>[],
        "privileges": <String>[],
        "role_ids": <int>[],
        "roles": <String>[],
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
          const SnackBar(content: Text("Privileges cleared successfully!"), backgroundColor: Colors.green),
        );
        fetchSAdmins();
      } else {
        throw Exception("Server returned code: ${response.statusCode}");
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error clearing privileges: $e"), backgroundColor: Colors.red),
      );
    } finally {
      setState(() {
        isSaving = false;
      });
    }
  }

  // Delete Super Administrator
  Future<void> deleteSAdmin(Map<String, dynamic> sAdmin) async {
    final sAdminId = sAdmin['id'];
    if (sAdminId == null) return;

    setState(() {
      isSaving = true;
    });

    try {
      final url = "https://superadmin.srivagroups.in/api/s-admins/$sAdminId";
      debugPrint("--- [API REQUEST] DELETE $url ---");
      debugPrint("HEADERS: $headers");

      final response = await http.delete(
        Uri.parse(url),
        headers: headers,
      ).timeout(const Duration(seconds: 30));

      debugPrint("--- [API RESPONSE] DELETE $url ---");
      debugPrint("STATUS CODE: ${response.statusCode}");
      debugPrint("BODY: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 204) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Super Administrator deleted successfully!"), backgroundColor: Colors.green),
        );
        if (selectedSAdmin != null && selectedSAdmin!['id']?.toString() == sAdminId.toString()) {
          setState(() {
            selectedSAdmin = null;
            selectedPrivilegeIds.clear();
          });
        }
        fetchSAdmins();
      } else {
        throw Exception("Server returned code: ${response.statusCode}");
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error deleting super administrator: $e"), backgroundColor: Colors.red),
      );
    } finally {
      setState(() {
        isSaving = false;
      });
    }
  }

  // Helper field retrievers
  String _getSAdminName(Map<String, dynamic> admin) {
    final name = admin['fullName'] ?? admin['fullNameemail'] ?? admin['full_name'] ?? admin['name'];
    if (name != null && name.toString().isNotEmpty) {
      return name.toString();
    }
    return admin['email']?.toString() ?? "N/A";
  }

  String _getSAdminEmail(Map<String, dynamic> admin) {
    return admin['email']?.toString() ?? "";
  }

  String _getPanelName(Map<String, dynamic> admin) {
    return admin['panelName'] ?? admin['panel_name'] ?? admin['domain_name'] ?? admin['panel']?.toString() ?? "N/A";
  }

  String _getInitial(String name) {
    if (name.isEmpty) return "?";
    return name[0].toUpperCase();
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

  // Parse assigned privileges for displaying in the bottom table
  List<String> _getAssignedPrivilegeNames(Map<String, dynamic> admin) {
    var privilegesData = admin['privileges'] ?? admin['assigned_privileges'] ?? admin['privilege'] ?? admin['roles'] ?? admin['permissions'];
    
    // Parse JSON array string fallback (e.g. '["o6"]')
    if (privilegesData is String && privilegesData.trim().startsWith('[')) {
      try {
        privilegesData = jsonDecode(privilegesData);
      } catch (e) {
        debugPrint("Error decoding privilegesData string: $e");
      }
    }

    final List<String> names = [];
    
    if (privilegesData is List) {
      for (var item in privilegesData) {
        if (item is Map) {
          final nameVal = item['name'] ?? item['privilege'] ?? item['title'] ?? item['role'];
          if (nameVal != null) names.add(nameVal.toString());
        } else if (item != null) {
          names.add(item.toString());
        }
      }
    } else if (privilegesData is Map) {
      final nameVal = privilegesData['name'] ?? privilegesData['privilege'] ?? privilegesData['title'] ?? privilegesData['role'];
      if (nameVal != null) names.add(nameVal.toString());
    } else if (privilegesData is String && privilegesData.isNotEmpty) {
      names.addAll(privilegesData.split(',').map((s) => s.trim()));
    }

    // Recursive search fallback using fetched privileges
    if (names.isEmpty && privileges.isNotEmpty) {
      final allValues = _extractAllValuesLower(admin);
      for (var p in privileges) {
        if (p is Map) {
          final pName = (p['name'] ?? p['privilege'] ?? p['title'] ?? p['role'])?.toString().trim();
          if (pName != null && pName.isNotEmpty) {
            if (allValues.contains(pName.toLowerCase())) {
              names.add(pName);
            }
          }
        }
      }
    }

    return names.toSet().toList(); // Remove duplicates
  }

  // Initialize selected checkboxes from admin's assigned privileges
  void _populatePrivilegesForSelectedSAdmin(Map<String, dynamic> admin) {
    var privilegesData = admin['privileges'] ?? admin['assigned_privileges'] ?? admin['privilege'] ?? admin['roles'] ?? admin['permissions'];
    
    if (privilegesData is String && privilegesData.trim().startsWith('[')) {
      try {
        privilegesData = jsonDecode(privilegesData);
      } catch (e) {
        debugPrint("Error decoding privilegesData string in populate: $e");
      }
    }

    final List<int> ids = [];

    if (privilegesData is List) {
      for (var item in privilegesData) {
        if (item is Map) {
          final idVal = item['id'] ?? item['privilege_id'];
          if (idVal != null) {
            final idInt = int.tryParse(idVal.toString());
            if (idInt != null) ids.add(idInt);
          }
        } else if (item is int) {
          ids.add(item);
        } else if (item is String) {
          final matched = privileges.firstWhere(
            (p) => p is Map && (p['name']?.toString().toLowerCase() == item.toLowerCase() || p['privilege']?.toString().toLowerCase() == item.toLowerCase()),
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
    } else if (privilegesData is Map) {
      final idVal = privilegesData['id'] ?? privilegesData['privilege_id'];
      if (idVal != null) {
        final idInt = int.tryParse(idVal.toString());
        if (idInt != null) ids.add(idInt);
      }
    } else if (privilegesData is String && privilegesData.isNotEmpty) {
      final names = privilegesData.split(',').map((s) => s.trim().toLowerCase());
      for (var name in names) {
        final matched = privileges.firstWhere(
          (p) => p is Map && (p['name']?.toString().toLowerCase() == name || p['privilege']?.toString().toLowerCase() == name),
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

    // Recursive search fallback using privilege names
    if (ids.isEmpty && privileges.isNotEmpty) {
      final allValues = _extractAllValuesLower(admin);
      for (var p in privileges) {
        if (p is Map) {
          final pName = (p['name'] ?? p['privilege'] ?? p['title'] ?? p['role'])?.toString().trim();
          final pIdVal = p['id'];
          if (pName != null && pName.isNotEmpty && pIdVal != null) {
            if (allValues.contains(pName.toLowerCase())) {
              final idInt = int.tryParse(pIdVal.toString());
              if (idInt != null && !ids.contains(idInt)) {
                ids.add(idInt);
              }
            }
          }
        }
      }
    }

    setState(() {
      selectedPrivilegeIds = ids;
    });
  }

  // Open Searchable Dropdown BottomSheet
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
            List<dynamic> filtered = List.from(sAdmins);

            void filter(String query) {
              final q = query.toLowerCase().trim();
              setModalState(() {
                filtered = sAdmins.where((admin) {
                  final name = _getSAdminName(admin).toLowerCase();
                  final panel = _getPanelName(admin).toLowerCase();
                  return name.contains(q) || panel.contains(q);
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
                        "Select Super Administrator",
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
                      hintText: "Search S_Admin...",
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
                              child: Text("No Super Administrators found", style: TextStyle(color: Colors.grey)),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) => Divider(color: Colors.grey.shade100, height: 1),
                            itemBuilder: (context, index) {
                              final admin = filtered[index];
                              final name = _getSAdminName(admin);
                              final panel = _getPanelName(admin);

                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        name,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xffE2F9F0),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        "ACTIVE",
                                        style: TextStyle(color: Color(0xff10B981), fontSize: 10, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Text(
                                    panel,
                                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                                  ),
                                ),
                                onTap: () {
                                  Navigator.pop(context);
                                  setState(() {
                                    selectedSAdmin = admin;
                                  });
                                  _populatePrivilegesForSelectedSAdmin(admin);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F6FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xffF5F6FA),
        iconTheme: const IconThemeData(color: Colors.black),
        title: const Text(
          "S_Admin Assign",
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
              padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 90),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // CARD 1: Assign S_Admin Privileges Form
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
                          "Assign S_Admin Privileges",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Configure advanced system-wide permissions for Super Administrators.",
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
                          "Select Super Administrator",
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
                                    selectedSAdmin != null
                                        ? "${_getSAdminName(selectedSAdmin!)} (${_getPanelName(selectedSAdmin!)})"
                                        : "Choose a Super Admin...",
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: selectedSAdmin != null ? Colors.black87 : Colors.grey.shade500,
                                      fontWeight: selectedSAdmin != null ? FontWeight.w600 : FontWeight.normal,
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

                        // New Privilege textfield and Add Button row
                        Row(
                          children: [
                            const Text(
                              "System-Wide\nPrivileges",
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
                                controller: newPrivilegeController,
                                decoration: InputDecoration(
                                  hintText: "New Privilege...",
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
                                final text = newPrivilegeController.text.trim();
                                if (text.isNotEmpty) {
                                  addPrivilege(text);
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
                                "+ Add",
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Privilege checklist loading or content
                        if (isPrivilegesLoading)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(16.0),
                              child: CircularProgressIndicator(color: Colors.black),
                            ),
                          )
                        else if (privileges.isEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            alignment: Alignment.center,
                            child: Text(
                              "No privileges available. Add one above.",
                              style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                            ),
                          )
                        else
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: privileges.length,
                            itemBuilder: (context, index) {
                              final p = privileges[index];
                              final pIdStr = p['id']?.toString() ?? "";
                              final pId = int.tryParse(pIdStr) ?? -1;
                              final pName = p['name'] ?? p['privilege'] ?? p['title'] ?? "N/A";

                              final isChecked = selectedPrivilegeIds.contains(pId);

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
                                          if (pId == -1) return;
                                          setState(() {
                                            if (val == true) {
                                              if (!selectedPrivilegeIds.contains(pId)) {
                                                selectedPrivilegeIds.add(pId);
                                              }
                                            } else {
                                              selectedPrivilegeIds.remove(pId);
                                            }
                                          });
                                        },
                                      ),
                                      Expanded(
                                        child: Text(
                                          pName,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),

                        const SizedBox(height: 24),

                        // Save System Privileges Button
                        ElevatedButton(
                          onPressed: isSaving ? null : savePrivileges,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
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
                                  "Save System Privileges",
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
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
                          "Current System Assignments",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Card List for mobile display
                        if (isSAdminsLoading)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: CircularProgressIndicator(color: Colors.black),
                            ),
                          )
                        else if (sAdmins.isEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            alignment: Alignment.center,
                            child: const Text("No Super Administrator data found.", style: TextStyle(color: Colors.grey)),
                          )
                        else
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: sAdmins.length,
                            separatorBuilder: (context, index) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final admin = sAdmins[index];
                              final name = _getSAdminName(admin);
                              final panel = _getPanelName(admin);
                              final assignedPrivs = _getAssignedPrivilegeNames(admin);

                              return Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.grey.shade200),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Row 1: Name and Active status badge
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                              color: Colors.black87,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: const Color(0xffE2F9F0),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: const Text(
                                            "ACTIVE",
                                            style: TextStyle(
                                              color: Color(0xff10B981),
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    // Row 2: Panel Managed
                                    Text(
                                      panel,
                                      style: TextStyle(
                                        color: Colors.grey.shade500,
                                        fontSize: 12,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 12),
                                    const Divider(height: 1),
                                    const SizedBox(height: 12),
                                    // Row 3: Assigned privileges title
                                    Text(
                                      "ASSIGNED PRIVILEGES",
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey.shade400,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    // Row 4: Privileges badges wrap
                                    Wrap(
                                      spacing: 4,
                                      runSpacing: 4,
                                      children: assignedPrivs.isEmpty
                                          ? [
                                              Text(
                                                "No privileges assigned",
                                                style: TextStyle(
                                                  color: Colors.grey.shade400,
                                                  fontStyle: FontStyle.italic,
                                                  fontSize: 12,
                                                ),
                                              )
                                            ]
                                          : assignedPrivs.map((privName) {
                                              return Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: Colors.grey.shade100,
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  privName,
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.black87,
                                                  ),
                                                ),
                                              );
                                            }).toList(),
                                    ),
                                    const SizedBox(height: 16),
                                    // Row 5: Actions
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        // Edit Button
                                        InkWell(
                                          onTap: () {
                                            setState(() {
                                              selectedSAdmin = admin;
                                            });
                                            _populatePrivilegesForSelectedSAdmin(admin);
                                            mainScrollController.animateTo(
                                              0,
                                              duration: const Duration(milliseconds: 400),
                                              curve: Curves.easeOut,
                                            );
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: Colors.black,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: const Text(
                                              "Edit",
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        // Clear Button
                                        InkWell(
                                          onTap: () {
                                            showDialog(
                                              context: context,
                                              builder: (context) => AlertDialog(
                                                title: const Text("Clear Privileges"),
                                                content: Text("Are you sure you want to clear all privileges for '$name'?"),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () => Navigator.pop(context),
                                                    child: const Text("Cancel"),
                                                  ),
                                                  TextButton(
                                                    onPressed: () {
                                                      Navigator.pop(context);
                                                      clearPrivileges(admin);
                                                    },
                                                    child: const Text("Clear", style: TextStyle(color: Colors.red)),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              border: Border.all(color: Colors.red.shade300),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              "Clear",
                                              style: TextStyle(
                                                color: Colors.red.shade400,
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        // Delete Button
                                        InkWell(
                                          onTap: () {
                                            showDialog(
                                              context: context,
                                              builder: (context) => AlertDialog(
                                                title: const Text("Delete Super Administrator"),
                                                content: Text("Are you sure you want to delete Super Administrator '$name'? This action cannot be undone."),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () => Navigator.pop(context),
                                                    child: const Text("Cancel"),
                                                  ),
                                                  TextButton(
                                                    onPressed: () {
                                                      Navigator.pop(context);
                                                      deleteSAdmin(admin);
                                                    },
                                                    child: const Text("Delete", style: TextStyle(color: Colors.red)),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: Colors.red.shade500,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: const Text(
                                              "Delete",
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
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
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            left: 16,
            right: 16,
            bottom: _isBottomCardVisible ? 16 : -100,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                  BoxShadow(
                    color: Colors.black.withOpacity(0.02),
                    blurRadius: 12,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: Colors.white24,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.info_outline_rounded, color: Colors.amber, size: 16),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Tip: Select an administrator to retrieve assigned permission checks.",
                      style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 11, fontWeight: FontWeight.w500),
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
