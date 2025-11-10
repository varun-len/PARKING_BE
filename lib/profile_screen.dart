import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:parking_user/profile_model.dart';
import 'dart:async';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<Color?> _colorAnimation;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  UserProfile? _userProfile;
  bool _isLoading = true;
  bool _isEditing = false;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadUserProfile();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.2, 0.8, curve: Curves.elasticOut),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.4, 1.0, curve: Curves.easeOut),
      ),
    );

    _colorAnimation = ColorTween(
      begin: Colors.transparent,
      end: Colors.blue.shade100.withOpacity(0.1),
    ).animate(_animationController);

    _animationController.forward();
  }

  Future<void> _loadUserProfile() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        final doc = await _firestore.collection('users').doc(user.uid).get();

        if (doc.exists) {
          setState(() {
            _userProfile = UserProfile.fromFirestore(doc.data()!, user.uid);
          });
        } else {
          // Create initial profile
          _userProfile = UserProfile(
            uid: user.uid,
            email: user.email ?? '',
            displayName: user.displayName,
            phoneNumber: user.phoneNumber,
            photoURL: user.photoURL,
            createdAt: DateTime.now(),
            lastLogin: DateTime.now(),
            bio: 'Welcome to Parking App! 🚗',
            totalParkings: 0,
            completedRentals: 0,
            totalSpent: 0.0,
            totalEarned: 0.0,
          );
          await _saveProfile(_userProfile!);
        }
      }
    } catch (e) {
      print('Error loading profile: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveProfile(UserProfile profile) async {
    try {
      await _firestore
          .collection('users')
          .doc(profile.uid)
          .set(profile.toFirestore());
    } catch (e) {
      print('Error saving profile: $e');
      throw e;
    }
  }

  Future<void> _updateProfile() async {
    if (_userProfile != null) {
      final updatedProfile = UserProfile(
        uid: _userProfile!.uid,
        email: _userProfile!.email,
        displayName:
            _nameController.text.isNotEmpty
                ? _nameController.text
                : _userProfile!.displayName,
        phoneNumber:
            _phoneController.text.isNotEmpty
                ? _phoneController.text
                : _userProfile!.phoneNumber,
        photoURL: _userProfile!.photoURL,
        createdAt: _userProfile!.createdAt,
        lastLogin: _userProfile!.lastLogin,
        bio:
            _bioController.text.isNotEmpty
                ? _bioController.text
                : _userProfile!.bio,
        totalParkings: _userProfile!.totalParkings,
        completedRentals: _userProfile!.completedRentals,
        totalSpent: _userProfile!.totalSpent,
        totalEarned: _userProfile!.totalEarned,
      );

      await _saveProfile(updatedProfile);
      setState(() {
        _userProfile = updatedProfile;
        _isEditing = false;
      });

      // Show success animation
      _showSuccessAnimation();
    }
  }

  void _showSuccessAnimation() {
    _animationController.reset();
    _animationController.forward();
  }

  void _toggleEditMode() {
    if (_isEditing) {
      _nameController.text = _userProfile?.displayName ?? '';
      _bioController.text = _userProfile?.bio ?? '';
      _phoneController.text = _userProfile?.phoneNumber ?? '';
    }
    setState(() {
      _isEditing = !_isEditing;
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _nameController.dispose();
    _bioController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1B3A),
      body: _isLoading ? _buildLoadingScreen() : _buildProfileScreen(),
    );
  }

  Widget _buildLoadingScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade300),
          ),
          const SizedBox(height: 20),
          Text(
            'Loading your profile...',
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileScreen() {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return CustomScrollView(
          slivers: [
            // Header Section with Gradient
            SliverAppBar(
              expandedHeight: 250,
              stretch: true,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.blue.shade800,
                        Colors.purple.shade800,
                        const Color(0xFF0F1B3A),
                      ],
                    ),
                  ),
                  child: _buildHeaderSection(),
                ),
              ),
              backgroundColor: Colors.transparent,
              elevation: 0,
              pinned: true,
              actions: [
                IconButton(
                  icon: Icon(
                    _isEditing ? Icons.close : Icons.edit,
                    color: Colors.white,
                  ),
                  onPressed: _toggleEditMode,
                ),
              ],
            ),

            // Profile Content
            SliverList(
              delegate: SliverChildListDelegate([
                // Stats Cards
                _buildStatsSection(),

                // Personal Info
                _buildPersonalInfoSection(),

                // Preferences
                _buildPreferencesSection(),

                // Action Buttons
                _buildActionButtons(),

                const SizedBox(height: 30),
              ]),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeaderSection() {
    return Stack(
      children: [
        // Animated Background
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _colorAnimation,
            builder: (context, child) {
              return Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.topCenter,
                    radius: 1.5,
                    colors: [
                      _colorAnimation.value ?? Colors.transparent,
                      Colors.transparent,
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Content
        Padding(
          padding: const EdgeInsets.only(top: 80, bottom: 20),
          child: Column(
            children: [
              // Profile Avatar with Animation
              Center(
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Stack(
                    children: [
                      Container(
                        width: 120,
                        height: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.transparent,
                            width: 3,
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.blue.shade400,
                              Colors.purple.shade400,
                            ],
                          ),
                        ),
                        child: ClipOval(
                          child:
                              _userProfile?.photoURL != null
                                  ? Image.network(
                                    _userProfile!.photoURL!,
                                    fit: BoxFit.cover,
                                  )
                                  : Icon(
                                    Icons.person,
                                    size: 50,
                                    color: Colors.white.withOpacity(0.8),
                                  ),
                        ),
                      ),
                      Positioned(
                        bottom: 5,
                        right: 5,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Name and Email with Animation
              FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  children: [
                    Text(
                      _userProfile?.displayName ?? 'User',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _userProfile?.email ?? '',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatsSection() {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Total Parkings',
                  _userProfile?.totalParkings?.toString() ?? '0',
                  Icons.local_parking,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Completed',
                  _userProfile?.completedRentals?.toString() ?? '0',
                  Icons.check_circle,
                  Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Earned',
                  '₹${_userProfile?.totalEarned?.toStringAsFixed(0) ?? '0'}',
                  Icons.arrow_upward,
                  Colors.orange,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A4D7A),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 10,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalInfoSection() {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF1A4D7A),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.person, color: Colors.blue, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Personal Information',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Name Field
              _buildInfoField(
                'Full Name',
                _userProfile?.displayName ?? 'Not set',
                Icons.person_outline,
                _nameController,
                isEditing: _isEditing,
              ),

              const SizedBox(height: 15),

              // Bio Field
              _buildInfoField(
                'Bio',
                _userProfile?.bio ?? 'No bio yet',
                Icons.description,
                _bioController,
                isEditing: _isEditing,
                maxLines: 3,
              ),

              const SizedBox(height: 15),

              // Phone Field
              _buildInfoField(
                'Phone',
                _userProfile?.phoneNumber ?? 'Not set',
                Icons.phone,
                _phoneController,
                isEditing: _isEditing,
              ),

              const SizedBox(height: 15),

              // Email (Read-only)
              _buildReadOnlyField(
                'Email',
                _userProfile?.email ?? '',
                Icons.email,
              ),

              const SizedBox(height: 15),

              // Member Since
              _buildReadOnlyField(
                'Member Since',
                _userProfile?.createdAt != null
                    ? '${_userProfile!.createdAt!.day}/${_userProfile!.createdAt!.month}/${_userProfile!.createdAt!.year}'
                    : 'Recently',
                Icons.calendar_today,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoField(
    String label,
    String value,
    IconData icon,
    TextEditingController controller, {
    bool isEditing = false,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12),
        ),
        const SizedBox(height: 5),
        isEditing
            ? TextFormField(
              controller: controller..text = value,
              maxLines: maxLines,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                prefixIcon: Icon(icon, color: Colors.blue),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.blue.shade400),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.blue.shade400),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.blue.shade400),
                ),
              ),
            )
            : Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(icon, color: Colors.blue, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      value,
                      style: const TextStyle(color: Colors.white),
                      maxLines: maxLines,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }

  Widget _buildReadOnlyField(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12),
        ),
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.blue, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(value, style: const TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPreferencesSection() {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF1A4D7A),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.settings, color: Colors.blue, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Preferences',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              _buildPreferenceSwitch('Push Notifications', true),
              _buildPreferenceSwitch('Email Updates', false),
              _buildPreferenceSwitch('SMS Alerts', true),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreferenceSwitch(String title, bool value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: const TextStyle(color: Colors.white)),
          ),
          Switch(
            value: value,
            onChanged: (newValue) {
              // Handle preference change
            },
            activeColor: Colors.blue,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              if (_isEditing)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _updateProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: const Text(
                      'Save Changes',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

              const SizedBox(height: 15),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    _auth.signOut();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Text('Sign Out'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
