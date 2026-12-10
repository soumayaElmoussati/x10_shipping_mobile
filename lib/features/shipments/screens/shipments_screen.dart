import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../dashboard/widgets/dashboard_drawer.dart';
import '../services/shipment_request_service.dart';

// ============================================================
// SHIPMENT MODEL
// ============================================================

class Shipment {
  final String id;
  final String trackingNumber;
  final String recipient;
  final String phone;
  final String origin;
  final String destination;
  final String date;
  final String estimatedDelivery;
  final String carrier;
  final String status;
  final String packageType;
  final String weight;
  final String description;
  final double progress;

  const Shipment({
    required this.id,
    required this.trackingNumber,
    required this.recipient,
    required this.phone,
    required this.origin,
    required this.destination,
    required this.date,
    required this.estimatedDelivery,
    required this.carrier,
    required this.status,
    required this.packageType,
    required this.weight,
    required this.description,
    required this.progress,
  });

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static String _formatDate(dynamic value) {
    final date = DateTime.tryParse('$value')?.toLocal();
    if (date == null) return '-';
    return '${_months[date.month - 1]} ${date.day}, ${date.year}';
  }

  static String _num(dynamic v) {
    final n = double.tryParse('$v');
    if (n == null) return '';
    return n == n.roundToDouble() ? n.toInt().toString() : n.toString();
  }

  /// Builds a shipment from the Laravel API (shipment_requests).
  factory Shipment.fromApi(Map<String, dynamic> json) {
    final isAssigned = json['status'] == 'assigned';

    final phone = '${json['recipient_phone'] ?? ''}';
    final code = '${json['recipient_phone_country_code'] ?? ''}';
    final carrier = json['carrier'];

    final dims = [json['length'], json['width'], json['height']]
        .map(_num)
        .where((e) => e.isNotEmpty)
        .toList();

    final notes = '${json['notes'] ?? ''}'.trim();

    return Shipment(
      id: '${json['id']}',
      trackingNumber: '${json['reference']}',
      recipient: '${json['recipient_name'] ?? ''}',
      phone: phone.startsWith('+') ? phone : '$code $phone'.trim(),
      origin: '${json['origin_city']}, ${json['origin_country']}',
      destination:
          '${json['destination_city']}, ${json['destination_country']}',
      date: _formatDate(json['created_at']),
      estimatedDelivery: 'Pending confirmation',
      carrier: carrier is Map && carrier['name'] != null
          ? '${carrier['name']}'
          : 'Not assigned',
      status: isAssigned ? 'Assigned' : 'New Request',
      packageType: '${json['package_type'] ?? ''}',
      weight: '${_num(json['weight'])} kg',
      description: notes.isNotEmpty
          ? notes
          : (dims.isNotEmpty ? '${dims.join(' x ')} cm' : '-'),
      progress: isAssigned ? 0.40 : 0.15,
    );
  }
}

// ============================================================
// MY SHIPMENTS SCREEN
// ============================================================

class ShipmentsScreen extends StatefulWidget {
  const ShipmentsScreen({super.key});

  @override
  State<ShipmentsScreen> createState() => _ShipmentsScreenState();
}

class _ShipmentsScreenState extends State<ShipmentsScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _selectedFilter = 'All';

  final List<String> _filters = [
    'All',
    'New Request',
    'Assigned',
  ];

  List<Shipment> _shipments = [];
  Map<String, int> _stats = {
    'total': 0,
    'new_request': 0,
    'assigned': 0,
  };

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData({bool showLoader = true}) async {
    if (showLoader) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final results = await Future.wait([
        ShipmentRequestService.instance.getMyRequests(),
        ShipmentRequestService.instance.getStats(),
      ]);

      if (!mounted) return;

      setState(() {
        _shipments = (results[0] as List<Map<String, dynamic>>)
            .map(Shipment.fromApi)
            .toList();
        _stats = results[1] as Map<String, int>;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  // ==========================================================
  // FILTERING
  // ==========================================================

  List<Shipment> get _filteredShipments {
    final query = _searchController.text.trim().toLowerCase();

    return _shipments.where((shipment) {
      final matchesFilter = _selectedFilter == 'All' ||
          shipment.status == _selectedFilter;

      final matchesSearch =
          shipment.trackingNumber.toLowerCase().contains(query) ||
          shipment.recipient.toLowerCase().contains(query) ||
          shipment.origin.toLowerCase().contains(query) ||
          shipment.destination.toLowerCase().contains(query);

      return matchesFilter && matchesSearch;
    }).toList();
  }

  int _countStatus(String status) {
    return _shipments.where((s) => s.status == status).length;
  }

  // ==========================================================
  // COLORS
  // ==========================================================

  static const Color _dark = Color(0xFF20242C);
  static const Color _muted = Color(0xFF858B98);
  static const Color _border = Color(0xFFE8EAF0);
  static const Color _pageBackground = Color(0xFFF8F9FB);
  static const Color _orange = Color(0xFFF15A00);
  static const Color _green = Color(0xFF16A36A);
  static const Color _blue = Color(0xFF3488D8);
  static const Color _yellow = Color(0xFFF0A020);
  static const Color _red = Color(0xFFE54848);

  Color _statusColor(String status) {
    switch (status) {
      case 'New Request':
        return _yellow;
      case 'Assigned':
        return _blue;
      default:
        return _muted;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'New Request':
        return Icons.fiber_new_rounded;
      case 'Assigned':
        return Icons.assignment_ind_outlined;
      default:
        return Icons.inventory_2_outlined;
    }
  }

  // ==========================================================
  // DRAWER NAVIGATION
  // ==========================================================

void _handleDrawerNavigation(String item) {
  final routes = {
    'Dashboard': '/home',
    'My Shipments': '/shipments',
    'Create Shipment': '/create-shipment',
    'Track Shipments': '/shipments',
    'Notifications': '/notifications',
    'My Profile': '/profile',
    'My Support Tickets': '/support',
    'Settings': '/settings',
    'About X10': '/about',
  };

  final route = routes[item];

  if (route != null) {
    Navigator.pop(context);
    if (route != '/shipments') {
      context.go(route);
    }
  }
}

  Future<void> _handleLogout() async {
    const storage = FlutterSecureStorage();

    await storage.delete(key: 'auth_token');
    await storage.delete(key: 'user_role');

    if (!mounted) return;
    context.go('/login');
  }

  // ==========================================================
  // SHIPMENT DETAILS
  // ==========================================================

  void _showShipmentDetails(Shipment shipment) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(26),
        ),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          minChildSize: 0.55,
          maxChildSize: 0.95,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 5,
                      decoration: BoxDecoration(
                        color: _border,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 23),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Shipment Details',
                        style: TextStyle(
                          color: _dark,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      _statusBadge(shipment.status),
                    ],
                  ),

                  const SizedBox(height: 18),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF4ED),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 43,
                          height: 43,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.qr_code_2_rounded,
                            color: _orange,
                            size: 25,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Tracking Number',
                                style: TextStyle(
                                  color: _muted,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                shipment.trackingNumber,
                                style: const TextStyle(
                                  color: _dark,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(
                                text: shipment.trackingNumber,
                              ),
                            );
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text('Tracking number copied.'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.copy_rounded,
                            color: _orange,
                            size: 19,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 23),

                  const Text(
                    'Shipment Progress',
                    style: TextStyle(
                      color: _dark,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),

                  _buildTrackingTimeline(shipment),

                  const SizedBox(height: 24),

                  const Text(
                    'Delivery Route',
                    style: TextStyle(
                      color: _dark,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 15),

                  _routeRow(
                    Icons.radio_button_checked_rounded,
                    'Origin',
                    shipment.origin,
                    _blue,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 11),
                    child: Container(
                      width: 1.5,
                      height: 27,
                      color: _border,
                    ),
                  ),
                  _routeRow(
                    Icons.location_on_rounded,
                    'Destination',
                    shipment.destination,
                    _orange,
                  ),

                  const SizedBox(height: 24),

                  const Text(
                    'Recipient Information',
                    style: TextStyle(
                      color: _dark,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 13),

                  _informationRow(
                    Icons.person_outline_rounded,
                    'Recipient',
                    shipment.recipient,
                  ),
                  _informationRow(
                    Icons.phone_outlined,
                    'Phone Number',
                    shipment.phone,
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'Package Information',
                    style: TextStyle(
                      color: _dark,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 13),

                  _informationRow(
                    Icons.inventory_2_outlined,
                    'Package Type',
                    shipment.packageType,
                  ),
                  _informationRow(
                    Icons.scale_outlined,
                    'Weight',
                    shipment.weight,
                  ),
                  _informationRow(
                    Icons.description_outlined,
                    'Description',
                    shipment.description,
                  ),
                  _informationRow(
                    Icons.local_shipping_outlined,
                    'Delivery Company',
                    shipment.carrier,
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'Important Dates',
                    style: TextStyle(
                      color: _dark,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 13),

                  _informationRow(
                    Icons.calendar_today_outlined,
                    'Request Date',
                    shipment.date,
                  ),
                  _informationRow(
                    Icons.event_available_outlined,
                    'Estimated Delivery',
                    shipment.estimatedDelivery,
                  ),

                  const SizedBox(height: 20),

                ],
              ),
            );
          },
        );
      },
    );
  }

  // ==========================================================
  // TIMELINE
  // ==========================================================

  Widget _buildTrackingTimeline(Shipment shipment) {
    final steps = [
      'Request Created',
      'Assigned to Carrier',
      'Picked Up',
      'In Transit',
      'Delivered',
    ];

    final int activeStep = shipment.status == 'Assigned' ? 1 : 0;

    return Column(
      children: List.generate(steps.length, (index) {
        final isCompleted = index <= activeStep;
        final isLast = index == steps.length - 1;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 25,
              child: Column(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: isCompleted ? _orange : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isCompleted ? _orange : _border,
                        width: 1.5,
                      ),
                    ),
                    child: isCompleted
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 14,
                          )
                        : null,
                  ),
                  if (!isLast)
                    Container(
                      width: 2,
                      height: 29,
                      color: index < activeStep ? _orange : _border,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 3, bottom: 27),
                child: Text(
                  steps[index],
                  style: TextStyle(
                    color: isCompleted ? _dark : _muted,
                    fontSize: 12,
                    fontWeight:
                        isCompleted ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
            if (index == activeStep)
              const Text(
                'Current',
                style: TextStyle(
                  color: _orange,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        );
      }),
    );
  }

  // ==========================================================
  // DETAIL HELPERS
  // ==========================================================

  Widget _routeRow(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Row(
      children: [
        Icon(icon, color: color, size: 23),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  color: _dark,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _informationRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        children: [
          Icon(icon, color: _muted, size: 18),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: _dark,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String status) {
    final color = _statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _statusIcon(status),
            size: 12,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            status,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // STAT CARD
  // ==========================================================

  Widget _buildStatCard({
    required String title,
    required int count,
    required Color color,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 11,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: _border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 31,
              height: 31,
              decoration: BoxDecoration(
                color: color.withOpacity(0.10),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: color, size: 17),
            ),
            const SizedBox(height: 11),
            Text(
              count.toString().padLeft(2, '0'),
              style: const TextStyle(
                color: _dark,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _muted,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // SHIPMENT CARD
  // ==========================================================

  Widget _buildShipmentCard(Shipment shipment) {
    final statusColor = _statusColor(shipment.status);

    return InkWell(
      onTap: () => _showShipmentDetails(shipment),
      borderRadius: BorderRadius.circular(17),
      child: Container(
        margin: const EdgeInsets.only(bottom: 13),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: _border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row
            Row(
              children: [
                Container(
                  width: 39,
                  height: 39,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF2E9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.inventory_2_outlined,
                    color: _orange,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shipment.trackingNumber,
                        style: const TextStyle(
                          color: _dark,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        shipment.date,
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                _statusBadge(shipment.status),
              ],
            ),

            const SizedBox(height: 17),

            // Route
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    const Icon(
                      Icons.circle,
                      size: 10,
                      color: _blue,
                    ),
                    Container(
                      height: 31,
                      width: 1.5,
                      color: _border,
                    ),
                    const Icon(
                      Icons.location_on_rounded,
                      size: 15,
                      color: _orange,
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'FROM',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        shipment.origin,
                        style: const TextStyle(
                          color: _dark,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'TO',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        shipment.destination,
                        style: const TextStyle(
                          color: _dark,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Progress
            if (shipment.status != 'Cancelled') ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Shipment Progress',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 10,
                    ),
                  ),
                  Text(
                    '${(shipment.progress * 100).round()}%',
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: shipment.progress,
                  minHeight: 6,
                  backgroundColor: const Color(0xFFF0F1F4),
                  valueColor: AlwaysStoppedAnimation(statusColor),
                ),
              ),
              const SizedBox(height: 15),
            ],

            const Divider(color: _border, height: 1),

            const SizedBox(height: 12),

            // Bottom row
            Row(
              children: [
                const Icon(
                  Icons.person_outline_rounded,
                  size: 15,
                  color: _muted,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    shipment.recipient,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const Text(
                  'View Details',
                  style: TextStyle(
                    color: _orange,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 3),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 14,
                  color: _orange,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // MAIN BUILD
  // ==========================================================

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shipments = _filteredShipments;

    return Scaffold(
      backgroundColor: _pageBackground,

      // Same sidebar drawer as Dashboard and Support.
      drawer: Drawer(
        width: MediaQuery.of(context).size.width * 0.82,
        child: DashboardDrawer(
          customerName: 'Soumaya',
          customerEmail: 'soumaya@example.com',
          initials: 'S',
          activeItem: 'My Shipments',
          onItemSelected: _handleDrawerNavigation,
          onLogout: _handleLogout,
        ),
      ),

      // Same header structure.
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleSpacing: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My Shipments',
              style: TextStyle(
                color: _dark,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Manage and track your deliveries',
              style: TextStyle(
                color: _muted,
                fontSize: 10,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => context.push('/notifications'),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  color: _dark,
                  size: 25,
                ),
                Positioned(
                  right: 1,
                  top: 1,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _orange,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
        ],
      ),

      // Body
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          color: _orange,
          onRefresh: () => _loadData(showLoader: false),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
            children: [
              // Page introduction
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your Deliveries',
                          style: TextStyle(
                            color: _dark,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Keep track of all your shipment requests.',
                          style: TextStyle(
                            color: _muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: () => context.push('/create-shipment'),
                    icon: const Icon(Icons.add_rounded, size: 17),
                    label: const Text(
                      'New Shipment',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _orange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 21),

              // Summary
              const Text(
                'Shipment Overview',
                style: TextStyle(
                  color: _dark,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  _buildStatCard(
                    title: 'Total',
                    count: _stats['total'] ?? 0,
                    color: _orange,
                    icon: Icons.inventory_2_outlined,
                  ),
                  const SizedBox(width: 9),
                  _buildStatCard(
                    title: 'New Request',
                    count: _stats['new_request'] ?? 0,
                    color: _yellow,
                    icon: Icons.fiber_new_rounded,
                  ),
                  const SizedBox(width: 9),
                  _buildStatCard(
                    title: 'Assigned',
                    count: _stats['assigned'] ?? 0,
                    color: _blue,
                    icon: Icons.assignment_ind_outlined,
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Search title
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'All Shipments',
                    style: TextStyle(
                      color: _dark,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${shipments.length} results',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 13),

              // Search field
              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search tracking number, recipient...',
                  hintStyle: const TextStyle(
                    color: _muted,
                    fontSize: 11,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: _muted,
                    size: 21,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: _muted,
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 13),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: _border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: _border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(
                      color: _orange,
                      width: 1.3,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Status filters
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _filters.map((filter) {
                    final selected = _selectedFilter == filter;

                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(filter),
                        selected: selected,
                        onSelected: (_) {
                          setState(() => _selectedFilter = filter);
                        },
                        selectedColor: _orange,
                        backgroundColor: Colors.white,
                        showCheckmark: false,
                        side: BorderSide(
                          color: selected ? _orange : _border,
                        ),
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : _muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 17),

              // Shipments list
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 45),
                  child: Center(
                    child: CircularProgressIndicator(color: _orange),
                  ),
                )
              else if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(color: _border),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        size: 40,
                        color: _muted,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: _dark,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: _loadData,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Try again'),
                        style: TextButton.styleFrom(
                          foregroundColor: _orange,
                        ),
                      ),
                    ],
                  ),
                )
              else if (shipments.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 35,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(color: _border),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.inventory_2_outlined,
                        size: 43,
                        color: _muted,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'No shipments found',
                        style: TextStyle(
                          color: _dark,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Create your first shipment request, or change your search or filter.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...shipments.map(_buildShipmentCard),
            ],
          ),
        ),
      ),

      // Same bottom navigation as Dashboard and Support.
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 1,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: _orange,
        unselectedItemColor: _muted,
        selectedFontSize: 10,
        unselectedFontSize: 10,
        elevation: 12,
        onTap: (index) {
          const routes = [
            '/home',
            '/shipments',
            '/create-shipment',
            '/support',
            '/profile',
          ];

          if (index != 1) {
            context.go(routes[index]);
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_outlined),
            activeIcon: Icon(Icons.inventory_2_rounded),
            label: 'Shipments',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline_rounded, size: 25),
            activeIcon: Icon(Icons.add_circle_rounded, size: 25),
            label: 'Create',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.headset_mic_outlined),
            activeIcon: Icon(Icons.headset_mic_rounded),
            label: 'Support',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}