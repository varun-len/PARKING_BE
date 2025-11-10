import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ParkingBookingScreen extends StatefulWidget {
  final ParkingSpot parkingSpot;

  const ParkingBookingScreen({super.key, required this.parkingSpot});

  @override
  State<ParkingBookingScreen> createState() => _ParkingBookingScreenState();
}

class _ParkingBookingScreenState extends State<ParkingBookingScreen> {
  final List<ParkingSeat> _seats = [];
  ParkingSeat? _selectedSeat;
  VehicleType _selectedVehicle = VehicleType.car;
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedStartTime = TimeOfDay.now();
  TimeOfDay _selectedEndTime = TimeOfDay(
    hour: TimeOfDay.now().hour + 2,
    minute: TimeOfDay.now().minute,
  );
  int _duration = 2; // hours
  double _totalPrice = 0.0;

  @override
  void initState() {
    super.initState();
    _initializeSeats();
    _calculatePrice();
  }

  void _initializeSeats() {
    // Generate mock seats data
    _seats.clear();

    // Floor 1 - Regular spots
    for (int i = 1; i <= 20; i++) {
      _seats.add(
        ParkingSeat(
          id: 'A$i',
          floor: 1,
          position: i,
          vehicleType: VehicleType.car,
          isAvailable: i % 5 != 0, // Make some spots unavailable
          pricePerHour: widget.parkingSpot.price,
          features: i % 3 == 0 ? ['Near Elevator'] : [],
        ),
      );
    }

    // Floor 1 - EV spots
    for (int i = 21; i <= 25; i++) {
      _seats.add(
        ParkingSeat(
          id: 'EV${i - 20}',
          floor: 1,
          position: i,
          vehicleType: VehicleType.ev,
          isAvailable: true,
          pricePerHour: widget.parkingSpot.price + 1.0,
          features: ['EV Charging', 'Premium'],
        ),
      );
    }

    // Floor 2 - Large vehicles
    for (int i = 26; i <= 35; i++) {
      _seats.add(
        ParkingSeat(
          id: 'B${i - 25}',
          floor: 2,
          position: i,
          vehicleType: VehicleType.suv,
          isAvailable: i % 4 != 0,
          pricePerHour: widget.parkingSpot.price + 2.0,
          features: ['Large Spot', 'Easy Access'],
        ),
      );
    }

    // Floor 2 - Motorcycle spots
    for (int i = 36; i <= 40; i++) {
      _seats.add(
        ParkingSeat(
          id: 'M${i - 35}',
          floor: 2,
          position: i,
          vehicleType: VehicleType.motorcycle,
          isAvailable: true,
          pricePerHour: widget.parkingSpot.price * 0.5,
          features: ['Motorcycle Only'],
        ),
      );
    }
  }

  void _calculatePrice() {
    if (_selectedSeat != null) {
      _totalPrice = _selectedSeat!.pricePerHour * _duration;
    } else {
      _totalPrice = widget.parkingSpot.price * _duration;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1B3A),
      appBar: AppBar(
        title: const Text('Book Parking Spot'),
        backgroundColor: const Color(0xFF1A4D7A),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Parking Spot Info Card
          _buildParkingInfoCard(),

          // Booking Controls
          _buildBookingControls(),

          // Seat Selection Section
          Expanded(child: _buildSeatSelectionGrid()),

          // Booking Summary & Action
          _buildBookingSummary(),
        ],
      ),
    );
  }

  Widget _buildParkingInfoCard() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A4D7A),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.blue.shade800,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.local_parking,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.parkingSpot.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.parkingSpot.address,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _buildInfoChip(
                      Icons.local_parking,
                      "${widget.parkingSpot.availableSpots} spots available",
                    ),
                    const SizedBox(width: 8),
                    _buildInfoChip(
                      Icons.star,
                      widget.parkingSpot.rating.toString(),
                    ),
                  ],
                ),
              ],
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
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildBookingControls() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A4D7A),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          // Vehicle Type Selection
          _buildVehicleTypeSelector(),
          const SizedBox(height: 16),

          // Date and Time Selection
          _buildDateTimeSelector(),
          const SizedBox(height: 16),

          // Duration Selection
          _buildDurationSelector(),
        ],
      ),
    );
  }

  Widget _buildVehicleTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Vehicle Type',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children:
                VehicleType.values.map((type) {
                  final isSelected = _selectedVehicle == type;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedVehicle = type;
                        _selectedSeat =
                            null; // Reset selection when vehicle changes
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isSelected
                                ? Colors.blue.shade600
                                : Colors.blue.shade900,
                        borderRadius: BorderRadius.circular(12),
                        border:
                            isSelected
                                ? Border.all(color: Colors.white, width: 2)
                                : null,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _getVehicleIcon(type),
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _getVehicleLabel(type),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildDateTimeSelector() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Date',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _selectDate,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade900,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        DateFormat('MMM dd, yyyy').format(_selectedDate),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Time',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _selectTime,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade900,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.access_time,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_selectedStartTime.format(context)} - ${_selectedEndTime.format(context)}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDurationSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Duration',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: _duration.toDouble(),
                min: 1,
                max: 24,
                divisions: 23,
                label: '$_duration hours',
                onChanged: (value) {
                  setState(() {
                    _duration = value.toInt();
                    _selectedEndTime = TimeOfDay(
                      hour: _selectedStartTime.hour + _duration,
                      minute: _selectedStartTime.minute,
                    );
                    _calculatePrice();
                  });
                },
                activeColor: Colors.blue.shade400,
                inactiveColor: Colors.blue.shade800,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.blue.shade900,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$_duration hrs',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSeatSelectionGrid() {
    final filteredSeats =
        _seats.where((seat) => seat.vehicleType == _selectedVehicle).toList();
    final floors =
        filteredSeats.map((seat) => seat.floor).toSet().toList()..sort();

    return Column(
      children: [
        // Floor Selector
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children:
                  floors.map((floor) {
                    return Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade900,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Floor $floor',
                        style: const TextStyle(color: Colors.white),
                      ),
                    );
                  }).toList(),
            ),
          ),
        ),

        // Seat Grid
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.8,
            ),
            itemCount: filteredSeats.length,
            itemBuilder: (context, index) {
              final seat = filteredSeats[index];
              return _buildSeatBox(seat);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSeatBox(ParkingSeat seat) {
    final isSelected = _selectedSeat?.id == seat.id;
    final isAvailable = seat.isAvailable;

    return GestureDetector(
      onTap:
          isAvailable
              ? () {
                setState(() {
                  _selectedSeat = isSelected ? null : seat;
                  _calculatePrice();
                });
              }
              : null,
      child: Container(
        decoration: BoxDecoration(
          color: _getSeatColor(seat, isSelected),
          borderRadius: BorderRadius.circular(12),
          border: isSelected ? Border.all(color: Colors.white, width: 3) : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 5,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _getVehicleIcon(seat.vehicleType),
              color: Colors.white,
              size: 24,
            ),
            const SizedBox(height: 8),
            Text(
              seat.id,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '\$${seat.pricePerHour}/hr',
              style: TextStyle(
                color: Colors.white.withOpacity(0.8),
                fontSize: 10,
              ),
            ),
            if (!isAvailable) ...[
              const SizedBox(height: 4),
              const Icon(Icons.block, color: Colors.red, size: 12),
            ],
            if (seat.features.isNotEmpty) ...[
              const SizedBox(height: 4),
              Icon(Icons.star, color: Colors.yellow.shade600, size: 10),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBookingSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A4D7A),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Selected Spot:',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
              Text(
                _selectedSeat?.id ?? 'Not selected',
                style: TextStyle(
                  color: _selectedSeat != null ? Colors.green : Colors.orange,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Duration:',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
              Text(
                '$_duration hours',
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Price:',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '\$$_totalPrice',
                style: const TextStyle(
                  color: Colors.green,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _selectedSeat != null ? _confirmBooking : null,
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    _selectedSeat != null ? Colors.green : Colors.grey,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'CONFIRM BOOKING',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getSeatColor(ParkingSeat seat, bool isSelected) {
    if (!seat.isAvailable) return Colors.red.shade800;
    if (isSelected) return Colors.green.shade600;

    switch (seat.vehicleType) {
      case VehicleType.car:
        return Colors.blue.shade600;
      case VehicleType.suv:
        return Colors.orange.shade600;
      case VehicleType.ev:
        return Colors.green.shade600;
      case VehicleType.motorcycle:
        return Colors.purple.shade600;
    }
  }

  IconData _getVehicleIcon(VehicleType type) {
    switch (type) {
      case VehicleType.car:
        return Icons.directions_car;
      case VehicleType.suv:
        return Icons.local_shipping;
      case VehicleType.ev:
        return Icons.electric_car;
      case VehicleType.motorcycle:
        return Icons.motorcycle;
    }
  }

  String _getVehicleLabel(VehicleType type) {
    switch (type) {
      case VehicleType.car:
        return 'Car';
      case VehicleType.suv:
        return 'SUV/Truck';
      case VehicleType.ev:
        return 'EV';
      case VehicleType.motorcycle:
        return 'Motorcycle';
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime() async {
    final TimeOfDay? pickedStart = await showTimePicker(
      context: context,
      initialTime: _selectedStartTime,
    );

    if (pickedStart != null) {
      final TimeOfDay? pickedEnd = await showTimePicker(
        context: context,
        initialTime: _selectedEndTime,
      );

      if (pickedEnd != null) {
        setState(() {
          _selectedStartTime = pickedStart;
          _selectedEndTime = pickedEnd;
          _duration = _calculateDuration(pickedStart, pickedEnd);
          _calculatePrice();
        });
      }
    }
  }

  int _calculateDuration(TimeOfDay start, TimeOfDay end) {
    final startMinutes = start.hour * 60 + start.minute;
    final endMinutes = end.hour * 60 + end.minute;
    final durationMinutes = endMinutes - startMinutes;
    return (durationMinutes / 60).ceil();
  }

  void _confirmBooking() {
    if (_selectedSeat != null) {
      showDialog(
        context: context,
        builder:
            (context) => AlertDialog(
              backgroundColor: const Color(0xFF1A4D7A),
              title: const Text(
                'Confirm Booking',
                style: TextStyle(color: Colors.white),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Spot: ${_selectedSeat!.id}',
                    style: const TextStyle(color: Colors.white),
                  ),
                  Text(
                    'Vehicle: ${_getVehicleLabel(_selectedVehicle)}',
                    style: const TextStyle(color: Colors.white),
                  ),
                  Text(
                    'Date: ${DateFormat('MMM dd, yyyy').format(_selectedDate)}',
                    style: const TextStyle(color: Colors.white),
                  ),
                  Text(
                    'Time: ${_selectedStartTime.format(context)} - ${_selectedEndTime.format(context)}',
                    style: const TextStyle(color: Colors.white),
                  ),
                  Text(
                    'Total: \$$_totalPrice',
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _showBookingSuccess();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                  ),
                  child: const Text(
                    'Confirm',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
      );
    }
  }

  void _showBookingSuccess() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Booking confirmed for ${_selectedSeat!.id}!'),
        backgroundColor: Colors.green,
      ),
    );

    // Navigate back after success
    Future.delayed(const Duration(seconds: 2), () {
      Navigator.pop(context);
    });
  }
}

// Data Models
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

// Update your ParkingSpot class to include the booking navigation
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

// Update the navigation in your home screen
void _navigateToParkingDetail(ParkingSpot spot, BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => ParkingBookingScreen(parkingSpot: spot),
    ),
  );
}
