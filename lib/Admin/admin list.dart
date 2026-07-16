import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../utils/cache_manager.dart';

class AdminListPage extends StatefulWidget {
  final String? token;
  const AdminListPage({super.key, this.token});

  @override
  State<AdminListPage> createState() => _AdminListPageState();
}

class _AdminListPageState extends State<AdminListPage> {
  List<dynamic> admins = [];
  List<dynamic> filteredAdmins = [];

  bool isLoading = true;
  bool hasError = false;
  String errorMessage = "";

  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    
    // Attempt to load from memory cache for instant render
    final cached = CacheManager.get('admins_list');
    if (cached != null && cached is List) {
      admins = cached;
      filteredAdmins = cached;
      isLoading = false;
    }
    
    fetchAdmins();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // Defensive alias lookup helper
  static String _getValue(Map<String, dynamic> map, List<String> keys) {
    for (var key in keys) {
      if (map.containsKey(key) && map[key] != null) {
        final val = map[key].toString().trim();
        if (val.isNotEmpty && val.toLowerCase() != 'null') {
          return val;
        }
      }
    }
    return "N/A";
  }

  // Domain field parsers
  static String getFullName(Map<String, dynamic> admin) => _getValue(admin, ['full_name', 'fullName', 'name']);
  static String getAdminId(Map<String, dynamic> admin) => _getValue(admin, ['id', 'admin_id', 'adminId']);
  static String getEmail(Map<String, dynamic> admin) => _getValue(admin, ['primary_email', 'email', 'email_id']);
  static String getSecondaryEmail(Map<String, dynamic> admin) => _getValue(admin, ['secondary_email', 'secondaryEmail']);
  static String getPhone(Map<String, dynamic> admin) => _getValue(admin, ['primary_phone', 'phone', 'phone_number']);
  static String getSecondaryPhone(Map<String, dynamic> admin) => _getValue(admin, ['secondary_phone', 'secondaryPhone']);
  static String getPanelName(Map<String, dynamic> admin) => _getValue(admin, ['panel_name', 'panelName']);
  static String getPanelLink(Map<String, dynamic> admin) => _getValue(admin, ['panel_link', 'panelLink', 'url']);
  static String getAadharNumber(Map<String, dynamic> admin) => _getValue(admin, ['aadhar_number', 'aadharNumber', 'aadhar_card']);
  static String getPanNumber(Map<String, dynamic> admin) => _getValue(admin, ['pan_number', 'panNumber', 'pan_card']);
  static String getAddress(Map<String, dynamic> admin) => _getValue(admin, ['address', 'full_address']);
  static String getAadharImage(Map<String, dynamic> admin) => _getValue(admin, ['aadhar_image', 'aadharImage', 'aadhar_card_image', 'aadhar_image_url']);
  static String getPanImage(Map<String, dynamic> admin) => _getValue(admin, ['pan_image', 'panImage', 'pan_card_image', 'pan_image_url']);
  static String getAddressProofImage(Map<String, dynamic> admin) => _getValue(admin, ['address_proof', 'addressProof', 'address_proof_image', 'address_proof_image_url']);

  Future<void> fetchAdmins() async {
    try {
      final hasCache = admins.isNotEmpty;
      if (!hasCache) {
        setState(() {
          isLoading = true;
          hasError = false;
        });
      }

      final Map<String, String> headers = {
        "Accept": "application/json",
      };
      if (widget.token != null && widget.token!.isNotEmpty) {
        headers["Authorization"] = "Bearer ${widget.token}";
      }

      final response = await http.get(
        Uri.parse("https://superadmin.srivagroups.in/api/admins/list"),
        headers: headers,
      ).timeout(const Duration(seconds: 35));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        List<dynamic> adminList = [];
        if (data is Map && data.containsKey("data") && data["data"] is List) {
          adminList = data["data"];
        } else if (data is List) {
          adminList = data;
        }

        // Only rebuild if data actually changed or if we had no cache
        final changed = CacheManager.hasDataChanged(admins, adminList);
        if (changed || !hasCache) {
          CacheManager.set('admins_list', adminList);
          if (mounted) {
            setState(() {
              admins = adminList;
              filteredAdmins = adminList;
              isLoading = false;
              hasError = false;
            });
          }
        } else {
          if (isLoading && mounted) {
            setState(() {
              isLoading = false;
            });
          }
        }
      } else {
        throw Exception("Server returned status code: ${response.statusCode}");
      }
    } catch (e) {
      if (admins.isEmpty && mounted) {
        setState(() {
          isLoading = false;
          hasError = true;
          errorMessage = e.toString();
        });
      } else if (mounted) {
        setState(() {
          isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to sync administrators: $e"),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void searchAdmins(String value) {
    final query = value.toLowerCase().trim();
    if (query.isEmpty) {
      setState(() {
        filteredAdmins = admins;
      });
      return;
    }

    final results = admins.where((admin) {
      if (admin is! Map<String, dynamic>) return false;
      
      final name = getFullName(admin).toLowerCase();
      final email = getEmail(admin).toLowerCase();
      final phone = getPhone(admin).toLowerCase();
      final panel = getPanelName(admin).toLowerCase();

      return name.contains(query) ||
          email.contains(query) ||
          phone.contains(query) ||
          panel.contains(query);
    }).toList();

    setState(() {
      filteredAdmins = results;
    });
  }

  String getInitial(String name) {
    if (name.isEmpty || name == "N/A") return "?";
    return name[0].toUpperCase();
  }

  Widget buildAdminCard(Map<String, dynamic> admin) {
    final fullName = getFullName(admin);
    final adminId = getAdminId(admin);
    final email = getEmail(admin);
    final phone = getPhone(admin);
    final panelName = getPanelName(admin);
    final panelLink = getPanelLink(admin);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            debugPrint("--- ADMIN CARD CLICKED ---");
            debugPrint("Clicked Admin ID: $adminId");
            debugPrint("Selected Admin Object: $admin");
            debugPrint("Navigation Event: Routing to AdminDetailsPage");
            
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AdminDetailsPage(admin: admin),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 52,
                      width: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        getInitial(fullName),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fullName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "ID: #$adminId",
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xffF7F8FA),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              panelName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            panelLink,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.blue,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            email,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            phone,
                            style: TextStyle(
                              color: Colors.grey.shade700,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.grey.shade400,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget buildSkeletonLoader() {
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: 4,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xffEFEFEF)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 16,
                      width: 140,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 12,
                      width: 70,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 24,
                      width: 100,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 12,
                      width: 190,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget buildBody() {
    if (isLoading) {
      return buildSkeletonLoader();
    }

    if (hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline_rounded, color: Colors.red, size: 48),
              const SizedBox(height: 12),
              const Text(
                "Failed to load administrators",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                errorMessage,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: fetchAdmins,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.black),
                child: const Text("Retry", style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }

    if (filteredAdmins.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.folder_open_outlined, size: 48, color: Colors.grey),
            SizedBox(height: 12),
            Text(
              "No administrators found",
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: Colors.black,
      onRefresh: fetchAdmins,
      child: ListView.builder(
        padding: const EdgeInsets.all(14),
        physics: const AlwaysScrollableScrollPhysics(),
        cacheExtent: 1200.0,
        addAutomaticKeepAlives: true,
        addRepaintBoundaries: true,
        itemCount: filteredAdmins.length,
        itemBuilder: (context, index) {
          final dynamic item = filteredAdmins[index];
          if (item is Map<String, dynamic>) {
            return buildAdminCard(item);
          }
          return const SizedBox.shrink();
        },
      ),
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
          "Admin List",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: TextField(
              controller: searchController,
              onChanged: searchAdmins,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: "Search by name, email or panel...",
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
          ),
          const SizedBox(height: 4),
          Expanded(
            child: buildBody(),
          ),
        ],
      ),
    );
  }
}

// PREMIUM ADMIN DETAILS PAGE
class AdminDetailsPage extends StatelessWidget {
  final Map<String, dynamic> admin;
  const AdminDetailsPage({super.key, required this.admin});

  Widget _buildNetworkImage(String path, {double? width, double? height, BoxFit fit = BoxFit.cover}) {
    if (path == "N/A" || path.isEmpty) {
      return Container(
        width: width,
        height: height,
        color: const Color(0xffF7F8FA),
        child: Icon(Icons.image_not_supported_outlined, color: Colors.grey.shade400, size: 28),
      );
    }

    String fullUrl = path;
    if (!path.startsWith('http://') && !path.startsWith('https://')) {
      fullUrl = "https://superadmin.srivagroups.in/" + path.replaceAll(RegExp(r'^\/+'), '');
    }

    return Image.network(
      fullUrl,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          width: width,
          height: height,
          color: const Color(0xffF7F8FA),
          child: Icon(Icons.broken_image_outlined, color: Colors.grey.shade400, size: 28),
        );
      },
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          width: width,
          height: height,
          color: const Color(0xffF7F8FA),
          alignment: Alignment.center,
          child: const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black26),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.grey.shade600),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fullName = _AdminListPageState.getFullName(admin);
    final adminId = _AdminListPageState.getAdminId(admin);
    final email = _AdminListPageState.getEmail(admin);
    final secondaryEmail = _AdminListPageState.getSecondaryEmail(admin);
    final phone = _AdminListPageState.getPhone(admin);
    final secondaryPhone = _AdminListPageState.getSecondaryPhone(admin);
    final panelName = _AdminListPageState.getPanelName(admin);
    final panelLink = _AdminListPageState.getPanelLink(admin);
    final aadharNumber = _AdminListPageState.getAadharNumber(admin);
    final panNumber = _AdminListPageState.getPanNumber(admin);
    final address = _AdminListPageState.getAddress(admin);

    final aadharImage = _AdminListPageState.getAadharImage(admin);
    final panImage = _AdminListPageState.getPanImage(admin);
    final addressProofImage = _AdminListPageState.getAddressProofImage(admin);

    debugPrint("Details Page Initialized for Admin: $fullName (ID: $adminId)");

    return Scaffold(
      backgroundColor: const Color(0xffF5F6FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          "Admin Details",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // Dark Header Accent
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
              decoration: const BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: Colors.white24,
                    child: Text(
                      fullName.isNotEmpty ? fullName[0].toUpperCase() : "?",
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    fullName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      "ID: #$adminId",
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  // 1. Panel Details
                  _buildSectionCard("Panel Configuration", [
                    _buildDetailRow(Icons.dashboard_outlined, "Panel Name", panelName),
                    _buildDetailRow(Icons.link_outlined, "Panel Link", panelLink),
                  ]),

                  // 2. Contact Details
                  _buildSectionCard("Contact Information", [
                    _buildDetailRow(Icons.phone_outlined, "Primary Phone Number", phone),
                    _buildDetailRow(Icons.phone_outlined, "Secondary Phone Number", secondaryPhone),
                    _buildDetailRow(Icons.email_outlined, "Primary Email ID", email),
                    _buildDetailRow(Icons.email_outlined, "Secondary Email ID", secondaryEmail),
                  ]),

                  // 3. Identity Details
                  _buildSectionCard("Identity & Address", [
                    _buildDetailRow(Icons.badge_outlined, "Aadhaar Card Number", aadharNumber),
                    _buildDetailRow(Icons.credit_card_outlined, "PAN Card Number", panNumber),
                    _buildDetailRow(Icons.home_outlined, "Full Address", address),
                  ]),

                  // 4. Uploaded Documents Section
                  _buildSectionCard("Uploaded Documents", [
                    const Text(
                      "Aadhaar Card Image",
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black54),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: _buildNetworkImage(aadharImage, width: double.infinity, height: 180),
                    ),
                    const SizedBox(height: 16),
                    
                    const Text(
                      "PAN Card Image",
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black54),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: _buildNetworkImage(panImage, width: double.infinity, height: 180),
                    ),
                    const SizedBox(height: 16),

                    const Text(
                      "Address Proof Image",
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black54),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: _buildNetworkImage(addressProofImage, width: double.infinity, height: 180),
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}