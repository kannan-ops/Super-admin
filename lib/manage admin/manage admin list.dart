import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class ManageAdminListPage extends StatefulWidget {
  final String? token;
  const ManageAdminListPage({super.key, this.token});

  @override
  State<ManageAdminListPage> createState() => _ManageAdminListPageState();
}

class _ManageAdminListPageState extends State<ManageAdminListPage> {
  List<dynamic> manageAdmins = [];
  List<dynamic> filteredAdmins = [];
  
  bool isLoading = true;
  bool hasError = false;
  String errorMessage = "";
  
  final TextEditingController searchController = TextEditingController();
  late final ScrollController _scrollController;
  bool _isBottomCardVisible = true;

  @override
  void initState() {
    super.initState();
    fetchManageAdmins();
    searchController.addListener(_filterAdmins);
    _scrollController = ScrollController();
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
    searchController.removeListener(_filterAdmins);
    searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Map<String, String> get headers {
    final Map<String, String> headerMap = {
      "Accept": "application/json",
    };
    if (widget.token != null && widget.token!.isNotEmpty) {
      headerMap["Authorization"] = "Bearer ${widget.token}";
    }
    return headerMap;
  }

  Future<void> fetchManageAdmins() async {
    setState(() {
      isLoading = true;
      hasError = false;
      errorMessage = "";
    });

    try {
      const String url = "https://superadmin.srivagroups.in/api/manage-admins/list";
      debugPrint("--- [API REQUEST] GET $url ---");
      final response = await http.get(Uri.parse(url), headers: headers).timeout(const Duration(seconds: 30));

      debugPrint("--- [API RESPONSE] GET $url ---");
      debugPrint("STATUS CODE: ${response.statusCode}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map && data.containsKey('data') && data['data'] is List) {
          setState(() {
            manageAdmins = data['data'];
            filteredAdmins = manageAdmins;
            isLoading = false;
          });
        } else if (data is List) {
          setState(() {
            manageAdmins = data;
            filteredAdmins = manageAdmins;
            isLoading = false;
          });
        } else {
          throw Exception("Invalid data structure returned by API.");
        }
      } else {
        throw Exception("Failed to load list. HTTP Status: ${response.statusCode}");
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        hasError = true;
        errorMessage = e.toString();
      });
      debugPrint("Error fetching manage admins list: $e");
    }
  }

  void _filterAdmins() {
    final query = searchController.text.toLowerCase().trim();
    if (query.isEmpty) {
      setState(() {
        filteredAdmins = manageAdmins;
      });
      return;
    }

    setState(() {
      filteredAdmins = manageAdmins.where((item) {
        final name = _getAdminName(item).toLowerCase();
        final email = _getAdminEmail(item).toLowerCase();
        final appId = _getAppId(item).toLowerCase();
        return name.contains(query) || email.contains(query) || appId.contains(query);
      }).toList();
    });
  }

  String _getAdminName(dynamic item) {
    if (item is Map) {
      return item['adminName']?.toString() ?? item['name']?.toString() ?? item['fullName']?.toString() ?? "";
    }
    return "";
  }

  String _getAdminEmail(dynamic item) {
    if (item is Map) {
      return item['email']?.toString() ?? "";
    }
    return "";
  }

  String _getAppId(dynamic item) {
    if (item is Map) {
      return item['appId']?.toString() ?? item['app_id']?.toString() ?? "";
    }
    return "";
  }

  String _getPanelName(dynamic item) {
    if (item is Map) {
      return item['panel']?.toString() ?? item['panelName']?.toString() ?? item['panel_name']?.toString() ?? "";
    }
    return "";
  }

  String _getPanelLink(dynamic item) {
    if (item is Map) {
      return item['panelLink']?.toString() ?? item['panel_link']?.toString() ?? item['url']?.toString() ?? "";
    }
    return "";
  }

  String _getInitial(String name) {
    if (name.isEmpty) return "A";
    return name[0].toUpperCase();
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
          "Manage Admin List",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Stack(
          children: [
            RefreshIndicator(
              onRefresh: fetchManageAdmins,
              color: Colors.black,
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 90),
            children: [
              const SizedBox(height: 10),
              const Text(
                "Manage Admin List",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 4),
              Text(
                "View and manage all designated Manage Administrators.",
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 24),

              // Search Bar
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: TextField(
                  controller: searchController,
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: "Search by name, email, App ID...",
                    hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                    prefixIcon: Icon(Icons.search_rounded, color: Colors.grey.shade400, size: 20),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Results Container Card
              Container(
                padding: const EdgeInsets.all(16),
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
                    // Mobile card items list display
                    if (isLoading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 36),
                          child: CircularProgressIndicator(color: Colors.black),
                        ),
                      )
                    else if (hasError)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Column(
                            children: [
                              const Icon(Icons.error_outline, color: Colors.red, size: 36),
                              const SizedBox(height: 8),
                              Text("Error loading list: $errorMessage", style: const TextStyle(fontSize: 13), textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: fetchManageAdmins,
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.black),
                                child: const Text("Retry", style: TextStyle(color: Colors.white)),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (filteredAdmins.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 36),
                        alignment: Alignment.center,
                        child: Text(
                          searchController.text.isNotEmpty ? "No matching records found." : "No Manage Admin records available.",
                          style: const TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredAdmins.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = filteredAdmins[index];
                          final name = _getAdminName(item);
                          final email = _getAdminEmail(item);
                          final appId = _getAppId(item);
                          final panel = _getPanelName(item);
                          final panelLink = _getPanelLink(item);
                          final status = item['status']?.toString() ?? "Active";

                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.grey.shade100),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // S.NO + Initial avatar + Name/Email + ACTIVE status row
                                Row(
                                  children: [
                                    // S.NO badge
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        "#${index + 1}",
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    // Initials Avatar
                                    CircleAvatar(
                                      radius: 18,
                                      backgroundColor: Colors.black,
                                      child: Text(
                                        _getInitial(name),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    // Name and Email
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
                                          if (email.isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              email,
                                              style: TextStyle(
                                                color: Colors.grey.shade500,
                                                fontSize: 11,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    // Status Badge
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: status.toLowerCase() == "active"
                                            ? const Color(0xffE2F9F0)
                                            : Colors.orange.shade50,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        status.toUpperCase(),
                                        style: TextStyle(
                                          color: status.toLowerCase() == "active"
                                              ? const Color(0xff10B981)
                                              : Colors.orange.shade700,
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
                                
                                // App ID and Panel Grid row
                                Row(
                                  children: [
                                    // App ID
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            "APP ID",
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.grey.shade400,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                            decoration: BoxDecoration(
                                              color: const Color(0xffF3E8FF), // Light purple
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              appId.isNotEmpty ? appId : "-",
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xff7C3AED), // Dark purple
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    // Panel
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            "PANEL",
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.grey.shade400,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                            decoration: BoxDecoration(
                                              color: Colors.grey.shade50,
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(color: Colors.grey.shade200),
                                            ),
                                            child: Text(
                                              panel.isNotEmpty ? panel : "-",
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.black87,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (panelLink.isNotEmpty) ...[
                                      const SizedBox(width: 8),
                                      IconButton(
                                        icon: Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: Colors.grey.shade50,
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: Colors.grey.shade100),
                                          ),
                                          child: Icon(
                                            Icons.copy_rounded,
                                            size: 15,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                        onPressed: () {
                                          Clipboard.setData(ClipboardData(text: panelLink));
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text("Link copied: $panelLink"),
                                              behavior: SnackBarBehavior.floating,
                                            ),
                                          );
                                        },
                                      ),
                                    ],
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
                        "Tip: Tap the copy icon to copy panel URL links.",
                        style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 11, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
