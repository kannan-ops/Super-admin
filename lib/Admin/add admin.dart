import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../utils/cache_manager.dart';

class AddAdminPage extends StatefulWidget {
  final String? token;
  const AddAdminPage({super.key, this.token});

  @override
  State<AddAdminPage> createState() => _AddAdminPageState();
}

class _AddAdminPageState extends State<AddAdminPage> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers for text fields
  final _fullNameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _primaryEmailController = TextEditingController();
  final _secondaryEmailController = TextEditingController();
  final _primaryPhoneController = TextEditingController();
  final _secondaryPhoneController = TextEditingController();
  final _aadharNumberController = TextEditingController();
  final _panNumberController = TextEditingController();
  final _addressController = TextEditingController();

  // Dropdown data loaded from API
  List<dynamic> _domains = [];

  // Panel Selection States
  String? _selectedPanelId;
  String? _selectedPanelLinkId;
  String? _selectedPanelName;
  String? _selectedPanelLink;
  String? _selectedAppId;
  
  bool _isLoadingDomains = true;
  bool _isSubmitting = false;
  bool _obscurePassword = true;

  // Local picked image files
  XFile? _aadharImage;
  XFile? _panImage;
  XFile? _addressProofImage;

  // Uploaded server relative paths
  String? _aadharServerPath;
  String? _panServerPath;
  String? _addressProofServerPath;

  // File uploading loader states
  bool _isUploadingAadhar = false;
  bool _isUploadingPan = false;
  bool _isUploadingAddress = false;
  
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    
    // Check if domains list is already cached
    final cached = CacheManager.get('domains_list');
    if (cached != null && cached is List) {
      _domains = cached;
      _isLoadingDomains = false;
    }
    
    fetchDomains();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _passwordController.dispose();
    _primaryEmailController.dispose();
    _secondaryEmailController.dispose();
    _primaryPhoneController.dispose();
    _secondaryPhoneController.dispose();
    _aadharNumberController.dispose();
    _panNumberController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> fetchDomains() async {
    try {
       final hasCache = _domains.isNotEmpty;
      if (!hasCache) {
        setState(() {
          _isLoadingDomains = true;
        });
      }

      final response = await http
          .get(Uri.parse('https://domain.jobes24x7.com/api/domains/all'))
          .timeout(const Duration(seconds: 35));
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> root = jsonDecode(response.body);
        
        if (root.containsKey('data') && root['data'] is Map) {
          final Map<String, dynamic> dataNode = root['data'];
          if (dataNode.containsKey('data') && dataNode['data'] is List) {
            final List<dynamic> list = dataNode['data'];
            
            final changed = CacheManager.hasDataChanged(_domains, list);
            if (changed || !hasCache) {
              CacheManager.set('domains_list', list);
              if (mounted) {
                setState(() {
                  _domains = list;
                  _isLoadingDomains = false;
                });
              }
            } else {
              if (_isLoadingDomains && mounted) {
                setState(() {
                  _isLoadingDomains = false;
                });
              }
            }
            return;
          }
        }
        throw Exception("Invalid domain array structure returned by API.");
      } else {
        throw Exception('Failed to load domains. HTTP Status: ${response.statusCode}');
      }
    } catch (e) {
      if (_domains.isEmpty && mounted) {
        setState(() {
          _isLoadingDomains = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching domains: $e'), backgroundColor: Colors.red),
        );
      } else if (mounted) {
        setState(() {
          _isLoadingDomains = false;
        });
      }
    }
  }

  // Dual key automated fallback upload process
  Future<String?> _uploadFile(String localPath) async {
    String? result = await _performUpload(localPath, 'file');
    if (result != null) return result;

    debugPrint("Upload with field key 'file' failed/returned null, retrying with key 'image'...");
    return await _performUpload(localPath, 'image');
  }

  Future<String?> _performUpload(String localPath, String fieldKey) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('https://superadmin.srivagroups.in/api/upload'),
      );
      
      request.headers.addAll({
        'Authorization': 'Bearer ${widget.token}',
        'Accept': 'application/json',
      });
      
      request.files.add(await http.MultipartFile.fromPath(fieldKey, localPath));

      debugPrint("API Request Start: Uploading image to https://superadmin.srivagroups.in/api/upload with field key '$fieldKey'...");
      var response = await request.send().timeout(const Duration(seconds: 60));
      var responseBody = await response.stream.bytesToString().timeout(const Duration(seconds: 60));

      debugPrint("Upload API Response: Status Code = ${response.statusCode}, Body = $responseBody");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(responseBody);
        String? serverPath;
        if (data is Map) {
          serverPath = data['url'] ?? data['path'] ?? data['filePath'] ?? data['file'] ?? data['filename'] ?? data['data'];
        } else if (data is String) {
          serverPath = data;
        }

        if (serverPath != null) {
          debugPrint("Uploaded image successfully. Server Path: $serverPath");
          return serverPath.toString();
        }
      }
    } catch (e, stacktrace) {
      debugPrint("Exception: Upload failure with key '$fieldKey': $e");
      debugPrint("Stacktrace: $stacktrace");
    }
    return null;
  }

  Future<void> _pickImage(String type) async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image == null) return;

      debugPrint("Local file selected ($type): ${image.path}");

      setState(() {
        if (type == 'aadhar') {
          _aadharImage = image;
          _isUploadingAadhar = true;
        }
        if (type == 'pan') {
          _panImage = image;
          _isUploadingPan = true;
        }
        if (type == 'address') {
          _addressProofImage = image;
          _isUploadingAddress = true;
        }
      });

      // Background Upload immediately
      final String? serverPath = await _uploadFile(image.path);

      if (mounted) {
        setState(() {
          if (type == 'aadhar') {
            _aadharServerPath = serverPath;
            _isUploadingAadhar = false;
          }
          if (type == 'pan') {
            _panServerPath = serverPath;
            _isUploadingPan = false;
          }
          if (type == 'address') {
            _addressProofImage = image; // Keep address local sync
            _addressProofServerPath = serverPath;
            _isUploadingAddress = false;
          }
        });

        if (serverPath == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to upload image to server. Please try again.'), backgroundColor: Colors.red),
          );
        } else {
          debugPrint("Image uploaded & path saved in state ($type): $serverPath");
        }
      }
    } catch (e, stacktrace) {
      debugPrint("Exception: Image picking flow error ($type): $e");
      debugPrint("Stacktrace: $stacktrace");
      if (mounted) {
        setState(() {
          _isUploadingAadhar = false;
          _isUploadingPan = false;
          _isUploadingAddress = false;
        });
      }
    }
  }

  void _removeImage(String type) {
    debugPrint("Image cleared ($type)");
    if (mounted) {
      setState(() {
        if (type == 'aadhar') {
          _aadharImage = null;
          _aadharServerPath = null;
        }
        if (type == 'pan') {
          _panImage = null;
          _panServerPath = null;
        }
        if (type == 'address') {
          _addressProofImage = null;
          _addressProofServerPath = null;
        }
      });
    }
  }

  Future<void> submitAdmin() async {
    debugPrint("Submit Button Clicked: Starting form field validations...");
    FocusScope.of(context).unfocus();

    // Manual explicit fields validation for transparent logging
    final String fullName = _fullNameController.text.trim();
    final String password = _passwordController.text.trim();
    final String primaryEmail = _primaryEmailController.text.trim();
    final String primaryPhone = _primaryPhoneController.text.trim();
    final String aadharNumber = _aadharNumberController.text.trim();
    final String panNumber = _panNumberController.text.trim();
    final String address = _addressController.text.trim();

    String? validationMsg;

    if (fullName.isEmpty) {
      validationMsg = "Full Name is required";
      debugPrint("Form Validation Failed: '$validationMsg'");
    } else if (password.isEmpty) {
      validationMsg = "Login Password is required";
      debugPrint("Form Validation Failed: '$validationMsg'");
    } else if (primaryEmail.isEmpty) {
      validationMsg = "Primary Email ID is required";
      debugPrint("Form Validation Failed: '$validationMsg'");
    } else if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(primaryEmail)) {
      validationMsg = "Invalid Primary Email ID format";
      debugPrint("Form Validation Failed: '$validationMsg'");
    } else if (_selectedPanelId == null) {
      validationMsg = "Panel Configuration (Panel Name) is required";
      debugPrint("Form Validation Failed: '$validationMsg'");
    } else if (primaryPhone.isEmpty) {
      validationMsg = "Primary Phone Number is required";
      debugPrint("Form Validation Failed: '$validationMsg'");
    } else if (aadharNumber.isEmpty) {
      validationMsg = "Aadhaar Card Number is required";
      debugPrint("Form Validation Failed: '$validationMsg'");
    } else if (!RegExp(r'^\d{12}$').hasMatch(aadharNumber)) {
      validationMsg = "Aadhaar Card Number must be exactly 12 digits";
      debugPrint("Form Validation Failed: '$validationMsg'");
    } else if (panNumber.isEmpty) {
      validationMsg = "PAN Card Number is required";
      debugPrint("Form Validation Failed: '$validationMsg'");
    } else if (!RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]{1}$').hasMatch(panNumber.toUpperCase())) {
      validationMsg = "Invalid PAN Card Number format (e.g. ABCDE1234F)";
      debugPrint("Form Validation Failed: '$validationMsg'");
    } else if (address.isEmpty) {
      validationMsg = "Full Address is required";
      debugPrint("Form Validation Failed: '$validationMsg'");
    }

    if (validationMsg != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(validationMsg), backgroundColor: Colors.red),
      );
      return;
    }

    // Server-side uploaded image presence validations
    if (_aadharServerPath == null) {
      debugPrint("Validation Failed: Aadhaar Image has not been successfully uploaded to server.");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select and upload Aadhaar Card image first'), backgroundColor: Colors.red),
      );
      return;
    }

    if (_panServerPath == null) {
      debugPrint("Validation Failed: PAN Image has not been successfully uploaded to server.");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select and upload PAN Card image first'), backgroundColor: Colors.red),
      );
      return;
    }

    if (_addressProofServerPath == null) {
      debugPrint("Validation Failed: Address Proof Image has not been successfully uploaded to server.");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select and upload Address Proof image first'), backgroundColor: Colors.red),
      );
      return;
    }

    if (mounted) {
      setState(() => _isSubmitting = true);
    }

    try {
      debugPrint("API Request Start: Submitting new administrator...");
      debugPrint("API URL: https://superadmin.srivagroups.in/api/admins/add");

      final Map<String, dynamic> payload = {
        "fullName": fullName,
        "primaryEmail": primaryEmail,
        "secondaryEmail": _secondaryEmailController.text.trim(),
        "primaryPhone": primaryPhone,
        "secondaryPhone": _secondaryPhoneController.text.trim(),
        "password": password,
        "panelName": _selectedPanelName ?? "",
        "panelLink": _selectedPanelLink ?? "",
        "appId": _selectedAppId ?? "",
        "aadharNumber": aadharNumber,
        "panNumber": panNumber.toUpperCase(),
        "address": address,
        "aadharImage": _aadharServerPath,
        "panImage": _panServerPath,
        "addressProofImage": _addressProofServerPath,
      };

      debugPrint("--- FINAL ADMIN JSON PAYLOAD ---");
      debugPrint(jsonEncode(payload));

      final response = await http.post(
        Uri.parse('https://superadmin.srivagroups.in/api/admins/add'),
        headers: {
          'Authorization': 'Bearer ${widget.token}',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 35));

      debugPrint("--- ADD ADMIN API RESPONSE ---");
      debugPrint("Status Code: ${response.statusCode}");
      debugPrint("Body: ${response.body}");

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        debugPrint("API Success: Administrator added successfully.");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Administrator added successfully!'), backgroundColor: Colors.green),
          );
          Navigator.pop(context);
        }
      } else {
        final backendErrorMsg = (data is Map ? data['message'] : null) ?? 'Failed to add administrator';
        throw Exception(backendErrorMsg);
      }
    } on SocketException catch (e, stacktrace) {
      debugPrint("API Failure: SocketException: $e");
      debugPrint("Stacktrace: $stacktrace");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Network error: Server is unreachable. Please check your connection.'), backgroundColor: Colors.red),
        );
      }
    } on http.ClientException catch (e, stacktrace) {
      debugPrint("API Failure: ClientException: $e");
      debugPrint("Stacktrace: $stacktrace");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Connection failed: $e'), backgroundColor: Colors.red),
        );
      }
    } on FormatException catch (e, stacktrace) {
      debugPrint("API Failure: FormatException: $e");
      debugPrint("Stacktrace: $stacktrace");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid response format from server.'), backgroundColor: Colors.red),
        );
      }
    } catch (e, stacktrace) {
      debugPrint("API Failure: Exception: $e");
      debugPrint("Stacktrace: $stacktrace");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F6FA),
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: const Text('Add Administrator', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: _isLoadingDomains 
        ? const Center(child: CircularProgressIndicator(color: Colors.black))
        : SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  // 1. Personal Information Section
                  _buildSectionCard(
                    title: 'Personal Information',
                    children: [
                      _buildTextField(
                        controller: _fullNameController, 
                        label: 'Full Name', 
                        icon: Icons.person_outline, 
                      ),
                      _buildTextField(
                        controller: _passwordController, 
                        label: 'Login Password', 
                        icon: Icons.lock_outline, 
                        isPassword: true, 
                        obscureText: _obscurePassword,
                        onTogglePassword: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                      _buildTextField(
                        controller: _primaryEmailController, 
                        label: 'Primary Email ID', 
                        icon: Icons.email_outlined, 
                        keyboardType: TextInputType.emailAddress,
                      ),
                      _buildTextField(
                        controller: _secondaryEmailController, 
                        label: 'Secondary Email ID (Optional)', 
                        icon: Icons.email_outlined, 
                        keyboardType: TextInputType.emailAddress,
                      ),
                    ],
                  ),

                  // 2. Panel Configuration Section
                  _buildSectionCard(
                    title: 'Panel Configuration',
                    children: [
                      _buildDropdown(
                        label: 'Panel Name',
                        value: _selectedPanelId,
                        icon: Icons.dashboard_outlined,
                        items: _domains.map<DropdownMenuItem<String>>((d) {
                          String name = (d['panel_name'] != null && d['panel_name'].toString().isNotEmpty)
                            ? d['panel_name']
                            : d['domain_name'] ?? "";

                          final String displayName = "$name (${d['extension'] ?? ''})";
                          final String uniqueVal = d['id'].toString();
                          return DropdownMenuItem<String>(
                            value: uniqueVal,
                            child: Text(displayName, overflow: TextOverflow.ellipsis, maxLines: 1, style: const TextStyle(fontSize: 14)),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedPanelId = val;

                            Map<String, dynamic>? match;
                            for (var d in _domains) {
                              if (d != null && d is Map && d['id'].toString() == val) {
                                match = d as Map<String, dynamic>;
                                break;
                              }
                            }

                            if (match != null) {
                              _selectedPanelName = (match['panel_name'] != null && match['panel_name'].toString().isNotEmpty) 
                                ? match['panel_name'] 
                                : match['domain_name'] ?? "";
                              
                              _selectedAppId = match['app_id']?.toString() ?? match['appId']?.toString() ?? "";
                              if (_selectedAppId == null || _selectedAppId!.isEmpty) {
                                final name = _selectedPanelName!.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
                                _selectedAppId = "${name}_${match['id']}";
                              }

                              if (match['url'] != null && match['url'].toString().isNotEmpty) {
                                _selectedPanelLinkId = match['id'].toString();
                                _selectedPanelLink = match['url'].toString();
                              } else {
                                _selectedPanelLinkId = null;
                                _selectedPanelLink = null;
                              }
                            }
                          });
                        },
                      ),
                      _buildDropdown(
                        label: 'Panel Link',
                        value: _selectedPanelLinkId,
                        icon: Icons.link_outlined,
                        items: _domains.where((d) => d['url'] != null && d['url'].toString().isNotEmpty).map<DropdownMenuItem<String>>((d) {
                          final String uniqueVal = d['id'].toString();
                          return DropdownMenuItem<String>(
                            value: uniqueVal,
                            child: Text(d['url'].toString(), overflow: TextOverflow.ellipsis, maxLines: 1, style: const TextStyle(fontSize: 14)),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedPanelLinkId = val;

                            Map<String, dynamic>? match;
                            for (var d in _domains) {
                              if (d != null && d is Map && d['id'].toString() == val) {
                                match = d as Map<String, dynamic>;
                                break;
                              }
                            }

                            if (match != null) {
                              _selectedPanelLink = match['url']?.toString();
                              _selectedPanelId = match['id'].toString();
                              _selectedPanelName = (match['panel_name'] != null && match['panel_name'].toString().isNotEmpty) 
                                ? match['panel_name'] 
                                : match['domain_name'] ?? "";

                              _selectedAppId = match['app_id']?.toString() ?? match['appId']?.toString() ?? "";
                              if (_selectedAppId == null || _selectedAppId!.isEmpty) {
                                final name = _selectedPanelName!.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
                                _selectedAppId = "${name}_${match['id']}";
                              }
                            }
                          });
                        },
                      ),
                    ],
                  ),

                  // 3. Contact Information Section
                  _buildSectionCard(
                    title: 'Contact Information',
                    children: [
                      _buildTextField(
                        controller: _primaryPhoneController, 
                        label: 'Primary Phone Number', 
                        icon: Icons.phone_outlined, 
                        keyboardType: TextInputType.phone,
                      ),
                      _buildTextField(
                        controller: _secondaryPhoneController, 
                        label: 'Secondary Phone Number (Optional)', 
                        icon: Icons.phone_outlined, 
                        keyboardType: TextInputType.phone,
                      ),
                    ],
                  ),

                  // 4. Identity & Address Section
                  _buildSectionCard(
                    title: 'Identity & Address',
                    children: [
                      _buildTextField(
                        controller: _aadharNumberController, 
                        label: 'Aadhaar Card Number', 
                        icon: Icons.badge_outlined, 
                        keyboardType: TextInputType.number,
                      ),
                      _buildImageUploader(
                        label: 'Aadhaar Image Upload',
                        localImage: _aadharImage,
                        serverPath: _aadharServerPath,
                        isUploading: _isUploadingAadhar,
                        onPick: () => _pickImage('aadhar'),
                        onRemove: () => _removeImage('aadhar'),
                      ),
                      
                      _buildTextField(
                        controller: _panNumberController, 
                        label: 'PAN Card Number', 
                        icon: Icons.credit_card_outlined,
                      ),
                      _buildImageUploader(
                        label: 'PAN Image Upload',
                        localImage: _panImage,
                        serverPath: _panServerPath,
                        isUploading: _isUploadingPan,
                        onPick: () => _pickImage('pan'),
                        onRemove: () => _removeImage('pan'),
                      ),
                      
                      _buildTextField(
                        controller: _addressController, 
                        label: 'Full Address', 
                        icon: Icons.home_outlined, 
                        maxLines: 2,
                      ),
                      _buildImageUploader(
                        label: 'Address Proof Upload',
                        localImage: _addressProofImage,
                        serverPath: _addressProofServerPath,
                        isUploading: _isUploadingAddress,
                        onPick: () => _pickImage('address'),
                        onRemove: () => _removeImage('address'),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 14),
                  
                  // 5. Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : submitAdmin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: _isSubmitting 
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('Add Administrator', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildSectionCard({required String title, required List<Widget> children}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87)),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
    bool obscureText = false,
    VoidCallback? onTogglePassword,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    bool readOnly = false,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        maxLines: maxLines,
        readOnly: readOnly,
        onTap: onTap,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          prefixIcon: Icon(icon, size: 20, color: Colors.grey.shade600),
          suffixIcon: isPassword
              ? IconButton(
                  icon: Icon(obscureText ? Icons.visibility_off : Icons.visibility, color: Colors.grey.shade600, size: 20),
                  onPressed: onTogglePassword,
                )
              : null,
          filled: true,
          fillColor: const Color(0xffF7F8FA),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required IconData icon,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: value,
        isExpanded: true,
        items: items,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14, color: Colors.black87),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          prefixIcon: Icon(icon, size: 20, color: Colors.grey.shade600),
          filled: true,
          fillColor: const Color(0xffF7F8FA),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
      ),
    );
  }

  Widget _buildImageUploader({
    required String label,
    required XFile? localImage,
    required String? serverPath,
    required bool isUploading,
    required VoidCallback onPick,
    required VoidCallback onRemove,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.grey.shade700)),
          const SizedBox(height: 6),
          
          if (isUploading)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black54),
                  ),
                  SizedBox(width: 10),
                  Text(
                    "Uploading image to server...",
                    style: TextStyle(fontSize: 12, color: Colors.black54, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            )
          else if (serverPath != null)
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      "https://superadmin.srivagroups.in$serverPath",
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 44,
                          height: 44,
                          color: Colors.grey.shade100,
                          child: Icon(Icons.broken_image_outlined, color: Colors.grey.shade400, size: 20),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Uploaded Successfully",
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          serverPath,
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: onRemove,
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 22),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            )
          else
            InkWell(
              onTap: onPick,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xffF7F8FA),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.cloud_upload_outlined, size: 18, color: Colors.grey.shade600),
                    const SizedBox(width: 6),
                    Text('Upload $label', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
