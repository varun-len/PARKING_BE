import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:parking_user/historydetailscreen.dart';
import 'package:parking_user/parking_detail_screen.dart';
import 'package:parking_user/Model/Listed_parking_Model.dart';
import 'package:parking_user/parkingspace_detail_screen.dart';
import 'package:parking_user/profile_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String _userId = '';
  List<Vehicle> _myVehicles = [];
  List<RentedParking> _rentedParkings = [];
  List<ListedParking> _listedParkings = [];
  List<HistoryItem> _history = [];

  bool _isLoading = true;

  // Maharashtra cities list
  final List<String> _maharashtraCities = [
    'Mumbai',
    'Pune',
    'Nagpur',
    'Nashik',
    'Aurangabad',
    'Thane',
    'Solapur',
    'Amravati',
    'Kolhapur',
    'Sangli',
  ];

  @override
  void initState() {
    super.initState();
    _initializeUser();
  }

  Future<void> _initializeUser() async {
    final user = _auth.currentUser;
    if (user != null) {
      setState(() {
        _userId = user.uid;
      });
      await _loadUserData();
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadUserData() async {
    try {
      await Future.wait([
        _loadVehicles(),
        _loadRentedParkings(),
        _loadListedParkings(),
        _loadHistory(),
      ]);
    } catch (e) {
      print('Error loading user data: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadVehicles() async {
    try {
      final snapshot =
          await _firestore
              .collection('users')
              .doc(_userId)
              .collection('vehicles')
              .orderBy('createdAt', descending: true)
              .get();

      if (mounted) {
        setState(() {
          _myVehicles =
              snapshot.docs.map((doc) {
                final data = doc.data();
                return Vehicle(
                  id: doc.id,
                  name: data['name'] ?? '',
                  type: data['type'] ?? '',
                  licensePlate: data['licensePlate'] ?? '',
                  image: data['image'] ?? '🚗',
                  isDefault: data['isDefault'] ?? false,
                );
              }).toList();
        });
      }
    } catch (e) {
      print('Error loading vehicles: $e');
    }
  }

  Future<void> _loadRentedParkings() async {
    try {
      final snapshot =
          await _firestore
              .collection('users')
              .doc(_userId)
              .collection('rentedParkings')
              .orderBy('startTime', descending: true)
              .get();

      if (mounted) {
        setState(() {
          _rentedParkings =
              snapshot.docs.map((doc) {
                final data = doc.data();
                Timestamp startTime = data['startTime'] ?? Timestamp.now();
                Timestamp endTime = data['endTime'] ?? Timestamp.now();

                return RentedParking(
                  id: doc.id,
                  spotName: data['spotName'] ?? '',
                  spotId: data['spotId'] ?? '',
                  vehicle: data['vehicle'] ?? '',
                  startTime: startTime.toDate(),
                  endTime: endTime.toDate(),
                  totalPrice: (data['totalPrice'] ?? 0).toDouble(),
                  status: data['status'] ?? 'Active',
                );
              }).toList();
        });
      }
    } catch (e) {
      print('Error loading rented parkings: $e');
    }
  }

  Future<void> _loadListedParkings() async {
    try {
      final snapshot =
          await _firestore
              .collection('users')
              .doc(_userId)
              .collection('listedParkings')
              .orderBy('createdAt', descending: true)
              .get();

      if (mounted) {
        setState(() {
          _listedParkings =
              snapshot.docs.map((doc) {
                final data = doc.data();
                return ListedParking(
                  id: doc.id,
                  name: data['name'] ?? '',
                  address: data['address'] ?? '',
                  city: data['city'] ?? 'Unknown',
                  spotsAvailable: (data['spotsAvailable'] ?? 0).toInt(),
                  totalSpots: (data['totalSpots'] ?? 0).toInt(),
                  pricePerHour: (data['pricePerHour'] ?? 0).toDouble(),
                  status: data['status'] ?? 'Active',
                  earnings: (data['earnings'] ?? 0).toDouble(),
                  userId: data['userId'] ?? '',
                  userEmail: data['userEmail'] ?? '',
                );
              }).toList();
        });
      }
    } catch (e) {
      print('Error loading listed parkings: $e');
    }
  }

  Future<void> _loadHistory() async {
    try {
      print('🚨 DEBUG: Starting _loadHistory()');
      print('🚨 DEBUG: User ID: $_userId');

      if (_userId.isEmpty) {
        print('🚨 DEBUG: User ID is empty!');
        return;
      }

      final snapshot =
          await _firestore
              .collection('users')
              .doc(_userId)
              .collection('history')
              .orderBy('date', descending: true)
              .get();

      print('🚨 DEBUG: Firestore query completed');
      print('🚨 DEBUG: Snapshot has ${snapshot.docs.length} documents');
      print('🚨 DEBUG: Snapshot exists: ${snapshot.size}');

      if (snapshot.docs.isEmpty) {
        print('🚨 DEBUG: No history documents found for user $_userId');
        print('🚨 DEBUG: Checking Firestore path: users/$_userId/history');
      }

      final historyItems =
          snapshot.docs.map((doc) {
            final data = doc.data();
            print('🚨 DEBUG: Document ID: ${doc.id}');
            print('🚨 DEBUG: Document data: $data');

            // Check for required fields
            if (data['date'] == null) {
              print('🚨 DEBUG: WARNING - Document ${doc.id} has no date field');
            }
            if (data['title'] == null) {
              print(
                '🚨 DEBUG: WARNING - Document ${doc.id} has no title field',
              );
            }
            if (data['amount'] == null) {
              print(
                '🚨 DEBUG: WARNING - Document ${doc.id} has no amount field',
              );
            }

            Timestamp date = data['date'] ?? Timestamp.now();
            Timestamp? paidAt = data['paidAt'];

            return HistoryItem(
              id: doc.id,
              title: data['title'] ?? 'No Title',
              description: data['description'] ?? 'No Description',
              amount: (data['amount'] ?? 0).toDouble(),
              date: date.toDate(),
              type: data['type'] ?? 'payment',
              paymentStatus: data['paymentStatus'] ?? 'pending',
              paymentId: data['paymentId'],
              paidAt: paidAt?.toDate(),
            );
          }).toList();

      print('🚨 DEBUG: Created ${historyItems.length} history items');

      if (mounted) {
        setState(() {
          _history = historyItems;
        });
      }

      print('🚨 DEBUG: _loadHistory() completed successfully');
    } catch (e, stackTrace) {
      print('🚨 DEBUG: Error in _loadHistory(): $e');
      print('🚨 DEBUG: Stack trace: $stackTrace');
    }
  }

  // Firebase Write Operations
  Future<void> _addVehicle(Vehicle vehicle) async {
    try {
      await _firestore
          .collection('users')
          .doc(_userId)
          .collection('vehicles')
          .add({
            'name': vehicle.name,
            'type': vehicle.type,
            'licensePlate': vehicle.licensePlate,
            'image': vehicle.image,
            'isDefault': vehicle.isDefault,
            'createdAt': FieldValue.serverTimestamp(),
          });

      await _loadVehicles();
    } catch (e) {
      print('Error adding vehicle: $e');
      throw e;
    }
  }

  Future<void> _updateVehicle(Vehicle vehicle) async {
    try {
      await _firestore
          .collection('users')
          .doc(_userId)
          .collection('vehicles')
          .doc(vehicle.id)
          .update({
            'name': vehicle.name,
            'type': vehicle.type,
            'licensePlate': vehicle.licensePlate,
            'image': vehicle.image,
            'isDefault': vehicle.isDefault,
            'updatedAt': FieldValue.serverTimestamp(),
          });

      await _loadVehicles();
    } catch (e) {
      print('Error updating vehicle: $e');
      throw e;
    }
  }

  Future<void> _deleteVehicle(String vehicleId) async {
    try {
      await _firestore
          .collection('users')
          .doc(_userId)
          .collection('vehicles')
          .doc(vehicleId)
          .delete();

      await _loadVehicles();
    } catch (e) {
      print('Error deleting vehicle: $e');
      throw e;
    }
  }

  Future<void> _addListedParking(ListedParking parking, String city) async {
    try {
      final sanitizedCity = city.toLowerCase().replaceAll(' ', '_');

      // First, ensure the city document exists
      await _firestore.collection('cities').doc(sanitizedCity).set({
        'name': city,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Add to user's personal collection
      final docRef = await _firestore
          .collection('users')
          .doc(_userId)
          .collection('listedParkings')
          .add({
            'name': parking.name,
            'address': parking.address,
            'city': city,
            'spotsAvailable': parking.spotsAvailable,
            'totalSpots': parking.totalSpots,
            'pricePerHour': parking.pricePerHour,
            'status': parking.status,
            'earnings': parking.earnings,
            'userId': _userId,
            'userEmail': _auth.currentUser?.email ?? '',
            'createdAt': FieldValue.serverTimestamp(),
          });

      final parkingId = docRef.id;

      // Add to the city-specific collection
      await _firestore
          .collection('cities')
          .doc(sanitizedCity)
          .collection('parkings')
          .doc(parkingId)
          .set({
            'name': parking.name,
            'address': parking.address,
            'city': city,
            'spotsAvailable': parking.spotsAvailable,
            'totalSpots': parking.totalSpots,
            'pricePerHour': parking.pricePerHour,
            'status': parking.status,
            'userId': _userId,
            'userEmail': _auth.currentUser?.email ?? '',
            'createdAt': FieldValue.serverTimestamp(),
          });

      await _loadListedParkings();
    } catch (e) {
      print('Error adding listed parking: $e');
      throw e;
    }
  }

  Future<void> _addRentedParking(RentedParking rental) async {
    try {
      await _firestore
          .collection('users')
          .doc(_userId)
          .collection('rentedParkings')
          .add({
            'spotName': rental.spotName,
            'spotId': rental.spotId,
            'vehicle': rental.vehicle,
            'startTime': rental.startTime,
            'endTime': rental.endTime,
            'totalPrice': rental.totalPrice,
            'status': rental.status,
            'createdAt': FieldValue.serverTimestamp(),
          });

      await _loadRentedParkings();
    } catch (e) {
      print('Error adding rented parking: $e');
      throw e;
    }
  }

  Future<void> _addHistoryItem(HistoryItem history) async {
    try {
      await _firestore
          .collection('users')
          .doc(_userId)
          .collection('history')
          .add({
            'title': history.title,
            'description': history.description,
            'amount': history.amount,
            'date': history.date,
            'type': history.type,
            'createdAt': FieldValue.serverTimestamp(),
          });

      await _loadHistory();
    } catch (e) {
      print('Error adding history item: $e');
      throw e;
    }
  }

  // Navigation Methods
  void _navigateToCitiesScreen({bool isForRenting = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => CitiesScreen(
              userId: _userId,
              isForRenting: isForRenting,
              maharashtraCities: _maharashtraCities,
            ),
      ),
    );
  }

  // Action Methods
  void _listParking() {
    _showAddParkingDialog();
  }

  void _rentParking() {
    _navigateToCitiesScreen(isForRenting: true);
  }

  void _editVehicle(Vehicle vehicle) {
    _showAddVehicleDialog(vehicle);
  }

  void _viewRentalDetails(RentedParking rental) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(rental.spotName),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Spot: ${rental.spotId}"),
                Text("Vehicle: ${rental.vehicle}"),
                Text("Status: ${rental.status}"),
                Text("Price: \$${rental.totalPrice.toStringAsFixed(2)}"),
                Text("Start: ${_formatDateTime(rental.startTime)}"),
                Text("End: ${_formatDateTime(rental.endTime)}"),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
    );
  }

  void _viewListingDetails(ListedParking listing) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(listing.name),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("City: ${listing.city}"),
                Text("Address: ${listing.address}"),
                Text("Spots: ${listing.spotsAvailable}/${listing.totalSpots}"),
                Text(
                  "Price: \$${listing.pricePerHour.toStringAsFixed(2)}/hour",
                ),
                Text("Earnings: \$${listing.earnings.toStringAsFixed(2)}"),
                Text("Status: ${listing.status}"),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
    );
  }

  void _viewHistoryDetails(HistoryItem history) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(history.title),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Description: ${history.description}"),
                Text("Amount: \$${history.amount.abs().toStringAsFixed(2)}"),
                Text("Type: ${history.type}"),
                Text("Date: ${_formatDateTime(history.date)}"),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
    );
  }

  void _showAddVehicleDialog(Vehicle? vehicle) {
    showDialog(
      context: context,
      builder:
          (context) => AddEditVehicleDialog(
            vehicle: vehicle,
            onSave: (newVehicle) async {
              try {
                if (vehicle == null) {
                  await _addVehicle(newVehicle);
                  _showSnackBar("Vehicle added successfully!");
                } else {
                  await _updateVehicle(newVehicle);
                  _showSnackBar("Vehicle updated successfully!");
                }
              } catch (e) {
                _showSnackBar("Error: ${e.toString()}", isError: true);
              }
            },
          ),
    );
  }

  void _showAddParkingDialog() {
    showDialog(
      context: context,
      builder:
          (context) => AddEditParkingDialog(
            maharashtraCities: _maharashtraCities,
            onSave: (parking, city) async {
              try {
                await _addListedParking(parking, city);
                _showSnackBar("Parking listed successfully in $city!");
              } catch (e) {
                _showSnackBar("Error: ${e.toString()}", isError: true);
              }
            },
          ),
    );
  }

  void _showDeleteVehicleDialog(Vehicle vehicle) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text("Delete Vehicle"),
            content: Text("Are you sure you want to delete ${vehicle.name}?"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () async {
                  try {
                    await _deleteVehicle(vehicle.id);
                    if (mounted) {
                      Navigator.pop(context);
                      _showSnackBar("Vehicle deleted successfully!");
                    }
                  } catch (e) {
                    if (mounted) {
                      Navigator.pop(context);
                      _showSnackBar("Error: ${e.toString()}", isError: true);
                    }
                  }
                },
                child: const Text(
                  'Delete',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
    );
  }

  void _showDeleteParkingDialog(ListedParking parking) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text("Delete Parking"),
            content: Text("Are you sure you want to delete ${parking.name}?"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () async {
                  try {
                    await _firestore
                        .collection('users')
                        .doc(_userId)
                        .collection('listedParkings')
                        .doc(parking.id)
                        .delete();

                    // Also delete from city collection
                    final sanitizedCity = parking.city.toLowerCase().replaceAll(
                      ' ',
                      '_',
                    );
                    await _firestore
                        .collection('cities')
                        .doc(sanitizedCity)
                        .collection('parkings')
                        .doc(parking.id)
                        .delete();

                    await _loadListedParkings();
                    if (mounted) {
                      Navigator.pop(context);
                      _showSnackBar("Parking deleted successfully!");
                    }
                  } catch (e) {
                    if (mounted) {
                      Navigator.pop(context);
                      _showSnackBar("Error: ${e.toString()}", isError: true);
                    }
                  }
                },
                child: const Text(
                  'Delete',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
    );
  }

  // Safe SnackBar method
  void _showSnackBar(String message, {bool isError = false}) {
    if (mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red : Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return "${difference.inDays} days ago";
    } else if (difference.inHours > 0) {
      return "${difference.inHours} hours ago";
    } else {
      return "${difference.inMinutes} minutes ago";
    }
  }

  String _formatDateTime(DateTime date) {
    return "${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFF0F1B3A),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade300),
              ),
              const SizedBox(height: 20),
              Text(
                'Loading your data...',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0F1B3A),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            _buildHeader(),

            // Main Action Buttons
            _buildActionButtons(),

            // Statistics Blocks
            _buildStatisticsBlocks(),

            // Content Area
            Expanded(child: _buildCurrentContent()),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildHeader() {
    final user = _auth.currentUser;
    final displayName =
        user?.displayName ?? user?.email?.split('@').first ?? 'User';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _getHeaderTitle(),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _getHeaderSubtitle(displayName),
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
            ],
          ),
          GestureDetector(
            onTap: _navigateToProfile,
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.blue.shade700,
                border: Border.all(
                  color: Colors.white.withOpacity(0.3),
                  width: 2,
                ),
              ),
              child: const Icon(Icons.person, color: Colors.white, size: 28),
            ),
          ),
        ],
      ),
    );
  }

  String _getHeaderTitle() {
    switch (_currentIndex) {
      case 0:
        return "Dashboard 🏠";
      case 1:
        return "My Vehicles 🚗";
      case 2:
        return "Rented Parking 📍";
      case 3:
        return "Listed Parking 🏢";
      case 4:
        return "History 📊";
      default:
        return "Dashboard";
    }
  }

  String _getHeaderSubtitle(String displayName) {
    switch (_currentIndex) {
      case 0:
        return "Welcome back, $displayName!";
      case 1:
        return "${_myVehicles.length} vehicles registered";
      case 2:
        return "${_rentedParkings.where((r) => r.status == 'Active').length} active rentals";
      case 3:
        return "${_listedParkings.length} listed properties";
      case 4:
        return "Transaction history";
      default:
        return "Welcome back!";
    }
  }

  Widget _buildProfileSection() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.shade800,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.notifications, color: Colors.white, size: 24),
        ),
        const SizedBox(width: 12),
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.blue.shade700,
            border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
          ),
          child: const Icon(Icons.person, color: Colors.white, size: 28),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: _buildActionButton(
              "List a Parking",
              Icons.add_circle_outline,
              Colors.green,
              () => _listParking(),
            ),
          ),
          const SizedBox(width: 16),
          // Expanded(
          //   child: _buildActionButton(
          //     "Rent a Parking",
          //     Icons.local_parking,
          //     Colors.blue,
          //     () => _rentParking(),
          //   ),
          // ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildActionButton(
              "Browse Cities",
              Icons.explore,
              Colors.orange,
              () => _navigateToCitiesScreen(isForRenting: false),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF1A4D7A),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatisticsBlocks() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildStatBlock(
              "My Vehicles",
              _myVehicles.length.toString(),
              Icons.directions_car,
              Colors.blue,
            ),
            const SizedBox(width: 12),
            _buildStatBlock(
              "Rented",
              _rentedParkings
                  .where((r) => r.status == 'Active')
                  .length
                  .toString(),
              Icons.bookmark,
              Colors.green,
            ),
            const SizedBox(width: 12),
            _buildStatBlock(
              "Listed",
              _listedParkings.length.toString(),
              Icons.location_city,
              Colors.orange,
            ),
            const SizedBox(width: 12),
            _buildStatBlock(
              "History",
              _history.length.toString(),
              Icons.history,
              Colors.purple,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatBlock(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A4D7A),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentContent() {
    switch (_currentIndex) {
      case 0:
        return _buildDashboardContent();
      case 1:
        return _buildVehiclesContent();
      case 2:
        return _buildRentedParkingContent();
      case 3:
        return _buildListedParkingContent();
      case 4:
        return _buildHistoryContent();
      default:
        return _buildDashboardContent();
    }
  }

  Widget _buildDashboardContent() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        // Quick Stats
        _buildQuickStats(),
        const SizedBox(height: 20),

        // Active Rentals
        _buildSectionTitle("Active Rentals", Icons.bookmark),
        ..._rentedParkings
            .where((r) => r.status == 'Active')
            .map((rental) => _buildRentalCard(rental)),

        // Your Listings
        _buildSectionTitle("Your Listings", Icons.location_city),
        ..._listedParkings.map((listing) => _buildListingCard(listing)),

        // Recent History
        _buildSectionTitle("Recent Activity", Icons.history),
        ..._history.take(3).map((history) => _buildHistoryItem(history)),
      ],
    );
  }

  Widget _buildQuickStats() {
    final totalEarnings = _listedParkings.fold(
      0.0,
      (sum, item) => sum + item.earnings,
    );
    final activeRentals =
        _rentedParkings.where((r) => r.status == 'Active').length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.blue.shade800, Colors.purple.shade800],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildQuickStatItem(
            "\$${totalEarnings.toStringAsFixed(2)}",
            "Total Earnings",
            Icons.attach_money,
          ),
          _buildQuickStatItem(
            activeRentals.toString(),
            "Active Rentals",
            Icons.local_parking,
          ),
          _buildQuickStatItem(
            _myVehicles.length.toString(),
            "Vehicles",
            Icons.directions_car,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStatItem(String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 30),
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
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildVehiclesContent() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        _buildSectionTitle("My Vehicles", Icons.directions_car),
        if (_myVehicles.isEmpty) _buildEmptyState("No vehicles added yet"),
        ..._myVehicles.map((vehicle) => _buildVehicleCard(vehicle)),
        const SizedBox(height: 20),
        _buildAddVehicleButton(),
      ],
    );
  }

  Widget _buildVehicleCard(Vehicle vehicle) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: const Color(0xFF1A4D7A),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _editVehicle(vehicle),
          onLongPress: () => _showDeleteVehicleDialog(vehicle),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.blue.shade800,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Center(
                    child: Text(
                      vehicle.image,
                      style: const TextStyle(fontSize: 30),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicle.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        vehicle.type,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        vehicle.licensePlate,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (vehicle.isDefault)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade800,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      "DEFAULT",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAddVehicleButton() {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.blue.shade800.withOpacity(0.3),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blue.shade600, width: 2),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _showAddVehicleDialog(null),
          child: const Padding(
            padding: EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add, color: Colors.blue, size: 24),
                SizedBox(width: 8),
                Text(
                  "Add New Vehicle",
                  style: TextStyle(
                    color: Colors.blue,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRentedParkingContent() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        _buildSectionTitle("Rented Parking", Icons.bookmark),
        if (_rentedParkings.isEmpty)
          _buildEmptyState("No rented parking spots"),
        ..._rentedParkings.map((rental) => _buildRentalCard(rental)),
      ],
    );
  }

  Widget _buildRentalCard(RentedParking rental) {
    final isActive = rental.status == 'Active';
    final timeLeft = rental.endTime.difference(DateTime.now());

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: const Color(0xFF1A4D7A),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _viewRentalDetails(rental),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      rental.spotName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isActive
                                ? Colors.green.shade800
                                : Colors.blue.shade800,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        rental.status,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  "Spot ${rental.spotId} • ${rental.vehicle}",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildInfoChip(
                      Icons.access_time,
                      isActive
                          ? "${timeLeft.inHours}h ${timeLeft.inMinutes.remainder(60)}m left"
                          : "Completed",
                    ),
                    const SizedBox(width: 10),
                    _buildInfoChip(
                      Icons.attach_money,
                      "\$${rental.totalPrice.toStringAsFixed(2)}",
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

  Widget _buildListedParkingContent() {
    final totalEarnings = _listedParkings.fold(
      0.0,
      (sum, item) => sum + item.earnings,
    );

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        // Earnings Summary
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.green.shade800, Colors.blue.shade800],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              const Text(
                "Total Earnings",
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
              Text(
                "\$${totalEarnings.toStringAsFixed(2)}",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "From ${_listedParkings.length} listings",
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        _buildSectionTitle("Your Listings", Icons.location_city),
        if (_listedParkings.isEmpty)
          _buildEmptyState("No listed parking spots"),
        ..._listedParkings.map((listing) => _buildListingCard(listing)),
        const SizedBox(height: 20),
        _buildAddParkingButton(),
      ],
    );
  }

  Widget _buildListingCard(ListedParking listing) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: const Color(0xFF1A4D7A),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _viewListingDetails(listing),
          onLongPress: () => _showDeleteParkingDialog(listing),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            listing.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            listing.city,
                            style: TextStyle(
                              color: Colors.blue.shade300,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color:
                            listing.status == 'Active'
                                ? Colors.green.shade800
                                : Colors.orange.shade800,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        listing.status,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  listing.address,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildInfoChip(
                      Icons.local_parking,
                      "${listing.spotsAvailable}/${listing.totalSpots} spots",
                    ),
                    const SizedBox(width: 10),
                    _buildInfoChip(
                      Icons.attach_money,
                      "\$${listing.pricePerHour.toStringAsFixed(2)}/h",
                    ),
                    const SizedBox(width: 10),
                    _buildInfoChip(
                      Icons.currency_exchange,
                      "\$${listing.earnings.toStringAsFixed(2)} earned",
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

  Widget _buildAddParkingButton() {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.green.shade800.withOpacity(0.3),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.green.shade600, width: 2),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _listParking,
          child: const Padding(
            padding: EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add, color: Colors.green, size: 24),
                SizedBox(width: 8),
                Text(
                  "Add New Parking Spot",
                  style: TextStyle(
                    color: Colors.green,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryContent() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        _buildSectionTitle("Transaction History", Icons.history),
        if (_history.isEmpty) _buildEmptyState("No transaction history"),
        ..._history.map((item) => _buildHistoryItem(item)),
      ],
    );
  }

  Widget _buildHistoryItem(HistoryItem history) {
    final isEarning = history.amount > 0;
    final isPaid = history.isPaid;
    final needsPayment = history.amount < 0 && !isPaid;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1A4D7A),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap:
              isPaid
                  ? null
                  : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (context) => HistoryDetailScreen(
                              historyItem: history,
                              userId: _userId,
                            ),
                      ),
                    ).then((refresh) {
                      if (refresh == true) {
                        _loadHistory(); // Refresh data when returning from payment
                      }
                    });
                  },
          child: Stack(
            children: [
              // Main Content
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color:
                            isPaid
                                ? Colors.green.shade800
                                : isEarning
                                ? Colors.green.shade800
                                : Colors.blue.shade800,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isPaid
                            ? Icons.check_circle
                            : isEarning
                            ? Icons.arrow_upward
                            : Icons.arrow_downward,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                history.title,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  decoration:
                                      isPaid
                                          ? TextDecoration.lineThrough
                                          : TextDecoration.none,
                                ),
                              ),
                              if (isPaid) ...[
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.verified,
                                  color: Colors.green.shade300,
                                  size: 16,
                                ),
                              ],
                            ],
                          ),
                          Text(
                            history.description,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            _formatDate(history.date),
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.5),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          "₹${history.amount.abs().toStringAsFixed(2)}",
                          style: TextStyle(
                            color:
                                isPaid
                                    ? Colors.green
                                    : isEarning
                                    ? Colors.green
                                    : Colors.red,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (isPaid)
                          Text(
                            "Paid",
                            style: TextStyle(
                              color: Colors.green.shade300,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // Blur Overlay for Paid Items
              if (isPaid)
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                      child: Container(
                        color: Colors.black.withOpacity(0.3),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.8),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 14,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  "PAID",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // In your dashboard, add a profile button in header or navigation
  void _navigateToProfile() {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder:
            (context, animation, secondaryAnimation) => const ProfileScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue.shade300, size: 20),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.blue.shade900,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 12),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Icon(Icons.inbox, size: 80, color: Colors.white.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 16,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return BottomAppBar(
      shape: const CircularNotchedRectangle(),
      color: const Color(0xFF1A4D7A),
      child: Container(
        height: 70,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(Icons.dashboard, "Dashboard", 0),
            _buildNavItem(Icons.directions_car, "Vehicles", 1),
            _buildNavItem(Icons.bookmark, "Rented", 2),
            _buildNavItem(Icons.location_city, "Listed", 3),
            _buildNavItem(Icons.history, "History", 4),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final isActive = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: isActive ? Colors.blue.shade300 : Colors.white54,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: isActive ? Colors.blue.shade300 : Colors.white54,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

// Cities Screen
class CitiesScreen extends StatefulWidget {
  final String userId;
  final bool isForRenting;
  final List<String> maharashtraCities;

  const CitiesScreen({
    super.key,
    required this.userId,
    required this.isForRenting,
    required this.maharashtraCities,
  });

  @override
  State<CitiesScreen> createState() => _CitiesScreenState();
}

// In _CitiesScreenState, update the _viewCityParkings method:
// (Removed erroneous standalone function. Use the method inside _CitiesScreenState.)

class _CitiesScreenState extends State<CitiesScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Map<String, List<ListedParking>> _cityParkings = {};
  Map<String, int> _cityParkingCounts = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAllCitiesData();
  }

  Future<void> _loadAllCitiesData() async {
    try {
      for (String city in widget.maharashtraCities) {
        await _loadCityParkings(city);
      }
    } catch (e) {
      print('Error loading cities data: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadCityParkings(String city) async {
    try {
      final sanitizedCity = city.toLowerCase().replaceAll(' ', '_');
      final snapshot =
          await _firestore
              .collection('cities')
              .doc(sanitizedCity)
              .collection('parkings')
              .where('status', isEqualTo: 'Active')
              .get();

      final parkings =
          snapshot.docs.map((doc) {
            final data = doc.data();
            return ListedParking(
              id: doc.id,
              name: data['name'] ?? '',
              address: data['address'] ?? '',
              city: data['city'] ?? city,
              spotsAvailable: (data['spotsAvailable'] ?? 0).toInt(),
              totalSpots: (data['totalSpots'] ?? 0).toInt(),
              pricePerHour: (data['pricePerHour'] ?? 0).toDouble(),
              status: data['status'] ?? 'Active',
              earnings: (data['earnings'] ?? 0).toDouble(),
              userId: data['userId'] ?? '',
              userEmail: data['userEmail'] ?? '',
            );
          }).toList();

      if (mounted) {
        setState(() {
          _cityParkings[city] = parkings;
          _cityParkingCounts[city] = parkings.length;
        });
      }
    } catch (e) {
      print('Error loading parkings for $city: $e');
    }
  }

  void _viewCityParkings(String city) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => CityParkingsScreen(
              city: city,
              parkings: _cityParkings[city] ?? [],
              userId: widget.userId,
              isForRenting: widget.isForRenting,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1B3A),
      appBar: AppBar(
        title:
            widget.isForRenting
                ? const Text('Rent Parking - Choose City')
                : const Text('Cities in Maharashtra'),
        backgroundColor: const Color(0xFF1A4D7A),
        elevation: 0,
      ),
      body: _isLoading ? _buildLoadingIndicator() : _buildCitiesGrid(),
    );
  }

  Widget _buildLoadingIndicator() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade300),
          ),
          const SizedBox(height: 20),
          Text(
            'Loading cities data...',
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCitiesGrid() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.2,
        ),
        itemCount: widget.maharashtraCities.length,
        itemBuilder: (context, index) {
          final city = widget.maharashtraCities[index];
          final parkingCount = _cityParkingCounts[city] ?? 0;

          return _buildCityCard(city, parkingCount);
        },
      ),
    );
  }

  Widget _buildCityCard(String city, int parkingCount) {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _viewCityParkings(city),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.blue.shade800,
                widget.isForRenting
                    ? Colors.green.shade800
                    : Colors.purple.shade800,
              ],
            ),
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      widget.isForRenting
                          ? Icons.local_parking
                          : Icons.location_city,
                      size: 40,
                      color: Colors.white.withOpacity(0.9),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      city,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$parkingCount ${parkingCount == 1 ? 'spot' : 'spots'} available',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 14,
                      ),
                    ),
                    if (widget.isForRenting && parkingCount > 0)
                      const SizedBox(height: 8),
                    if (widget.isForRenting && parkingCount > 0)
                      Text(
                        'Tap to view & rent',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),

              if (parkingCount > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: widget.isForRenting ? Colors.green : Colors.blue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      parkingCount.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class CityParkingsScreen extends StatefulWidget {
  final String city;
  final List<ListedParking> parkings;
  final bool isForRenting;
  final String userId; // Add this

  const CityParkingsScreen({
    super.key,
    required this.city,
    required this.parkings,
    this.isForRenting = true,
    required this.userId, // Add this
  });

  @override
  State<CityParkingsScreen> createState() => _CityParkingsScreenState();
}

class _CityParkingsScreenState extends State<CityParkingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1B3A),
      appBar: AppBar(
        title:
            widget.isForRenting
                ? Text('Rent Parking in ${widget.city}')
                : Text('Parking in ${widget.city}'),
        backgroundColor: const Color(0xFF1A4D7A),
        elevation: 0,
      ),
      body: widget.parkings.isEmpty ? _buildEmptyState() : _buildParkingsList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.local_parking_outlined,
            size: 80,
            color: Colors.white.withOpacity(0.3),
          ),
          const SizedBox(height: 20),
          Text(
            'No parking spots available in ${widget.city}',
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 16,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to Cities'),
          ),
        ],
      ),
    );
  }

  Widget _buildParkingsList() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ListView.builder(
        itemCount: widget.parkings.length,
        itemBuilder: (context, index) {
          final parking = widget.parkings[index];
          return _buildParkingCard(parking);
        },
      ),
    );
  }

  Widget _buildParkingCard(ListedParking parking) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A4D7A),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
        border:
            widget.isForRenting
                ? Border.all(color: Colors.green.shade600, width: 1)
                : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _viewParkingDetails(parking),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        parking.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (widget.isForRenting)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.shade800,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          "RENT NOW",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  parking.address,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildInfoChip(
                      Icons.local_parking,
                      "${parking.spotsAvailable}/${parking.totalSpots} spots",
                    ),
                    const SizedBox(width: 10),
                    _buildInfoChip(
                      Icons.attach_money,
                      "₹${parking.pricePerHour.toStringAsFixed(2)}/h",
                    ),
                    if (parking.spotsAvailable > 0) ...[
                      const SizedBox(width: 10),
                      _buildInfoChip(
                        Icons.check_circle,
                        "Available",
                        color: Colors.green,
                      ),
                    ],
                  ],
                ),
                if (parking.userEmail.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    "Listed by: ${parking.userEmail}",
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.5),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text, {Color? color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color ?? Colors.blue.shade900,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 12),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 10)),
        ],
      ),
    );
  }

  void _viewParkingDetails(ListedParking parking) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => ParkingDetailScreen(
              parking: parking,
              userId:
                  widget.userId, // Make sure to pass userId from CitiesScreen
            ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String text, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color ?? Colors.blue),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color ?? Colors.black87, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  void _startRentalProcess(ListedParking parking) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder:
          (context) => Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rent: ${parking.name}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Price: ₹${parking.pricePerHour.toStringAsFixed(2)} per hour',
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Successfully rented ${parking.name}'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  },
                  child: const Text('Confirm Rental'),
                ),
              ],
            ),
          ),
    );
  }
}

// Dialog for adding/editing vehicles
class AddEditVehicleDialog extends StatefulWidget {
  final Vehicle? vehicle;
  final Function(Vehicle) onSave;

  const AddEditVehicleDialog({super.key, this.vehicle, required this.onSave});

  @override
  State<AddEditVehicleDialog> createState() => _AddEditVehicleDialogState();
}

class _AddEditVehicleDialogState extends State<AddEditVehicleDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _typeController = TextEditingController();
  final _licenseController = TextEditingController();
  final _imageController = TextEditingController();
  bool _isDefault = false;

  @override
  void initState() {
    super.initState();
    if (widget.vehicle != null) {
      _nameController.text = widget.vehicle!.name;
      _typeController.text = widget.vehicle!.type;
      _licenseController.text = widget.vehicle!.licensePlate;
      _imageController.text = widget.vehicle!.image;
      _isDefault = widget.vehicle!.isDefault;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.vehicle == null ? 'Add Vehicle' : 'Edit Vehicle'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Vehicle Name'),
                validator: (value) => value!.isEmpty ? 'Required' : null,
              ),
              TextFormField(
                controller: _typeController,
                decoration: const InputDecoration(labelText: 'Vehicle Type'),
                validator: (value) => value!.isEmpty ? 'Required' : null,
              ),
              TextFormField(
                controller: _licenseController,
                decoration: const InputDecoration(labelText: 'License Plate'),
                validator: (value) => value!.isEmpty ? 'Required' : null,
              ),
              TextFormField(
                controller: _imageController,
                decoration: const InputDecoration(
                  labelText: 'Emoji Icon (optional)',
                ),
              ),
              CheckboxListTile(
                title: const Text('Set as default vehicle'),
                value: _isDefault,
                onChanged:
                    (value) => setState(() => _isDefault = value ?? false),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(onPressed: _saveVehicle, child: const Text('Save')),
      ],
    );
  }

  void _saveVehicle() {
    if (_formKey.currentState!.validate()) {
      final vehicle = Vehicle(
        id: widget.vehicle?.id ?? '',
        name: _nameController.text,
        type: _typeController.text,
        licensePlate: _licenseController.text,
        image: _imageController.text.isNotEmpty ? _imageController.text : '🚗',
        isDefault: _isDefault,
      );
      widget.onSave(vehicle);
      Navigator.pop(context);
    }
  }
}

// Dialog for adding parking with city selection
class AddEditParkingDialog extends StatefulWidget {
  final List<String> maharashtraCities;
  final Function(ListedParking, String) onSave;

  const AddEditParkingDialog({
    super.key,
    required this.maharashtraCities,
    required this.onSave,
  });

  @override
  State<AddEditParkingDialog> createState() => _AddEditParkingDialogState();
}

class _AddEditParkingDialogState extends State<AddEditParkingDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _spotsController = TextEditingController();
  final _priceController = TextEditingController();
  String? _selectedCity;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('List Parking Spot'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Parking Name'),
                validator: (value) => value!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),

              // City Dropdown
              DropdownButtonFormField<String>(
                value: _selectedCity,
                decoration: const InputDecoration(
                  labelText: 'City *',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Select a city'),
                  ),
                  ...widget.maharashtraCities.map((city) {
                    return DropdownMenuItem(value: city, child: Text(city));
                  }).toList(),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedCity = value;
                  });
                },
                validator:
                    (value) => value == null ? 'Please select a city' : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(labelText: 'Full Address'),
                maxLines: 2,
                validator: (value) => value!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _spotsController,
                decoration: const InputDecoration(labelText: 'Total Spots'),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value!.isEmpty) return 'Required';
                  if (int.tryParse(value) == null) return 'Enter valid number';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _priceController,
                decoration: const InputDecoration(
                  labelText: 'Price per Hour (₹)',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value!.isEmpty) return 'Required';
                  if (double.tryParse(value) == null)
                    return 'Enter valid price';
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(onPressed: _saveParking, child: const Text('Save')),
      ],
    );
  }

  void _saveParking() {
    if (_formKey.currentState!.validate() && _selectedCity != null) {
      final parking = ListedParking(
        id: '',
        name: _nameController.text,
        address: _addressController.text,
        city: _selectedCity!,
        spotsAvailable: int.parse(_spotsController.text),
        totalSpots: int.parse(_spotsController.text),
        pricePerHour: double.parse(_priceController.text),
        status: 'Active',
        earnings: 0.0,
        userId: '',
        userEmail: '',
      );
      widget.onSave(parking, _selectedCity!);
      Navigator.pop(context);
    } else if (_selectedCity == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a city')));
    }
  }
}

// Data Models
class Vehicle {
  final String id;
  final String name;
  final String type;
  final String licensePlate;
  final String image;
  bool isDefault;

  Vehicle({
    required this.id,
    required this.name,
    required this.type,
    required this.licensePlate,
    required this.image,
    required this.isDefault,
  });
}

class RentedParking {
  final String id;
  final String spotName;
  final String spotId;
  final String vehicle;
  final DateTime startTime;
  final DateTime endTime;
  final double totalPrice;
  final String status;

  RentedParking({
    required this.id,
    required this.spotName,
    required this.spotId,
    required this.vehicle,
    required this.startTime,
    required this.endTime,
    required this.totalPrice,
    required this.status,
  });

  String? get city => null;

  String? get parkingId => null;
}
// Removed duplicate ListedParking class. Use the one from Model/Listed_parking_Model.dart.

class HistoryItem {
  final String id;
  final String title;
  final String description;
  final double amount;
  final DateTime date;
  final String type;
  final String paymentStatus; // 'pending', 'completed', 'failed'
  final String? paymentId;
  final DateTime? paidAt;

  HistoryItem({
    required this.id,
    required this.title,
    required this.description,
    required this.amount,
    required this.date,
    required this.type,
    this.paymentStatus = 'pending',
    this.paymentId,
    this.paidAt,
  });

  // Helper method to check if payment is completed
  bool get isPaid => paymentStatus == 'completed';
}
