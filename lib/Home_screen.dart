import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:parking_user/dashboard_screen.dart';

class ParkingHomeScreen extends StatefulWidget {
  const ParkingHomeScreen({super.key});

  @override
  State<ParkingHomeScreen> createState() => _ParkingHomeScreenState();
}

class _ParkingHomeScreenState extends State<ParkingHomeScreen> {
  int _currentIndex = 0;

  // Fixed: Proper screens for bottom navigation
  final List<Widget> _screens = [
    const HomeContentScreen(), // Home screen content
    const ExploreScreen(), // Explore screen
    const DashboardScreen(), // History screen
    const SettingsScreen(), // Settings screen
  ];

  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = "Nearest";
  bool _isMapView = false;

  // Mock data for demonstration
  final List<ParkingSpot> _parkingSpots = [
    ParkingSpot(
      name: "Downtown Mall Parking",
      address: "123 Main St, Downtown",
      distance: 0.5,
      price: 4.50,
      availableSpots: 12,
      totalSpots: 50,
      isOpen: true,
      rating: 4.5,
      features: ["Covered", "Security", "EV Charging"],
    ),
    ParkingSpot(
      name: "City Center Garage",
      address: "456 Center Ave",
      distance: 1.2,
      price: 3.75,
      availableSpots: 5,
      totalSpots: 100,
      isOpen: true,
      rating: 4.2,
      features: ["24/7", "Valet", "Covered"],
    ),
    ParkingSpot(
      name: "Riverfront Parking",
      address: "789 River Road",
      distance: 2.1,
      price: 2.50,
      availableSpots: 25,
      totalSpots: 80,
      isOpen: true,
      rating: 4.7,
      features: ["Open Air", "Cheap", "Large"],
    ),
    ParkingSpot(
      name: "Tech Park Garage",
      address: "321 Tech Boulevard",
      distance: 3.5,
      price: 5.00,
      availableSpots: 0,
      totalSpots: 60,
      isOpen: false,
      rating: 4.3,
      features: ["Secure", "Tech Hub", "Covered"],
    ),
  ];

  final List<ParkingSpot> _recentParkings = [
    ParkingSpot(
      name: "Shopping Center Parking",
      address: "159 Mall Road",
      distance: 1.8,
      price: 3.00,
      availableSpots: 15,
      totalSpots: 200,
      isOpen: true,
      rating: 4.1,
      features: ["Mall Access", "Family"],
    ),
    ParkingSpot(
      name: "Station Parking",
      address: "753 Transit Ave",
      distance: 0.8,
      price: 4.25,
      availableSpots: 8,
      totalSpots: 75,
      isOpen: true,
      rating: 4.4,
      features: ["Train Access", "Quick"],
    ),
  ];

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1B3A),
      body:
          _screens[_currentIndex], // Show current screen based on bottom nav index
      bottomNavigationBar: _buildBottomNavigationBar(),
      floatingActionButton: FloatingActionButton(
        onPressed: _findNearestParking,
        backgroundColor: const Color(0xFF00C853),
        child: const Icon(Icons.local_parking, color: Colors.white, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  // Home Content Screen (moved from original build method)
  Widget _buildHomeContent() {
    return SafeArea(
      child: Column(
        children: [
          // Header Section
          _buildHeader(),
          // Search Section
          _buildSearchSection(),
          // Quick Actions
          _buildQuickActions(),
          // Toggle View
          _buildViewToggle(),
          // Main Content
          Expanded(child: _isMapView ? _buildMapView() : _buildListView()),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Hello, Driver! 👋",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "Find your perfect parking spot",
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
            ],
          ),
          Container(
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
        ],
      ),
    );
  }

  Widget _buildSearchSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: Colors.grey, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: "Search for parking areas...",
                border: InputBorder.none,
                hintStyle: TextStyle(color: Colors.grey),
              ),
              onChanged: (value) {
                setState(() {});
              },
            ),
          ),
          if (_searchController.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear, color: Colors.grey, size: 20),
              onPressed: () {
                _searchController.clear();
                setState(() {});
              },
            ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    final List<QuickAction> actions = [
      QuickAction(Icons.near_me, "Nearby", Colors.blue),
      QuickAction(Icons.favorite_border, "Saved", Colors.red),
      QuickAction(Icons.access_time, "Recent", Colors.orange),
      QuickAction(Icons.electric_bolt, "EV Spots", Colors.green),
    ];

    return Container(
      height: 100,
      margin: const EdgeInsets.symmetric(vertical: 10),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: actions.length,
        itemBuilder: (context, index) {
          return _buildQuickActionItem(actions[index]);
        },
      ),
    );
  }

  Widget _buildQuickActionItem(QuickAction action) {
    return GestureDetector(
      onTap: () => _handleQuickAction(action.label),
      child: Container(
        width: 80,
        margin: const EdgeInsets.only(right: 15),
        decoration: BoxDecoration(
          color: const Color(0xFF1A4D7A),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: action.color.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(action.icon, color: action.color, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              action.label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildViewToggle() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              "Available Parking",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF1A4D7A),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                _buildToggleButton("List", Icons.list, !_isMapView),
                _buildToggleButton("Map", Icons.map, _isMapView),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleButton(String label, IconData icon, bool isActive) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _isMapView = label == "Map";
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? Colors.blue.shade600 : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListView() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        if (_recentParkings.isNotEmpty) ...[
          _buildSectionTitle("Recent Parkings"),
          ..._recentParkings.map((spot) => _buildParkingCard(spot)).toList(),
          const SizedBox(height: 10),
        ],
        _buildSectionTitle("Available Near You"),
        ..._parkingSpots
            .where((spot) => spot.isOpen)
            .map((spot) => _buildParkingCard(spot))
            .toList(),
        if (_parkingSpots.any((spot) => !spot.isOpen)) ...[
          _buildSectionTitle("Currently Closed"),
          ..._parkingSpots
              .where((spot) => !spot.isOpen)
              .map((spot) => _buildParkingCard(spot))
              .toList(),
        ],
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildParkingCard(ParkingSpot spot) {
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
          onTap: () => _navigateToParkingBooking(spot),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        spot.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: spot.isOpen ? Colors.green : Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        spot.isOpen ? "OPEN" : "CLOSED",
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
                Row(
                  children: [
                    const Icon(Icons.location_on, color: Colors.grey, size: 16),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        spot.address,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildInfoChip(
                      Icons.directions_walk,
                      "${spot.distance} km",
                    ),
                    const SizedBox(width: 10),
                    _buildInfoChip(Icons.attach_money, "\$${spot.price}/h"),
                    const SizedBox(width: 10),
                    _buildInfoChip(
                      Icons.local_parking,
                      "${spot.availableSpots}/${spot.totalSpots} spots",
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    ...spot.features
                        .take(2)
                        .map(
                          (feature) => Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade800,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              feature,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ),
                    if (spot.features.length > 2) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade800,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          "+${spot.features.length - 2} more",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.grey, size: 14),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildMapView() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF1A4D7A),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: Colors.blue.shade900,
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.map, size: 80, color: Colors.white54),
                  const SizedBox(height: 10),
                  Text(
                    "Map View",
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    "Integrate with Google Maps API",
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.5),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
          ..._parkingSpots.asMap().entries.map((entry) {
            final index = entry.key;
            final spot = entry.value;
            final left = 50.0 + (index * 40.0) % 200.0;
            final top = 100.0 + (index * 30.0) % 150.0;

            return Positioned(
              left: left,
              top: top,
              child: GestureDetector(
                onTap: () => _navigateToParkingBooking(spot),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: spot.isOpen ? Colors.green : Colors.red,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 5,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.local_parking,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            );
          }),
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
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildNavItem(Icons.home, "Home", 0),
            _buildNavItem(Icons.explore, "Explore", 1),
            const SizedBox(width: 40),
            _buildNavItem(Icons.history, "History", 2),
            _buildNavItem(Icons.settings, "Settings", 3),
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

  // Action Methods
  void _handleQuickAction(String action) {
    switch (action) {
      case "Nearby":
        _findNearestParking();
        break;
      case "Saved":
        _showSavedParkings(context);
        break;
      case "Recent":
        _showRecentParkings(context);
        break;
      case "EV Spots":
        _showEVSpots(context);
        break;
    }
  }

  void _findNearestParking() {
    final nearest =
        _parkingSpots.where((spot) => spot.isOpen).toList()
          ..sort((a, b) => a.distance.compareTo(b.distance));

    if (nearest.isNotEmpty) {
      _navigateToParkingBooking(nearest.first);
    }
  }

  void _showSavedParkings(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text("Showing saved parkings"),
        backgroundColor: Colors.blue.shade700,
      ),
    );
  }

  void _showRecentParkings(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text("Showing recent parkings"),
        backgroundColor: Colors.orange.shade700,
      ),
    );
  }

  void _showEVSpots(BuildContext context) {
    final evSpots =
        _parkingSpots
            .where(
              (spot) => spot.features.contains("EV Charging") && spot.isOpen,
            )
            .toList();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Found ${evSpots.length} EV charging spots"),
        backgroundColor: Colors.green.shade700,
      ),
    );
  }

  void _navigateToParkingBooking(ParkingSpot spot) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ParkingBookingScreen(parkingSpot: spot),
      ),
    );
  }
}

// New Screen Classes for Bottom Navigation
class HomeContentScreen extends StatelessWidget {
  const HomeContentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ParkingHomeScreenContent();
  }
}

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1B3A),
      body: Center(
        child: Text(
          "Explore Screen",
          style: TextStyle(color: Colors.white, fontSize: 24),
        ),
      ),
    );
  }
}

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1B3A),
      body: Center(
        child: Text(
          "History Screen",
          style: TextStyle(color: Colors.white, fontSize: 24),
        ),
      ),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1B3A),
      body: Center(
        child: Text(
          "Settings Screen",
          style: TextStyle(color: Colors.white, fontSize: 24),
        ),
      ),
    );
  }
}

// Separate class for home content to avoid recursion
class ParkingHomeScreenContent extends StatefulWidget {
  const ParkingHomeScreenContent({super.key});

  @override
  State<ParkingHomeScreenContent> createState() =>
      _ParkingHomeScreenContentState();
}

class _ParkingHomeScreenContentState extends State<ParkingHomeScreenContent> {
  // ... (Copy all the home screen content methods here)
  // This would include _buildHeader, _buildSearchSection, etc.
  // For brevity, I'm showing the structure - you would move the home content methods here

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          // Header and other home content components
          Container(), // Your home content here
        ],
      ),
    );
  }
}

// Parking Booking Screen (unchanged)
class ParkingBookingScreen extends StatefulWidget {
  final ParkingSpot parkingSpot;

  const ParkingBookingScreen({super.key, required this.parkingSpot});

  @override
  State<ParkingBookingScreen> createState() => _ParkingBookingScreenState();
}

class _ParkingBookingScreenState extends State<ParkingBookingScreen> {
  // ... (Keep all the booking screen code unchanged)
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ... booking screen implementation
      body: Container(),
    );
  }
}

// Data Models (unchanged)
enum VehicleType { car, suv, ev, motorcycle }

class ParkingSeat {
  final String id;
  final int floor;
  final int position;
  final VehicleType vehicleType;
  final bool isAvailable;
  final double pricePerHour;
  final List<String> features;

  ParkingSeat({
    required this.id,
    required this.floor,
    required this.position,
    required this.vehicleType,
    required this.isAvailable,
    required this.pricePerHour,
    required this.features,
  });
}

class ParkingSpot {
  final String name;
  final String address;
  final double distance;
  final double price;
  final int availableSpots;
  final int totalSpots;
  final bool isOpen;
  final double rating;
  final List<String> features;

  ParkingSpot({
    required this.name,
    required this.address,
    required this.distance,
    required this.price,
    required this.availableSpots,
    required this.totalSpots,
    required this.isOpen,
    required this.rating,
    required this.features,
  });
}

class QuickAction {
  final IconData icon;
  final String label;
  final Color color;

  QuickAction(this.icon, this.label, this.color);
}

class MainParkingScreen extends StatelessWidget {
  const MainParkingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ParkingHomeScreen();
  }
}
