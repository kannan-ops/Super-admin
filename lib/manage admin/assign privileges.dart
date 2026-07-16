import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:http/http.dart' as http;

class ManageAdminAssignPrivilegesPage extends StatefulWidget {
  final String? token;
  const ManageAdminAssignPrivilegesPage({super.key, this.token});

  @override
  State<ManageAdminAssignPrivilegesPage> createState() => _ManageAdminAssignPrivilegesPageState();
}

class _ManageAdminAssignPrivilegesPageState extends State<ManageAdminAssignPrivilegesPage> {
  // Data lists
  List<dynamic> manageAdmins = [];
  List<dynamic> privileges = [];

  // Selection states
  Map<String, dynamic>? selectedAdmin;
  List<int> selectedPrivilegeIds = [];

  // Controllers
  final TextEditingController newPrivilegeController = TextEditingController();
  final ScrollController mainScrollController = ScrollController();

  // Loading states
  bool isAdminsLoading = true;
  bool isPrivilegesLoading = true;
  bool isCheckingAssignedPrivileges = false;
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

  // Load manage admins list and dynamic privileges checklists
  Future<void> loadData() async {
    fetchManageAdmins();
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

  // Fetch manage administrators list
  Future<void> fetchManageAdmins() async {
    setState(() {
      isAdminsLoading = true;
    });
    try {
      const String url = "https://superadmin.srivagroups.in/api/manage-admins/list";
      debugPrint("--- [API REQUEST] GET $url ---");
      final response = await http.get(Uri.parse(url), headers: headers).timeout(const Duration(seconds: 30));

      debugPrint("--- [API RESPONSE] GET $url ---");
      debugPrint("STATUS CODE: ${response.statusCode}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<dynamic> list = [];
        if (data is Map && data.containsKey("data") && data["data"] is List) {
          list = data["data"];
        } else if (data is List) {
          list = data;
        }

        setState(() {
          manageAdmins = list;
          isAdminsLoading = false;
        });

        // Refill selected admin details if we have one selected
        if (selectedAdmin != null) {
          final updated = list.firstWhere(
            (item) => item['id']?.toString() == selectedAdmin!['id']?.toString(),
            orElse: () => null,
          );
          if (updated != null) {
            setState(() {
              selectedAdmin = updated;
            });
            _onAdminSelected(updated);
          }
        }
      } else {
        throw Exception("Server returned code: ${response.statusCode}");
      }
    } catch (e) {
      setState(() {
        isAdminsLoading = false;
      });
      debugPrint("Error fetching manage admins: $e");
    }
  }

  // Fetch privileges checklist
  Future<void> fetchPrivileges() async {
    setState(() {
      isPrivilegesLoading = true;
    });
    try {
      const String url = "https://superadmin.srivagroups.in/api/manage-admin/privileges";
      debugPrint("--- [API REQUEST] GET $url ---");
      final response = await http.get(Uri.parse(url), headers: headers).timeout(const Duration(seconds: 30));

      debugPrint("--- [API RESPONSE] GET $url ---");
      debugPrint("STATUS CODE: ${response.statusCode}");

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
      debugPrint("Error fetching privileges list: $e");
    }
  }

  // Call API to fetch assigned privileges when selecting an administrator
  Future<void> _onAdminSelected(Map<String, dynamic> admin) async {
    final adminId = admin['id'];
    if (adminId == null) return;

    setState(() {
      selectedAdmin = admin;
      isCheckingAssignedPrivileges = true;
      selectedPrivilegeIds.clear();
    });

    try {
      final String url = "https://superadmin.srivagroups.in/api/manage-admin/privileges/$adminId";
      debugPrint("--- [API REQUEST] GET $url ---");
      final response = await http.get(Uri.parse(url), headers: headers).timeout(const Duration(seconds: 30));

      debugPrint("--- [API RESPONSE] GET $url ---");
      debugPrint("STATUS CODE: ${response.statusCode}");
      debugPrint("BODY: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<dynamic> assignedList = [];
        if (data is Map && data.containsKey("data") && data["data"] is List) {
          assignedList = data["data"];
        } else if (data is List) {
          assignedList = data;
        }

        final List<int> ids = [];
        for (var item in assignedList) {
          if (item is Map) {
            final idVal = item['id'] ?? item['privilege_id'] ?? item['privilegeId'];
            if (idVal != null) {
              final parsedId = int.tryParse(idVal.toString());
              if (parsedId != null) ids.add(parsedId);
            } else {
              // Fallback to name match
              final nameVal = item['name'] ?? item['privilege'] ?? item['title'] ?? item['role'];
              if (nameVal != null) {
                final match = privileges.firstWhere(
                  (p) => (p['name'] ?? p['privilege'] ?? p['title'])?.toString().toLowerCase() == nameVal.toString().toLowerCase(),
                  orElse: () => null,
                );
                if (match != null && match['id'] != null) {
                  final parsedId = int.tryParse(match['id'].toString());
                  if (parsedId != null) ids.add(parsedId);
                }
              }
            }
          } else if (item != null) {
            final parsedId = int.tryParse(item.toString());
            if (parsedId != null) {
              ids.add(parsedId);
            } else {
              // Fallback to name match
              final match = privileges.firstWhere(
                (p) => (p['name'] ?? p['privilege'] ?? p['title'])?.toString().toLowerCase() == item.toString().toLowerCase(),
                orElse: () => null,
              );
              if (match != null && match['id'] != null) {
                final parsedId = int.tryParse(match['id'].toString());
                if (parsedId != null) ids.add(parsedId);
              }
            }
          }
        }

        setState(() {
          selectedPrivilegeIds = ids;
          isCheckingAssignedPrivileges = false;
        });
      } else {
        throw Exception("Server returned code: ${response.statusCode}");
      }
    } catch (e) {
      setState(() {
        isCheckingAssignedPrivileges = false;
      });
      debugPrint("Error fetching assigned privileges: $e");
    }
  }

  // Add new dynamic privilege to the pool
  Future<void> addPrivilege(String name) async {
    if (name.isEmpty) return;

    try {
      const url = "https://superadmin.srivagroups.in/api/manage-admin/privileges/add";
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

      if (response.statusCode == 200 || response.statusCode == 201) {
        newPrivilegeController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Privilege added successfully!"), backgroundColor: Colors.green),
        );
        fetchPrivileges(); // Reload checklist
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

  // Save selected privileges for selected manage administrator
  Future<void> savePrivileges() async {
    if (selectedAdmin == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a Manage Administrator first."), backgroundColor: Colors.orange),
      );
      return;
    }

    final adminIdStr = selectedAdmin!['id'];
    if (adminIdStr == null) return;
    final adminId = int.tryParse(adminIdStr.toString());
    if (adminId == null) return;

    setState(() {
      isSaving = true;
    });

    try {
      // Get selected privileges names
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

      const String assignUrl = "https://superadmin.srivagroups.in/api/manage-admin/privileges/assign";
      final assignBody = jsonEncode({
        "manage_admin_id": adminId,
        "manageAdminId": adminId,
        "admin_id": adminId,
        "adminId": adminId,
        "id": adminId,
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

  // Clear privileges for selected administrator
  Future<void> clearPrivileges(Map<String, dynamic> admin) async {
    final adminIdStr = admin['id'];
    if (adminIdStr == null) return;
    final adminId = int.tryParse(adminIdStr.toString());
    if (adminId == null) return;

    setState(() {
      isSaving = true;
    });

    try {
      const url = "https://superadmin.srivagroups.in/api/manage-admin/privileges/assign";
      final body = jsonEncode({
        "manage_admin_id": adminId,
        "manageAdminId": adminId,
        "admin_id": adminId,
        "adminId": adminId,
        "id": adminId,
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

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Privileges cleared successfully!"), backgroundColor: Colors.green),
        );
        if (selectedAdmin != null && selectedAdmin!['id']?.toString() == adminId.toString()) {
          setState(() {
            selectedPrivilegeIds.clear();
          });
        }
        fetchManageAdmins();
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

  // Show bottom sheet to select administrator with searchable filter
  void _showAdminSearchModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final double keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
            final double modalHeight = MediaQuery.of(context).size.height * 0.7;

            // Search logic local to bottom sheet
            final searchControllerLocal = TextEditingController();
            List<dynamic> filteredLocal = List.from(manageAdmins);

            void filterLocal() {
              final query = searchControllerLocal.text.toLowerCase().trim();
              setModalState(() {
                if (query.isEmpty) {
                  filteredLocal = List.from(manageAdmins);
                } else {
                  filteredLocal = manageAdmins.where((item) {
                    final name = _getAdminName(item).toLowerCase();
                    final email = _getAdminEmail(item).toLowerCase();
                    final panel = _getPanelName(item).toLowerCase();
                    return name.contains(query) || email.contains(query) || panel.contains(query);
                  }).toList();
                }
              });
            }

            searchControllerLocal.addListener(filterLocal);

            return Container(
              height: modalHeight + keyboardHeight,
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: 20 + keyboardHeight,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Modal Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Choose a Manage Admin...",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Search Field
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xffF5F6FA),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextField(
                      controller: searchControllerLocal,
                      autofocus: true,
                      style: const TextStyle(fontSize: 14),
                      decoration: const InputDecoration(
                        hintText: "Search Manage Admin...",
                        hintStyle: TextStyle(color: Colors.grey, fontSize: 13),
                        prefixIcon: Icon(Icons.search_rounded, color: Colors.grey, size: 20),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Administrators list
                  Expanded(
                    child: filteredLocal.isEmpty
                        ? const Center(
                            child: Text(
                              "No matching administrators found.",
                              style: TextStyle(color: Colors.grey, fontSize: 13),
                            ),
                          )
                        : ListView.separated(
                            itemCount: filteredLocal.length,
                            separatorBuilder: (context, index) => Divider(color: Colors.grey.shade100, height: 1),
                            itemBuilder: (context, index) {
                              final admin = filteredLocal[index];
                              final name = _getAdminName(admin);
                              final email = _getAdminEmail(admin);
                              final panel = _getPanelName(admin);
                              final isSelected = selectedAdmin != null && selectedAdmin!['id']?.toString() == admin['id']?.toString();

                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(vertical: 4),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        name,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: isSelected ? Colors.black : Colors.black87,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xffE2F9F0),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        "ACTIVE",
                                        style: TextStyle(
                                          color: Color(0xff10B981),
                                          fontSize: 8,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 2.0),
                                  child: Text(
                                    "$email • $panel",
                                    style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                trailing: isSelected
                                    ? const Icon(Icons.check_circle_rounded, color: Colors.black)
                                    : null,
                                onTap: () {
                                  Navigator.pop(context);
                                  _onAdminSelected(admin);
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

  // Field helpers
  String _getAdminName(dynamic admin) {
    if (admin is Map) {
      return admin['adminName']?.toString() ?? admin['name']?.toString() ?? admin['fullName']?.toString() ?? "";
    }
    return "";
  }

  String _getAdminEmail(dynamic admin) {
    if (admin is Map) {
      return admin['email']?.toString() ?? "";
    }
    return "";
  }

  String _getPanelName(dynamic admin) {
    if (admin is Map) {
      return admin['panel']?.toString() ?? admin['panelName']?.toString() ?? admin['panel_name']?.toString() ?? "";
    }
    return "";
  }

  String _getInitial(String name) {
    if (name.isEmpty) return "?";
    return name[0].toUpperCase();
  }

  // Recursive fallback parsing of list privileges
  List<String> _getAssignedPrivilegeNames(dynamic admin) {
    if (admin is! Map) return [];
    var privilegesData = admin['privileges'] ?? admin['assigned_privileges'] ?? admin['privilege'] ?? admin['roles'] ?? admin['permissions'];
    
    if (privilegesData is String && privilegesData.trim().startsWith('[')) {
      try {
        privilegesData = jsonDecode(privilegesData);
      } catch (e) {
        debugPrint("Error parsing privileges: $e");
      }
    }

    final List<String> names = [];
    if (privilegesData is List) {
      for (var item in privilegesData) {
        if (item is Map) {
          final pName = item['name'] ?? item['privilege'] ?? item['title'] ?? item['role'];
          if (pName != null) names.add(pName.toString());
        } else if (item != null) {
          names.add(item.toString());
        }
      }
    } else if (privilegesData is Map) {
      final pName = privilegesData['name'] ?? privilegesData['privilege'] ?? privilegesData['title'] ?? privilegesData['role'];
      if (pName != null) names.add(pName.toString());
    } else if (privilegesData is String && privilegesData.isNotEmpty) {
      names.addAll(privilegesData.split(',').map((s) => s.trim()));
    }

    // Try fallback mapping using local checklist pool
    if (names.isEmpty && privileges.isNotEmpty) {
      final allValues = _extractAllValuesLower(admin);
      for (var p in privileges) {
        if (p is Map) {
          final pName = (p['name'] ?? p['privilege'] ?? p['title'])?.toString().trim();
          if (pName != null && pName.isNotEmpty) {
            if (allValues.contains(pName.toLowerCase())) {
              names.add(pName);
            }
          }
        }
      }
    }

    return names.toSet().toList();
  }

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F6FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xffF5F6FA),
        iconTheme: const IconThemeData(color: Colors.black),
        title: const Text(
          "Assign Privileges",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            controller: mainScrollController,
            padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 90),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                const Text(
                  "Assign Manage Admin Privileges",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Configure advanced system-wide permissions for Manage Administrators.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 24),

                // Core Assignment Form
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Select Admin
                      const Text(
                        "Select Manage Administrator",
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: isAdminsLoading ? null : _showAdminSearchModal,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: isAdminsLoading
                                    ? Row(
                                        children: [
                                          const SizedBox(
                                            height: 12,
                                            width: 12,
                                            child: CircularProgressIndicator(color: Colors.black, strokeWidth: 1.5),
                                          ),
                                          const SizedBox(width: 8),
                                          Text("Loading administrators...", style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
                                        ],
                                      )
                                    : Text(
                                        selectedAdmin != null
                                            ? _getAdminName(selectedAdmin)
                                            : "Choose a Manage Admin...",
                                        style: TextStyle(
                                          color: selectedAdmin != null ? Colors.black87 : Colors.grey.shade400,
                                          fontSize: 13,
                                        ),
                                      ),
                              ),
                              Icon(Icons.arrow_drop_down, color: Colors.grey.shade500),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Add dynamic privilege
                      const Text(
                        "System Privileges Pool",
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: newPrivilegeController,
                              style: const TextStyle(fontSize: 14),
                              decoration: InputDecoration(
                                hintText: "New Privilege...",
                                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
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
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                              elevation: 0,
                            ),
                            child: const Text("Add", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Privileges Checklist Checkbox List
                      if (isPrivilegesLoading)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: CircularProgressIndicator(color: Colors.black),
                          ),
                        )
                      else if (privileges.isEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          alignment: Alignment.center,
                          child: const Text("No privileges available in pool.", style: TextStyle(color: Colors.grey, fontSize: 13)),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: privileges.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final priv = privileges[index];
                            final pIdStr = priv['id'];
                            if (pIdStr == null) return const SizedBox();
                            final pId = int.tryParse(pIdStr.toString());
                            if (pId == null) return const SizedBox();
                            
                            final pName = priv['name'] ?? priv['privilege'] ?? priv['title'] ?? priv['role'] ?? "N/A";
                            final isChecked = selectedPrivilegeIds.contains(pId);

                            return InkWell(
                              onTap: isCheckingAssignedPrivileges
                                  ? null
                                  : () {
                                      setState(() {
                                        if (isChecked) {
                                          selectedPrivilegeIds.remove(pId);
                                        } else {
                                          selectedPrivilegeIds.add(pId);
                                        }
                                      });
                                    },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isChecked ? Colors.black87 : Colors.grey.shade200,
                                    width: isChecked ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Transform.scale(
                                      scale: 0.9,
                                      child: Checkbox(
                                        value: isChecked,
                                        activeColor: Colors.black,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                        onChanged: isCheckingAssignedPrivileges
                                            ? null
                                            : (val) {
                                                setState(() {
                                                  if (isChecked) {
                                                    selectedPrivilegeIds.remove(pId);
                                                  } else {
                                                    selectedPrivilegeIds.add(pId);
                                                  }
                                                });
                                              },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        pName.toString(),
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: isChecked ? FontWeight.bold : FontWeight.normal,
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
                      const SizedBox(height: 28),

                      // Submit button
                      ElevatedButton(
                        onPressed: (isSaving || isCheckingAssignedPrivileges) ? null : savePrivileges,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          elevation: 0,
                        ),
                        child: (isSaving || isCheckingAssignedPrivileges)
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Text("Save Manage Admin Privileges", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Current System Assignments
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      "Current System Assignments",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (isAdminsLoading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 36),
                          child: CircularProgressIndicator(color: Colors.black),
                        ),
                      )
                    else if (manageAdmins.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        alignment: Alignment.center,
                        child: const Text("No Manage Administrator data found.", style: TextStyle(color: Colors.grey, fontSize: 13)),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: manageAdmins.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final admin = manageAdmins[index];
                          final name = _getAdminName(admin);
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
                                // S.NO + Initials + Name + ACTIVE badge
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 16,
                                      backgroundColor: Colors.black,
                                      child: Text(
                                        _getInitial(name),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                              color: Colors.black87,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            panel,
                                            style: TextStyle(
                                              color: Colors.grey.shade500,
                                              fontSize: 11,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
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
                                const SizedBox(height: 12),
                                const Divider(height: 1),
                                const SizedBox(height: 12),

                                // Assigned Privileges Area
                                Text(
                                  "ASSIGNED PRIVILEGES",
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.shade400,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                if (assignedPrivs.isEmpty)
                                  Text(
                                    "No privileges assigned",
                                    style: TextStyle(color: Colors.grey.shade400, fontSize: 12, fontStyle: FontStyle.italic),
                                  )
                                else
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: assignedPrivs.map((privName) {
                                      return Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade50,
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: Colors.grey.shade200),
                                        ),
                                        child: Text(
                                          privName,
                                          style: const TextStyle(
                                            color: Colors.black87,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                const SizedBox(height: 16),
                                const Divider(height: 1),
                                const SizedBox(height: 12),

                                // Actions row (Edit / Clear)
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    // Edit
                                    ElevatedButton(
                                      onPressed: () {
                                        _onAdminSelected(admin);
                                        mainScrollController.animateTo(
                                          0,
                                          duration: const Duration(milliseconds: 400),
                                          curve: Curves.easeInOut,
                                        );
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.black,
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      ),
                                      child: const Text("Edit", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                    ),
                                    const SizedBox(width: 8),
                                    // Clear
                                    OutlinedButton(
                                      onPressed: () {
                                        showDialog(
                                          context: context,
                                          builder: (context) => AlertDialog(
                                            title: const Text("Clear Privileges", style: TextStyle(fontWeight: FontWeight.bold)),
                                            content: Text("Are you sure you want to clear all assigned privileges for '$name'?"),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.pop(context),
                                                child: const Text("Cancel", style: TextStyle(color: Colors.black54)),
                                              ),
                                              TextButton(
                                                onPressed: () {
                                                  Navigator.pop(context);
                                                  clearPrivileges(admin);
                                                },
                                                child: const Text("Clear", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                      style: OutlinedButton.styleFrom(
                                        side: const BorderSide(color: Color(0xffFECACA)),
                                        foregroundColor: const Color(0xffEF4444),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      ),
                                      child: const Text("Clear", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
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
              ],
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
