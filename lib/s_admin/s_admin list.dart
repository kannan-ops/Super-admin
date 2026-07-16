import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class SAdminListPage extends StatefulWidget {
  final String? token;
  const SAdminListPage({super.key, this.token});

  @override
  State<SAdminListPage> createState() => _SAdminListPageState();
}

class _SAdminListPageState extends State<SAdminListPage> {
  // Lists
  List<dynamic> sAdmins = [];
  List<dynamic> filteredSAdmins = [];

  // Controllers & States
  final TextEditingController searchController = TextEditingController();
  late final ScrollController _scrollController;
  bool _isBottomCardVisible = true;
  bool isLoading = true;
  bool hasError = false;
  String errorMessage = "";

  @override
  void initState() {
    super.initState();
    fetchSAdmins();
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
    searchController.dispose();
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

  // Fetch s-admin list
  Future<void> fetchSAdmins() async {
    setState(() {
      isLoading = true;
      hasError = false;
    });

    try {
      final String url = "https://superadmin.srivagroups.in/api/s-admins/list";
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
          filteredSAdmins = list;
          isLoading = false;
        });
      } else {
        throw Exception("Server returned code: ${response.statusCode}");
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        hasError = true;
        errorMessage = e.toString();
      });
      debugPrint("Error fetching s-admins: $e");
    }
  }

  // Search filter handler
  void filterSearch(String query) {
    final q = query.toLowerCase().trim();
    setState(() {
      filteredSAdmins = sAdmins.where((item) {
        final name = _getSAdminName(item).toLowerCase();
        final email = _getSAdminEmail(item).toLowerCase();
        final panel = _getPanelName(item).toLowerCase();
        return name.contains(q) || email.contains(q) || panel.contains(q);
      }).toList();
    });
  }

  // Helper field retrievers
  String _getSAdminName(Map<String, dynamic> item) {
    final name = item['fullName'] ?? item['fullNameemail'] ?? item['full_name'] ?? item['name'];
    if (name != null && name.toString().isNotEmpty) {
      return name.toString();
    }
    return item['email']?.toString() ?? "N/A";
  }

  String _getSAdminEmail(Map<String, dynamic> item) {
    return item['email']?.toString() ?? "";
  }

  String _getPanelName(Map<String, dynamic> item) {
    return item['panelName'] ?? item['panel_name'] ?? item['domain_name'] ?? item['panel']?.toString() ?? "N/A";
  }

  String _getPanelLink(Map<String, dynamic> item) {
    return item['panelLink'] ?? item['panel_link'] ?? item['url'] ?? item['link']?.toString() ?? "";
  }

  // Helper to extract first letter for Avatar initials
  String _getInitial(String name) {
    if (name.isEmpty) return "?";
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
          "S_Admin List",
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
            onRefresh: fetchSAdmins,
            color: Colors.black,
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 90),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              const SizedBox(height: 10),
              const Text(
                "S_Admin List",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "View and manage all Super Administrators and their assigned panels.",
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),

              // Search Bar
              TextField(
                controller: searchController,
                onChanged: filterSearch,
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  hintText: "Search by name, email or panel..",
                  hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // S_Admin List Table Card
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
                                onPressed: fetchSAdmins,
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.black),
                                child: const Text("Retry", style: TextStyle(color: Colors.white)),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (filteredSAdmins.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 36),
                        alignment: Alignment.center,
                        child: Text(
                          searchController.text.isNotEmpty ? "No matching records found." : "No S_Admin records available.",
                          style: const TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredSAdmins.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = filteredSAdmins[index];
                          final name = _getSAdminName(item);
                          final email = _getSAdminEmail(item);
                          final panelName = _getPanelName(item);
                          final panelLink = _getPanelLink(item);
                          final status = item['status']?.toString() ?? "ACTIVE";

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
                                        color: const Color(0xffE2F9F0),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        status.toUpperCase(),
                                        style: const TextStyle(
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
                                // Panel Managed label & badge with Link copy option
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "PANEL MANAGED",
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.grey.shade400,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: Colors.grey.shade50,
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: Colors.grey.shade100),
                                          ),
                                          child: Text(
                                            panelName,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.black87,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (panelLink.isNotEmpty)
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
                                            size: 16,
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
    );
  }
}
