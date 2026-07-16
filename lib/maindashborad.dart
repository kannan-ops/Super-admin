import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:http/http.dart' as http;
import 'package:superadmin/Admin/admin%20list.dart';
import 'Admin/add admin.dart';
import 'Admin/admin assign.dart';
import 's_admin/add s_admin.dart';
import 's_admin/s_admin list.dart';
import 's_admin/s_admin assign.dart';
import 'manage admin/add manage admin.dart';
import 'manage admin/manage admin list.dart';
import 'manage admin/assign privileges.dart';
import 'panel admin/add panel admin.dart';
import 'panel admin/panel admin list.dart';
import 'panel admin/assign privileges.dart';
import 'utils/cache_manager.dart';
import 'login.dart';
import 'utils/session_manager.dart';

class MainDashboardPage extends StatefulWidget {
  final String token;
  const MainDashboardPage({super.key, required this.token});

  @override
  State<MainDashboardPage> createState() => _MainDashboardPageState();
}

class _MainDashboardPageState extends State<MainDashboardPage> {
  bool isLoading = true;
  bool isNotificationOpen = false;
  late final ScrollController _scrollController;
  bool _isBottomCardVisible = true;

  Map<String, dynamic> stats = {
    "admin": 0,
    "s_admin": 0,
    "domain": 0,
    "server": 0,
  };

  List notifications = [];

  // ADD YOUR LOGIN TOKEN HERE
  late String token;

  @override
  void initState() {
    super.initState();
    token = widget.token;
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
    
    // Load cached dashboard data if available
    final cachedStats = CacheManager.get('dashboard_stats');
    final cachedNotifications = CacheManager.get('dashboard_notifications');
    if (cachedStats != null || cachedNotifications != null) {
      if (cachedStats != null) {
        stats = Map<String, dynamic>.from(cachedStats);
      }
      if (cachedNotifications != null) {
        notifications = List<dynamic>.from(cachedNotifications);
      }
      isLoading = false;
    }
    
    fetchDashboardData();
  }

  Future<void> fetchDashboardData() async {
    final hasCache = stats.values.any((val) => val != 0) || notifications.isNotEmpty;
    if (!hasCache) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final headers = {
        "Authorization": "Bearer $token",
        "Accept": "application/json",
      };

      // Concurrent execution of stats and notifications API calls
      final results = await Future.wait([
        http.get(
          Uri.parse("https://superadmin.srivagroups.in/api/dashboard/stats"),
          headers: headers,
        ).timeout(const Duration(seconds: 35)),
        http.get(
          Uri.parse("https://superadmin.srivagroups.in/api/notifications?limit=5"),
          headers: headers,
        ).timeout(const Duration(seconds: 35)),
      ]);

      final statsResponse = results[0];
      final notificationResponse = results[1];

      Map<String, dynamic>? newStats;
      List<dynamic>? newNotifications;

      // DASHBOARD STATS
      if (statsResponse.statusCode == 200) {
        final statsData = jsonDecode(statsResponse.body);
        newStats = {
          "admin": statsData["adminCount"] ?? 0,
          "s_admin": statsData["sAdminCount"] ?? 0,
          "domain": statsData["domainCount"] ?? 0,
          "server": statsData["serverCount"] ?? 0,
        };
      }

      // NOTIFICATIONS
      if (notificationResponse.statusCode == 200) {
        final notificationData = jsonDecode(notificationResponse.body);
        if (notificationData is List) {
          newNotifications = notificationData;
        } else if (notificationData["data"] != null) {
          newNotifications = notificationData["data"];
        } else {
          newNotifications = [];
        }
      }

      final statsChanged = CacheManager.hasDataChanged(stats, newStats);
      final notificationsChanged = CacheManager.hasDataChanged(notifications, newNotifications);

      if (statsChanged || notificationsChanged || !hasCache) {
        if (newStats != null) {
          stats = newStats;
          CacheManager.set('dashboard_stats', newStats);
        }
        if (newNotifications != null) {
          notifications = newNotifications;
          CacheManager.set('dashboard_notifications', newNotifications);
        }
        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }
      } else {
        if (isLoading && mounted) {
          setState(() {
            isLoading = false;
          });
        }
      }
    } catch (e) {
      debugPrint("Dashboard data fetch failed: $e");
      if (mounted) {
        setState(() {
          isLoading = false;
        });
        if (!hasCache) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Failed to fetch dashboard data: $e"),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Widget dashboardCard({
    required String title,
    required dynamic value,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 24,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "$value",
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget notificationPopup() {
    return Positioned(
      top: 65,
      right: 16,
      child: Material(
        elevation: 15,
        shadowColor: Colors.black26,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 300,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Notifications",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      setState(() {
                        isNotificationOpen = false;
                      });
                    },
                    icon: const Icon(Icons.close, size: 20),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const Divider(height: 16),
              notifications.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text("No notifications"),
                      ),
                    )
                  : Column(
                      children: notifications.take(3).map((item) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 14,
                                backgroundColor: Colors.deepPurple.shade50,
                                child: const Icon(
                                  Icons.notifications_active,
                                  color: Colors.deepPurple,
                                  size: 14,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  item["message"]?.toString() ?? "New Update",
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpansionTile({
    required IconData icon,
    required String title,
    required List<String> children,
  }) {
    return ExpansionTile(
      leading: Icon(icon, color: Colors.grey.shade700),
      title: Text(
        title,
        style: TextStyle(
          color: Colors.grey.shade800,
          fontWeight: FontWeight.w500,
        ),
      ),
      iconColor: Colors.grey.shade700,
      collapsedIconColor: Colors.grey.shade700,
      childrenPadding: const EdgeInsets.only(left: 20),
      shape: const RoundedRectangleBorder(side: BorderSide.none),
      children: children.map((item) => ListTile(
        leading: Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            color: Colors.grey.shade400,
            shape: BoxShape.circle,
          ),
        ),
        title: Text(
          item,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 14,
          ),
        ),
        onTap: () {

          Navigator.pop(context);

          if (item == "Add Admin") {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AddAdminPage(token: token),
              ),
            );
          } else if (item == "Admin List") {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AdminListPage(token: token),
              ),
            );
          } else if (item == "Admin Assign") {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AdminAssignPage(token: token),
              ),
            );
          } else if (item == "Add S_admin") {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AddSAdminPage(token: token),
              ),
            );
          } else if (item == "S_admin List") {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => SAdminListPage(token: token),
              ),
            );
          } else if (item == "S_admin Assign") {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => SAdminAssignPage(token: token),
              ),
            );
          } else if (item == "Add Manage Admin") {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AddManageAdminPage(token: token),
              ),
            );
          } else if (item == "Manage Admin List") {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ManageAdminListPage(token: token),
              ),
            );
          } else if (item == "Manage Assign Privileges") {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ManageAdminAssignPrivilegesPage(token: token),
              ),
            );
          } else if (item == "Add Panel Admin") {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AddPanelAdminPage(token: token),
              ),
            );
          } else if (item == "Panel Admin List") {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PanelAdminListPage(token: token),
              ),
            );
          } else if (item == "Panel Assign Privileges") {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PanelAdminAssignPrivilegesPage(token: token),
              ),
            );
          }

        },
      )).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xffF7F9FC),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // Custom Premium Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 60, 24, 20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.layers,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 15),
                  const Text(
                    "SuperAdmin",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_ios_new, size: 16),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // Dashboard Item (Selected)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                leading: const Icon(Icons.grid_view_rounded, color: Colors.white),
                title: const Text(
                  "Dashboard",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                tileColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                onTap: () => Navigator.pop(context),
              ),
            ),

            // Expandable Menus
            _buildExpansionTile(
              icon: Icons.people_outline_rounded,
              title: "Admin",
              children: ["Add Admin", "Admin List", "Admin Assign"],
            ),

            _buildExpansionTile(
              icon: Icons.verified_user_outlined,
              title: "S_admin",
              children: ["Add S_admin", "S_admin List", "S_admin Assign"],
            ),

            _buildExpansionTile(
              icon: Icons.group_outlined,
              title: "Manage Admin",
              children: ["Add Manage Admin", "Manage Admin List", "Manage Assign Privileges"],
            ),

            _buildExpansionTile(
              icon: Icons.person_add_alt_1_outlined,
              title: "Panel Admin",
              children: ["Add Panel Admin", "Panel Admin List", "Panel Assign Privileges"],
            ),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Divider(),
            ),

            ListTile(
              leading: const Icon(Icons.logout_rounded, color: Colors.red),
              title: const Text(
                "Logout",
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w500,
                ),
              ),
              onTap: () async {
                await SessionManager.clearSession();
                if (context.mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginPage()),
                    (route) => false,
                  );
                }
              },
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // Compact Header
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 1,
                        offset: Offset(0, 1),
                      )
                    ],
                  ),
                  child: Row(
                    children: [
                      Builder(
                        builder: (context) => IconButton(
                          onPressed: () => Scaffold.of(context).openDrawer(),
                          icon: const Icon(Icons.menu_rounded),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Expanded(
                        child: Text(
                          "Dashboard",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      // Notification Icon
                      Stack(
                        children: [
                          IconButton(
                            onPressed: () {
                              setState(() {
                                isNotificationOpen = !isNotificationOpen;
                              });
                            },
                            icon: const Icon(Icons.notifications_none_rounded, size: 24),
                          ),
                          if (notifications.isNotEmpty)
                            Positioned(
                              right: 8,
                              top: 8,
                              child: Container(
                                height: 16,
                                width: 16,
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    "${notifications.length}",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 4),
                      // Compact Profile Card
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircleAvatar(
                              radius: 14,
                              backgroundColor: Colors.black,
                              child: Text(
                                "SA",
                                style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ),
                            if (screenWidth > 380) ...[
                              const SizedBox(width: 8),
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    "Super Admin",
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    "Admin",
                                    style: TextStyle(fontSize: 9, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Main Content
                Expanded(
                  child: isLoading
                      ? const Center(child: CircularProgressIndicator(color: Colors.black))
                      : SingleChildScrollView(
                          controller: _scrollController,
                          padding: const EdgeInsets.only(left: 16, right: 16, top: 10, bottom: 100),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Overview Stats",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 12),
                              GridView.count(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                crossAxisCount: screenWidth < 600 ? 2 : (screenWidth < 900 ? 3 : 4),
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 1.1,
                                children: [
                                  dashboardCard(
                                    title: "ADMIN",
                                    value: stats["admin"],
                                    icon: Icons.people_rounded,
                                    iconColor: Colors.indigo,
                                    bgColor: Colors.indigo.shade50,
                                  ),
                                  dashboardCard(
                                    title: "S_ADMIN",
                                    value: stats["s_admin"],
                                    icon: Icons.security_rounded,
                                    iconColor: Colors.orange,
                                    bgColor: Colors.orange.shade50,
                                  ),
                                  dashboardCard(
                                    title: "DOMAIN",
                                    value: stats["domain"],
                                    icon: Icons.language_rounded,
                                    iconColor: Colors.green,
                                    bgColor: Colors.green.shade50,
                                  ),
                                  dashboardCard(
                                    title: "SERVER",
                                    value: stats["server"],
                                    icon: Icons.dns_rounded,
                                    iconColor: Colors.red,
                                    bgColor: Colors.red.shade50,
                                  ),
                                ],
                              ),
                              
                              const SizedBox(height: 20),
                              
                              // Placeholder for other sections
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.black,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Quick Actions",
                                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      "Manage your infrastructure from anywhere.",
                                      style: TextStyle(color: Colors.white70, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              left: 16,
              right: 16,
              bottom: _isBottomCardVisible ? 16 : -120,
              child: Container(
                padding: const EdgeInsets.all(16),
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
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Colors.white24,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.flash_on_rounded, color: Colors.amber, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            "Quick Infrastructure Actions",
                            style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "Tap menu to configure s-admins & panels",
                            style: TextStyle(color: Colors.white70, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 14),
                  ],
                ),
              ),
            ),
            if (isNotificationOpen) notificationPopup(),
          ],
        ),
      ),
    );
  }
}