import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:http/http.dart' as http;
import '../utils/cache_manager.dart';

class AddSAdminPage extends StatefulWidget {
  final String? token;
  const AddSAdminPage({super.key, this.token});

  @override
  State<AddSAdminPage> createState() => _AddSAdminPageState();
}

class _AddSAdminPageState extends State<AddSAdminPage> {
  // Lists
  List<dynamic> admins = [];
  List<dynamic> domains = [];

  // Selections & Controllers
  Map<String, dynamic>? selectedAdmin;
  Map<String, dynamic>? selectedDomain;
  
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController linkController = TextEditingController();

  // Loading states
  bool isAdminsLoading = true;
  bool isDomainsLoading = true;
  bool isSaving = false;
  bool obscurePassword = true;
  final ScrollController _scrollController = ScrollController();
  bool _isBottomCardVisible = true;

  @override
  void initState() {
    super.initState();
    loadAdmins();
    loadDomains();
    _scrollController.addListener(() {
      if (_scrollController.position.userScrollDirection == ScrollDirection.reverse) {
        if (_isBottomCardVisible) {
          setState(() {
            _isBottomCardVisible = false;
          });
        }
      } else if (_scrollController.position.userScrollDirection == ScrollDirection.forward) {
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
    emailController.dispose();
    passwordController.dispose();
    linkController.dispose();
    _scrollController.dispose();
    super.dispose();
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

  // Load admins list from API
  Future<void> loadAdmins() async {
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

  // Load domains list from API
  Future<void> loadDomains() async {
    setState(() {
      isDomainsLoading = true;
    });
    try {
      debugPrint("--- [API REQUEST] GET https://domain.jobes24x7.com/api/domains/all ---");
      final response = await http.get(
        Uri.parse("https://domain.jobes24x7.com/api/domains/all"),
      ).timeout(const Duration(seconds: 30));

      debugPrint("--- [API RESPONSE] GET https://domain.jobes24x7.com/api/domains/all ---");
      debugPrint("STATUS CODE: ${response.statusCode}");
      debugPrint("BODY: ${response.body}");

      if (response.statusCode == 200) {
        final Map<String, dynamic> root = jsonDecode(response.body);
        if (root.containsKey('data') && root['data'] is Map) {
          final Map<String, dynamic> dataNode = root['data'];
          if (dataNode.containsKey('data') && dataNode['data'] is List) {
            final List<dynamic> list = dataNode['data'];
            setState(() {
              domains = list;
              isDomainsLoading = false;
            });
            return;
          }
        }
        throw Exception("Invalid domain array structure returned by API.");
      } else {
        throw Exception("Failed to load domains. HTTP Status: ${response.statusCode}");
      }
    } catch (e) {
      setState(() {
        isDomainsLoading = false;
      });
      debugPrint("Error fetching domains: $e");
    }
  }

  // Save/Create S_Admin
  Future<void> createSAdmin() async {
    if (selectedAdmin == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select an administrator first."), backgroundColor: Colors.orange),
      );
      return;
    }
    if (selectedDomain == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a panel name."), backgroundColor: Colors.orange),
      );
      return;
    }
    if (passwordController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a login password."), backgroundColor: Colors.orange),
      );
      return;
    }

    final adminIdStr = selectedAdmin!['id'] ?? selectedAdmin!['admin_id'] ?? selectedAdmin!['adminId'];
    if (adminIdStr == null) return;
    final adminId = int.tryParse(adminIdStr.toString());
    if (adminId == null) return;

    final String panelName = (selectedDomain!['panel_name'] != null && selectedDomain!['panel_name'].toString().isNotEmpty)
        ? selectedDomain!['panel_name']
        : selectedDomain!['domain_name'] ?? "";

    setState(() {
      isSaving = true;
    });

    final String url = "https://superadmin.srivagroups.in/api/s-admins/add";
    final body = jsonEncode({
      "admin_id": adminId,
      "adminId": adminId,
      "email": emailController.text.trim(),
      "password": passwordController.text.trim(),
      "panelName": panelName,
      "panelLink": linkController.text.trim(),
    });

    try {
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("S_Admin created successfully!"), backgroundColor: Colors.green),
        );
        Navigator.pop(context); // Go back
      } else {
        final errorMsg = jsonDecode(response.body)["message"] ?? "Failed to create S_Admin";
        throw Exception(errorMsg);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error creating S_Admin: $e"), backgroundColor: Colors.red),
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

  // Open Searchable Admin Selection Dropdown BottomSheet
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
                      hintText: "Search by name or email...",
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
                                    emailController.text = email; // Populate email automatically
                                  });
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
          "Add New S_Admin",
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
          SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 90),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                const Text(
                  "Add New S_Admin",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 24),

                // Promotion Details Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.grey.shade200),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.02),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                      BoxShadow(
                        color: Colors.black.withOpacity(0.01),
                        blurRadius: 12,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header Row
                      Row(
                        children: [
                          Icon(Icons.verified_user_outlined, color: Colors.grey.shade800, size: 20),
                          const SizedBox(width: 8),
                          const Text(
                            "Promotion Details",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Divider(color: Colors.grey.shade100, height: 1),
                      const SizedBox(height: 24),

                      // Select Admin Label
                      const Text(
                        "Select Admin",
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                      ),
                      const SizedBox(height: 8),

                      // Select Admin custom dropdown field
                      InkWell(
                        onTap: isAdminsLoading ? null : _showSearchableAdminDropdown,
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
                                child: isAdminsLoading
                                    ? Row(
                                        children: [
                                          const SizedBox(
                                              height: 14,
                                              width: 14,
                                              child: CircularProgressIndicator(color: Colors.black, strokeWidth: 1.5)),
                                          const SizedBox(width: 10),
                                          Text("Loading administrators...", style: TextStyle(color: Colors.grey.shade500, fontSize: 14)),
                                        ],
                                      )
                                    : Text(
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

                      // Login Email
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Login Email",
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: emailController,
                            style: const TextStyle(fontSize: 14),
                            decoration: InputDecoration(
                              hintText: "S_Admin Email ID",
                              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Login Password
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Login Password",
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: passwordController,
                            obscureText: obscurePassword,
                            style: const TextStyle(fontSize: 14),
                            decoration: InputDecoration(
                              hintText: "New Password",
                              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                  color: Colors.grey.shade400,
                                  size: 18,
                                ),
                                onPressed: () {
                                  setState(() {
                                    obscurePassword = !obscurePassword;
                                  });
                                },
                              ),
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
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Panel Name Dropdown
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Panel Name",
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<Map<String, dynamic>>(
                                value: selectedDomain,
                                hint: isDomainsLoading
                                    ? Row(
                                        children: [
                                          const SizedBox(
                                              height: 12,
                                              width: 12,
                                              child: CircularProgressIndicator(color: Colors.black, strokeWidth: 1.5)),
                                          const SizedBox(width: 8),
                                          Text("Loading...", style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
                                        ],
                                      )
                                    : Text("Select Panel N", style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
                                isExpanded: true,
                                icon: Icon(Icons.arrow_drop_down, color: Colors.grey.shade500),
                                items: domains.map<DropdownMenuItem<Map<String, dynamic>>>((d) {
                                  final name = (d['panel_name'] != null && d['panel_name'].toString().isNotEmpty)
                                      ? d['panel_name']
                                      : d['domain_name'] ?? "";
                                  final displayName = "$name (${d['extension'] ?? ''})";
                                  return DropdownMenuItem<Map<String, dynamic>>(
                                    value: d as Map<String, dynamic>,
                                    child: Text(displayName, style: const TextStyle(fontSize: 13, color: Colors.black87), overflow: TextOverflow.ellipsis),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  setState(() {
                                    selectedDomain = val;
                                    if (val != null) {
                                      linkController.text = val['url']?.toString() ?? "";
                                    }
                                  });
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Panel Link
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Panel Link",
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: linkController,
                            style: const TextStyle(fontSize: 13),
                            readOnly: true, // Auto-filled from dropdown selection
                            decoration: InputDecoration(
                              hintText: "Select Panel Li",
                              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.grey.shade200),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.grey.shade200),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Confirm S_Admin Status check widget
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xffF7F9FC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 3.5,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.blue.shade300,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "Confirm S_Admin Status",
                                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "Grant full administrative privileges for this panel.",
                                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Buttons row
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(context),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: Colors.grey.shade300),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              child: const Text(
                                "Cancel",
                                style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: isSaving ? null : createSAdmin,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.black,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                elevation: 0,
                              ),
                              child: isSaving
                                  ? const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                    )
                                  : const Text(
                                      "Create S_Admin",
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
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
                      "Tip: Fields marked are required before saving admin details.",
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
