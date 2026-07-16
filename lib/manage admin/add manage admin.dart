import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:http/http.dart' as http;

class AddManageAdminPage extends StatefulWidget {
  final String? token;
  const AddManageAdminPage({super.key, this.token});

  @override
  State<AddManageAdminPage> createState() => _AddManageAdminPageState();
}

class _AddManageAdminPageState extends State<AddManageAdminPage> {
  // Lists
  List<dynamic> domains = [];

  // Selections & Controllers
  Map<String, dynamic>? selectedDomain;
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController urlController = TextEditingController();
  
  // Default status
  String status = "Active";

  // Loading states
  bool isDomainsLoading = true;
  bool isSaving = false;
  bool obscurePassword = true;
  final ScrollController _scrollController = ScrollController();
  bool _isBottomCardVisible = true;

  @override
  void initState() {
    super.initState();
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
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    urlController.dispose();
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

  // Load domains list from API
  Future<void> loadDomains() async {
    setState(() {
      isDomainsLoading = true;
    });
    try {
      const String url = "https://domain.jobes24x7.com/api/domains/all";
      debugPrint("--- [API REQUEST] GET $url ---");
      final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 30));

      debugPrint("--- [API RESPONSE] GET $url ---");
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

  // Save/Create Manage Admin
  Future<void> createManageAdmin() async {
    if (nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter the administrator name."), backgroundColor: Colors.orange),
      );
      return;
    }
    if (emailController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter the admin email address."), backgroundColor: Colors.orange),
      );
      return;
    }
    if (passwordController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a login password."), backgroundColor: Colors.orange),
      );
      return;
    }
    if (selectedDomain == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a panel."), backgroundColor: Colors.orange),
      );
      return;
    }

    final String panelName = (selectedDomain!['panel_name'] != null && selectedDomain!['panel_name'].toString().isNotEmpty)
        ? selectedDomain!['panel_name']
        : selectedDomain!['domain_name'] ?? "";

    setState(() {
      isSaving = true;
    });

    final String appId = selectedDomain!['app_id']?.toString() ?? selectedDomain!['appId']?.toString() ?? "";

    const String url = "https://superadmin.srivagroups.in/api/manage-admins/add";
    final body = jsonEncode({
      "adminName": nameController.text.trim(),
      "admin_name": nameController.text.trim(),
      "name": nameController.text.trim(),
      "fullName": nameController.text.trim(),
      "full_name": nameController.text.trim(),
      "email": emailController.text.trim(),
      "password": passwordController.text.trim(),
      "panel": panelName,
      "panelName": panelName,
      "panel_name": panelName,
      "appId": appId,
      "app_id": appId,
      "panelLink": urlController.text.trim(),
      "panel_link": urlController.text.trim(),
      "url": urlController.text.trim(),
      "status": status,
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
          const SnackBar(content: Text("Manage Admin created successfully!"), backgroundColor: Colors.green),
        );
        if (mounted) {
          Navigator.pop(context); // Return back to list dashboard
        }
      } else {
        final errorMsg = jsonDecode(response.body)["message"] ?? "Failed to create Manage Admin";
        throw Exception(errorMsg);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error creating Manage Admin: $e"), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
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
          "Add Manage Admin",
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
                  "Add Manage Admin",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 24),

                // Form details card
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
                      // Form Header
                      Row(
                        children: [
                          Icon(Icons.person_add_alt_1_outlined, color: Colors.grey.shade800, size: 20),
                          const SizedBox(width: 8),
                          const Text(
                            "Admin Details",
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

                      // Admin Name
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Admin Name",
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: nameController,
                            style: const TextStyle(fontSize: 14),
                            decoration: InputDecoration(
                              hintText: "Enter Admin Name",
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

                      // Email
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Email",
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: emailController,
                            style: const TextStyle(fontSize: 14),
                            decoration: InputDecoration(
                              hintText: "Admin Email ID",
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

                      // Password
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Password",
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: passwordController,
                            obscureText: obscurePassword,
                            style: const TextStyle(fontSize: 14),
                            decoration: InputDecoration(
                              hintText: "Enter Password",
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
                                  borderSide: BorderSide(color: Colors.grey.shade200)),
                              focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade400)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Panel Dropdown
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Panel",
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
                                    : Text("Select a Panel", style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
                                isExpanded: true,
                                icon: Icon(Icons.arrow_drop_down, color: Colors.grey.shade500),
                                items: domains.map<DropdownMenuItem<Map<String, dynamic>>>((d) {
                                  final name = (d['panel_name'] != null && d['panel_name'].toString().isNotEmpty)
                                      ? d['panel_name']
                                      : d['domain_name'] ?? "";
                                  return DropdownMenuItem<Map<String, dynamic>>(
                                    value: d as Map<String, dynamic>,
                                    child: Text(name.toString(), style: const TextStyle(fontSize: 13, color: Colors.black87), overflow: TextOverflow.ellipsis),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  setState(() {
                                    selectedDomain = val;
                                    if (val != null) {
                                      urlController.text = val['url']?.toString() ?? "";
                                    }
                                  });
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // URL display field
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "URL",
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: urlController,
                            style: const TextStyle(fontSize: 13),
                            readOnly: true, // Autofills from Panel selection
                            decoration: InputDecoration(
                              hintText: "Select URL",
                              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade200)),
                              focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade200)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Status Dropdown
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Status",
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
                              child: DropdownButton<String>(
                                value: status,
                                isExpanded: true,
                                icon: Icon(Icons.arrow_drop_down, color: Colors.grey.shade500),
                                items: ["Active", "Inactive"].map<DropdownMenuItem<String>>((val) {
                                  return DropdownMenuItem<String>(
                                    value: val,
                                    child: Text(val, style: const TextStyle(fontSize: 13, color: Colors.black87)),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() {
                                      status = val;
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),

                      // Actions Row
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
                              onPressed: isSaving ? null : createManageAdmin,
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
                                      "Create Manage Admin",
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
