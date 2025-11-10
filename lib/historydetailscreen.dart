import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:parking_user/dashboard_screen.dart';
import 'package:parking_user/payment_success_screen.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class HistoryDetailScreen extends StatefulWidget {
  final HistoryItem historyItem;
  final String userId;

  const HistoryDetailScreen({
    Key? key,
    required this.historyItem,
    required this.userId,
  }) : super(key: key);

  @override
  State<HistoryDetailScreen> createState() => _HistoryDetailScreenState();
}

class _HistoryDetailScreenState extends State<HistoryDetailScreen> {
  late Razorpay _razorpay;
  bool _isPaymentInProgress = false;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    setState(() {
      _isPaymentInProgress = false;
    });

    // Navigate to success screen
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => PaymentSuccessScreen(
              paymentId: response.paymentId!,
              amount: widget.historyItem.amount.abs(),
              description: widget.historyItem.title,
            ),
      ),
    ).then((success) async {
      if (success == true) {
        // Update payment status after success animation
        await _updatePaymentStatus(response.paymentId!);

        // Force refresh the dashboard data
        _refreshDashboardData();
      }
    });
  }

  Future<void> _updatePaymentStatus(String paymentId) async {
    try {
      // Update Firestore to mark as paid
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .collection('history')
          .doc(widget.historyItem.id)
          .update({
            'paymentStatus': 'completed',
            'paymentId': paymentId,
            'paidAt': FieldValue.serverTimestamp(),
          });

      print('Payment status updated successfully in Firestore');
    } catch (e) {
      print('Error updating payment status: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Payment successful but update failed: $e"),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  void _refreshDashboardData() {
    // This will trigger a refresh when we return to dashboard
    // You can use various methods:

    // Method 1: Using Navigator pop with result
    // Navigator.pop(context, true);

    // Method 2: Using callback (if you passed it)
    // widget.onPaymentSuccess?.call();

    // Method 3: The dashboard will refresh automatically when it becomes visible
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    setState(() {
      _isPaymentInProgress = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Payment Failed: ${response.code} - ${response.message}"),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    setState(() {
      _isPaymentInProgress = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("External Wallet: ${response.walletName}"),
        backgroundColor: Colors.blue,
      ),
    );
  }

  void _openRazorpayCheckout() {
    setState(() {
      _isPaymentInProgress = true;
    });

    var options = {
      'key': 'rzp_test_1DP5mmOlF5G5ag', // Replace with your actual Razorpay key
      'amount': (widget.historyItem.amount * 100).toInt(), // Amount in paise
      'name': 'Parking App',
      'description': widget.historyItem.title,
      'prefill': {
        'contact': '8888888888', // You can get this from user profile
        'email': 'user@example.com', // You can get this from user profile
      },
      'theme': {'color': '#0F1B3A'},
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      setState(() {
        _isPaymentInProgress = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: ${e.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _formatDateTime(DateTime date) {
    return "${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    final isEarning = widget.historyItem.amount > 0;
    final needsPayment =
        widget.historyItem.amount < 0 &&
        widget.historyItem.type != 'refund'; // Adjust this condition as needed

    return Scaffold(
      backgroundColor: const Color(0xFF0F1B3A),
      appBar: AppBar(
        title: const Text('Transaction Details'),
        backgroundColor: const Color(0xFF1A4D7A),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    isEarning ? Colors.green.shade800 : Colors.blue.shade800,
                    isEarning ? Colors.green.shade600 : Colors.blue.shade600,
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Icon(
                    isEarning ? Icons.arrow_upward : Icons.arrow_downward,
                    color: Colors.white,
                    size: 40,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.historyItem.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    widget.historyItem.description,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 15),
                  Text(
                    "₹${widget.historyItem.amount.abs().toStringAsFixed(2)}",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    isEarning ? "Earned" : "Paid",
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Details Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1A4D7A),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Transaction Details",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),
                  _buildDetailRow(
                    Icons.category,
                    "Type",
                    widget.historyItem.type,
                  ),
                  _buildDetailRow(
                    Icons.calendar_today,
                    "Date",
                    _formatDateTime(widget.historyItem.date),
                  ),
                  _buildDetailRow(
                    Icons.receipt,
                    "Transaction ID",
                    widget.historyItem.id,
                  ),
                  if (widget.historyItem.type == 'rental')
                    _buildDetailRow(
                      Icons.local_parking,
                      "Service",
                      "Parking Rental",
                    ),
                  if (widget.historyItem.type == 'extension')
                    _buildDetailRow(
                      Icons.timer,
                      "Service",
                      "Parking Time Extension",
                    ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Payment Button (only show for payments that need to be made)
            if (needsPayment && !_isPaymentInProgress)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _openRazorpayCheckout,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Text(
                    "Pay with Razorpay",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

            if (_isPaymentInProgress)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      ),
                      SizedBox(width: 10),
                      Text(
                        "Processing Payment...",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Support Info
            if (needsPayment)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: Text(
                  "Having trouble with payment? Contact support.",
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue.shade300, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
