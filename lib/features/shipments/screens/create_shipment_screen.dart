import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

import '../../dashboard/widgets/dashboard_drawer.dart';
import '../../../shared/widgets/custom_selection_field.dart';
import '../services/shipment_request_service.dart';

class CreateShipmentScreen extends StatefulWidget {
  const CreateShipmentScreen({super.key});

  @override
  State<CreateShipmentScreen> createState() =>
      _CreateShipmentScreenState();
}

class _CreateShipmentScreenState extends State<CreateShipmentScreen> {
  final _formKey = GlobalKey<FormState>();

  final _pickupAddressController = TextEditingController();
  final _recipientNameController = TextEditingController();
  final _recipientPhoneController = TextEditingController();
  final _deliveryAddressController = TextEditingController();
  final _weightController = TextEditingController();
  final _lengthController = TextEditingController();
  final _widthController = TextEditingController();
  final _heightController = TextEditingController();
  final _notesController = TextEditingController();

  static const Color _primary = Color(0xFFF15A00);
  static const Color _secondary = Color(0xFFFF8500);
  static const Color _background = Color(0xFFF8F9FB);
  static const Color _dark = Color(0xFF20242C);
  static const Color _muted = Color(0xFF858B98);
  static const Color _border = Color(0xFFE8EAF0);
  static const Color _success = Color(0xFF16A36A);
  static const Color _error = Color(0xFFE54848);

  // Destination accent (origin keeps the brand orange)
  static const Color _destColor = Color(0xFF2563EB);



  String _originCountry = 'Saudi Arabia';
  String _originCity = 'Riyadh';

  String _destinationCountry = 'United Arab Emirates';
  String _destinationCity = 'Dubai';

  // GCC dial code of the recipient (follows the destination country)
  String _phoneCountry = 'United Arab Emirates';

  String _parcelType = 'Documents';
  String _deliveryType = 'Standard';

  // Payment responsibility
  String _paymentResponsibility = 'Sender';

  // Selected map coordinates
  LatLng? _pickupCoordinates;
  LatLng? _deliveryCoordinates;

  DateTime? _preferredDate;
  bool _isSubmitting = false;

  // Price estimate shown before the request is sent (total only)
  Map<String, dynamic>? _quote;
  bool _isQuoting = false;
  Timer? _quoteTimer;
  int _quoteRequestId = 0;
  String _lastQuoteKey = '';

  @override
  void initState() {
    super.initState();

    for (final controller in [
      _weightController,
      _lengthController,
      _widthController,
      _heightController,
    ]) {
      controller.addListener(_scheduleQuote);
    }
  }

  // Waits for the user to stop typing, then asks the server for the price.
  void _scheduleQuote() {
    _quoteTimer?.cancel();
    _quoteTimer = Timer(
      const Duration(milliseconds: 600),
      _refreshQuote,
    );
  }

  Future<void> _refreshQuote() async {
    final weight = double.tryParse(_weightController.text.trim());

    if (weight == null || weight <= 0) {
      _lastQuoteKey = '';
      if (mounted) {
        setState(() {
          _quote = null;
          _isQuoting = false;
        });
      }
      return;
    }

    final payload = <String, dynamic>{
      'origin_country': _originCountry,
      'destination_country': _destinationCountry,
      'destination_city': _destinationCity,
      'weight': weight,
      'length': double.tryParse(_lengthController.text.trim()),
      'width': double.tryParse(_widthController.text.trim()),
      'height': double.tryParse(_heightController.text.trim()),
    };

    final key = payload.toString();
    if (key == _lastQuoteKey) return;
    _lastQuoteKey = key;

    final requestId = ++_quoteRequestId;
    if (mounted) setState(() => _isQuoting = true);

    final result = await ShipmentRequestService.instance.getQuote(payload);

    // Ignore the answer if the form changed while waiting.
    if (!mounted || requestId != _quoteRequestId) return;

    setState(() {
      _quote = result;
      _isQuoting = false;
    });
  }

  @override
  void dispose() {
    _quoteTimer?.cancel();
    _pickupAddressController.dispose();
    _recipientNameController.dispose();
    _recipientPhoneController.dispose();
    _deliveryAddressController.dispose();
    _weightController.dispose();
    _lengthController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // NAVIGATION
  // --------------------------------------------------

  void _handleDrawerNavigation(String item) {
    Navigator.of(context).pop();

    const routes = {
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

    if (route == null || route == '/create-shipment') {
      return;
    }

    context.go(route);
  }

  Future<void> _handleLogout() async {
    const storage = FlutterSecureStorage();
    await storage.deleteAll();

    if (!mounted) return;

    context.go('/login');
  }

  void _onNavigationTap(int index) {
    HapticFeedback.selectionClick();

    const routes = [
      '/home',
      '/shipments',
      '/create-shipment',
      '/support',
      '/profile',
    ];

    if (index < 0 || index >= routes.length || index == 2) {
      return;
    }

    context.go(routes[index]);
  }

  // --------------------------------------------------
  // COUNTRY AND CITY DATA
  // --------------------------------------------------

  static const List<String> _countries = [
    'United Arab Emirates',
    'Saudi Arabia',
    'Qatar',
    'Oman',
    'Bahrain',
    'Kuwait',
  ];

  // GCC calling codes and national number length (without leading 0)
  static const Map<String, Map<String, dynamic>> _gccPhone = {
    'United Arab Emirates': {'dial': '+971', 'flag': '🇦🇪', 'length': 9},
    'Saudi Arabia': {'dial': '+966', 'flag': '🇸🇦', 'length': 9},
    'Qatar': {'dial': '+974', 'flag': '🇶🇦', 'length': 8},
    'Oman': {'dial': '+968', 'flag': '🇴🇲', 'length': 8},
    'Bahrain': {'dial': '+973', 'flag': '🇧🇭', 'length': 8},
    'Kuwait': {'dial': '+965', 'flag': '🇰🇼', 'length': 8},
  };

  String get _dialCode => _gccPhone[_phoneCountry]!['dial'] as String;
  String get _dialFlag => _gccPhone[_phoneCountry]!['flag'] as String;
  int get _phoneLength => _gccPhone[_phoneCountry]!['length'] as int;

  List<String> _citiesForCountry(String country) {
    switch (country) {
      case 'Saudi Arabia':
        return [
          'Riyadh',
          'Jeddah',
          'Dammam',
          'Mecca',
          'Medina',
        ];

      case 'Qatar':
        return [
          'Doha',
          'Al Wakrah',
          'Al Rayyan',
          'Lusail',
        ];

      case 'Oman':
        return [
          'Muscat',
          'Salalah',
          'Sohar',
          'Nizwa',
        ];

      case 'Bahrain':
        return [
          'Manama',
          'Riffa',
          'Muharraq',
          'Hamad Town',
        ];

      case 'Kuwait':
        return [
          'Kuwait City',
          'Hawalli',
          'Salmiya',
          'Farwaniya',
        ];

      default:
        return [
          'Dubai',
          'Abu Dhabi',
          'Sharjah',
          'Ajman',
          'Ras Al Khaimah',
          'Fujairah',
          'Umm Al Quwain',
        ];
    }
  }

  // --------------------------------------------------
  // MAP INITIAL POSITIONS
  // --------------------------------------------------

  LatLng _coordinatesForCity(String city) {
    const cityCoordinates = {
      'Riyadh': LatLng(24.7136, 46.6753),
      'Jeddah': LatLng(21.4858, 39.1925),
      'Dammam': LatLng(26.4207, 50.0888),
      'Mecca': LatLng(21.3891, 39.8579),
      'Medina': LatLng(24.5247, 39.5692),
      'Doha': LatLng(25.2854, 51.5310),
      'Al Wakrah': LatLng(25.1659, 51.5976),
      'Al Rayyan': LatLng(25.2919, 51.4244),
      'Lusail': LatLng(25.4200, 51.4900),
      'Muscat': LatLng(23.5880, 58.3829),
      'Salalah': LatLng(17.0194, 54.0897),
      'Sohar': LatLng(24.3643, 56.7468),
      'Nizwa': LatLng(22.9333, 57.5333),
      'Manama': LatLng(26.2285, 50.5860),
      'Riffa': LatLng(26.1300, 50.5550),
      'Muharraq': LatLng(26.2572, 50.6119),
      'Hamad Town': LatLng(26.1128, 50.5139),
      'Kuwait City': LatLng(29.3759, 47.9774),
      'Hawalli': LatLng(29.3328, 48.0286),
      'Salmiya': LatLng(29.3339, 48.0761),
      'Farwaniya': LatLng(29.2775, 47.9586),
      'Dubai': LatLng(25.2048, 55.2708),
      'Abu Dhabi': LatLng(24.4539, 54.3773),
      'Sharjah': LatLng(25.3463, 55.4209),
      'Ajman': LatLng(25.4052, 55.5136),
      'Ras Al Khaimah': LatLng(25.7895, 55.9432),
      'Fujairah': LatLng(25.1288, 56.3265),
      'Umm Al Quwain': LatLng(25.5647, 55.5533),
    };

    return cityCoordinates[city] ??
        const LatLng(25.2048, 55.2708);
  }

  // --------------------------------------------------
  // MAP PICKER
  // --------------------------------------------------

  Future<void> _selectAddressOnMap({
    required bool isPickup,
  }) async {
    final initialPosition = _coordinatesForCity(
      isPickup ? _originCity : _destinationCity,
    );

    final result = await Navigator.of(context).push<MapLocation>(
      MaterialPageRoute(
        builder: (_) => MapLocationPickerScreen(
          initialPosition: initialPosition,
        ),
      ),
    );

    if (!mounted || result == null) return;

    setState(() {
      if (isPickup) {
        _pickupAddressController.text = result.address;
        _pickupCoordinates = result.coordinates;
      } else {
        _deliveryAddressController.text = result.address;
        _deliveryCoordinates = result.coordinates;
      }
    });
  }

  // --------------------------------------------------
  // ADDRESS FIELD
  // --------------------------------------------------

  Widget _buildAddressField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    required bool isPickup,
    bool showMapPicker = true,
  }) {
    final coordinates =
        isPickup ? _pickupCoordinates : _deliveryCoordinates;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTextField(
          label: label,
          hint: hint,
          controller: controller,
          icon: icon,
          validator: _requiredValidator,
          maxLines: 2,
          onChanged: (_) {
            if (isPickup) {
              _pickupCoordinates = null;
            } else {
              _deliveryCoordinates = null;
            }
          },
        ),
        if (showMapPicker) const SizedBox(height: 9),
        if (showMapPicker)
        InkWell(
          onTap: () => _selectAddressOnMap(isPickup: isPickup),
          borderRadius: BorderRadius.circular(11),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 11,
            ),
            decoration: BoxDecoration(
              color: _primary.withOpacity(0.045),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: _primary.withOpacity(0.18),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.map_outlined,
                  color: _primary,
                  size: 18,
                ),
                const SizedBox(width: 9),
                const Expanded(
                  child: Text(
                    'Select location on map',
                    style: TextStyle(
                      color: _primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (coordinates != null)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: _success,
                    size: 17,
                  )
                else
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: _primary,
                    size: 13,
                  ),
              ],
            ),
          ),
        ),
        if (showMapPicker && coordinates != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                size: 12,
                color: _success,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Location selected: ${coordinates.latitude.toStringAsFixed(5)}, ${coordinates.longitude.toStringAsFixed(5)}',
                  style: const TextStyle(
                    color: _success,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  // --------------------------------------------------
  // VALIDATION
  // --------------------------------------------------

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }

    return null;
  }

  String? _phoneValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }

    var digits = value.replaceAll(RegExp(r'\D'), '');

    // Accept a leading 0 typed by the user (e.g. 050 123 4567)
    if (digits.startsWith('0')) digits = digits.substring(1);

    if (digits.length != _phoneLength) {
      return 'Enter $_phoneLength digits for $_dialCode';
    }

    return null;
  }

  String? _numberValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }

    final number = double.tryParse(value);

    if (number == null || number <= 0) {
      return 'Enter a valid positive number';
    }

    return null;
  }

  String? _optionalNumberValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    final number = double.tryParse(value);

    if (number == null || number <= 0) {
      return 'Enter a valid positive number';
    }

    return null;
  }

  // --------------------------------------------------
  // DATE PICKER
  // --------------------------------------------------

  Future<void> _selectDate() async {
    final now = DateTime.now();

    final selected = await showDatePicker(
      context: context,
      initialDate: _preferredDate ??
          now.add(const Duration(days: 1)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 60)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: _dark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (selected != null) {
      setState(() => _preferredDate = selected);
    }
  }

  // --------------------------------------------------
  // REQUEST DATA
  // --------------------------------------------------

  // Prepared for the future Laravel API integration.
  // The current submit action remains a frontend simulation.

  String _fullRecipientPhone() {
    var digits =
        _recipientPhoneController.text.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('0')) digits = digits.substring(1);
    return '$_dialCode$digits';
  }

  Map<String, dynamic> _buildRequestPayload() {
    return {
      'origin_country': _originCountry,
      'origin_city': _originCity,
      'pickup_address': _pickupAddressController.text.trim(),
      'pickup_latitude': _pickupCoordinates?.latitude,
      'pickup_longitude': _pickupCoordinates?.longitude,

      'destination_country': _destinationCountry,
      'destination_city': _destinationCity,
      'delivery_address': _deliveryAddressController.text.trim(),
      'delivery_latitude': _deliveryCoordinates?.latitude,
      'delivery_longitude': _deliveryCoordinates?.longitude,

      'recipient_name': _recipientNameController.text.trim(),
      'recipient_phone': _fullRecipientPhone(),
      'recipient_phone_country_code': _dialCode,

      'package_type': _parcelType,
      'weight': double.tryParse(_weightController.text.trim()),
      'length': double.tryParse(_lengthController.text.trim()),
      'width': double.tryParse(_widthController.text.trim()),
      'height': double.tryParse(_heightController.text.trim()),

      'delivery_type': _deliveryType.toLowerCase(),
      'preferred_pickup_date':
          _preferredDate?.toIso8601String().split('T').first,

      'payment_responsibility':
          _paymentResponsibility.toLowerCase(),

      'notes': _notesController.text.trim(),
    };
  }

  // --------------------------------------------------
  // SUBMIT REQUEST
  // --------------------------------------------------

  Future<void> _submitRequest() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_preferredDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select a preferred pickup date.',
          ),
          backgroundColor: _error,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final created = await ShipmentRequestService.instance
          .createRequest(_buildRequestPayload());

      if (!mounted) return;

      setState(() => _isSubmitting = false);

      _showSuccessDialog(created['reference']?.toString() ?? '');
    } catch (e) {
      if (!mounted) return;

      setState(() => _isSubmitting = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: _error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showSuccessDialog(String reference) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: _success.withOpacity(0.10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: _success,
                    size: 43,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Request Submitted!',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: _dark,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Your shipment request has been submitted successfully. Our team will review it and update you shortly.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.6,
                    color: _muted,
                  ),
                ),
                if (reference.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: _primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      reference,
                      style: const TextStyle(
                        color: _primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      context.go('/shipments');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: const Text(
                      'View My Shipments',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --------------------------------------------------
  // MAIN SCREEN
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      drawer: DashboardDrawer(
        customerName: 'Soumaya',
        customerEmail: 'soumaya@example.com',
        initials: 'S',
        activeItem: 'Create Shipment',
        onItemSelected: _handleDrawerNavigation,
        onLogout: _handleLogout,
      ),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        leading: Builder(
          builder: (context) => IconButton(
            onPressed: () => Scaffold.of(context).openDrawer(),
            icon: const Icon(
              Icons.menu_rounded,
              color: _dark,
            ),
          ),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Create Request',
              style: TextStyle(
                color: _dark,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Ship something new',
              style: TextStyle(
                color: _muted,
                fontSize: 11,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => context.go('/notifications'),
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: _dark,
            ),
          ),
          const SizedBox(width: 5),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: _border,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildIntroCard(),
              const SizedBox(height: 24),

              _buildSectionTitle(
                '01',
                'Shipment Route',
                'Where should your shipment go?',
                Icons.route_rounded,
              ),
              const SizedBox(height: 14),
              _buildRouteSection(),

              const SizedBox(height: 26),

              _buildSectionTitle(
                '02',
                'Recipient Information',
                'Who will receive this shipment?',
                Icons.person_outline_rounded,
              ),
              const SizedBox(height: 14),
              _buildRecipientSection(),

              const SizedBox(height: 26),

              _buildSectionTitle(
                '03',
                'Package Details',
                'Tell us about your package.',
                Icons.inventory_2_outlined,
              ),
              const SizedBox(height: 14),
              _buildPackageSection(),

              const SizedBox(height: 26),

              _buildSectionTitle(
                '04',
                'Delivery Preferences',
                'Choose your preferred service.',
                Icons.local_shipping_outlined,
              ),
              const SizedBox(height: 14),
              _buildDeliverySection(),

              const SizedBox(height: 26),

              _buildSectionTitle(
                '05',
                'Payment Responsibility',
                'Who will pay for this shipment?',
                Icons.payment_rounded,
              ),
              const SizedBox(height: 14),
              _buildPaymentSection(),

              const SizedBox(height: 26),

              _buildSectionTitle(
                '06',
                'Additional Instructions',
                'Anything else we should know?',
                Icons.edit_note_rounded,
              ),
              const SizedBox(height: 14),
              _buildNotesSection(),

              const SizedBox(height: 24),
              _buildPriceEstimate(),
              const SizedBox(height: 16),
              _buildNotice(),
              const SizedBox(height: 24),

              _buildSubmitButton(),
              const SizedBox(height: 12),

              const Center(
                child: Text(
                  'By submitting, you agree to our shipping terms and conditions.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    color: _muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  // --------------------------------------------------
  // INTRO CARD
  // --------------------------------------------------

  Widget _buildIntroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_primary, _secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _primary.withOpacity(0.20),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ready to ship?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Complete the details below and let X10 handle your shipment request.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.88),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.17),
              borderRadius: BorderRadius.circular(19),
            ),
            child: const Icon(
              Icons.local_shipping_rounded,
              size: 34,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // SECTION TITLE
  // --------------------------------------------------

  Widget _buildSectionTitle(
    String number,
    String title,
    String subtitle,
    IconData icon,
  ) {
    return Row(
      children: [
        Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: _primary.withOpacity(0.09),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: _primary, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _dark,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: _muted,
                ),
              ),
            ],
          ),
        ),
        Text(
          number,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: _primary.withOpacity(0.7),
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // ROUTE SECTION
  // --------------------------------------------------

  Widget _buildRouteSection() {
    return Column(
      children: [
        _buildRouteCard(
          color: _primary,
          tag: 'FROM',
          title: 'Origin',
          subtitle: 'Pickup location',
          icon: Icons.trip_origin_rounded,
          children: [
            CustomSelectionField(
              label: 'Origin Country',
              hint: 'Select origin country',
              value: _originCountry,
              leadingIcon: Icons.public_rounded,
              options: _countries
                  .map(
                    (country) => SelectionOption(
                      label: country,
                      icon: Icons.location_on_outlined,
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _originCountry = value;
                  _originCity = _citiesForCountry(value).first;
                  _pickupCoordinates = null;
                  _pickupAddressController.clear();
                });
                _scheduleQuote();
              },
            ),
            const SizedBox(height: 15),
            CustomSelectionField(
              label: 'Origin City',
              hint: 'Select origin city',
              value: _originCity,
              leadingIcon: Icons.location_city_rounded,
              options: _citiesForCountry(_originCountry)
                  .map(
                    (city) => SelectionOption(
                      label: city,
                      icon: Icons.location_on_outlined,
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _originCity = value;
                  _pickupCoordinates = null;
                });
              },
            ),
            const SizedBox(height: 15),
            // Map selection is available for the pickup address only.
            _buildAddressField(
              label: 'Pickup Address',
              hint: 'Enter complete pickup address',
              controller: _pickupAddressController,
              icon: Icons.home_outlined,
              isPickup: true,
            ),
          ],
        ),

        // Connector between origin and destination
        SizedBox(
          height: 46,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 2,
                height: 14,
                color: _border,
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_primary, _destColor],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: _destColor.withOpacity(0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.south_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 2,
                height: 14,
                color: _border,
              ),
            ],
          ),
        ),

        _buildRouteCard(
          color: _destColor,
          tag: 'TO',
          title: 'Destination',
          subtitle: 'Delivery location',
          icon: Icons.flag_rounded,
          children: [
            CustomSelectionField(
              label: 'Destination Country',
              hint: 'Select destination country',
              value: _destinationCountry,
              leadingIcon: Icons.flag_rounded,
              options: _countries
                  .map(
                    (country) => SelectionOption(
                      label: country,
                      icon: Icons.location_on_outlined,
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _destinationCountry = value;
                  _destinationCity = _citiesForCountry(value).first;
                  _deliveryCoordinates = null;
                  _deliveryAddressController.clear();
                  _phoneCountry = value;
                });
                _scheduleQuote();
              },
            ),
            const SizedBox(height: 15),
            CustomSelectionField(
              label: 'Destination City',
              hint: 'Select destination city',
              value: _destinationCity,
              leadingIcon: Icons.location_on_outlined,
              options: _citiesForCountry(_destinationCountry)
                  .map(
                    (city) => SelectionOption(
                      label: city,
                      icon: Icons.location_city_outlined,
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _destinationCity = value;
                  _deliveryCoordinates = null;
                });
                _scheduleQuote();
              },
            ),
            const SizedBox(height: 15),
            // Manual address only: no map selection for the destination.
            _buildAddressField(
              label: 'Delivery Address',
              hint: 'Enter recipient delivery address',
              controller: _deliveryAddressController,
              icon: Icons.place_outlined,
              isPickup: false,
              showMapPicker: false,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRouteCard({
    required Color color,
    required String tag,
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.28)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.07),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              color: color.withOpacity(0.09),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: color,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      tag,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: children),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // RECIPIENT SECTION
  // --------------------------------------------------

  Widget _buildRecipientSection() {
    return _buildCard(
      child: Column(
        children: [
          _buildTextField(
            label: 'Recipient Full Name',
            hint: 'Enter recipient name',
            controller: _recipientNameController,
            icon: Icons.person_outline_rounded,
            validator: _requiredValidator,
          ),
          const SizedBox(height: 15),
          _buildPhoneField(),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // PHONE FIELD (GCC COUNTRY CODES)
  // --------------------------------------------------

  Future<void> _pickPhoneCountry() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: _border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Select country code',
                style: TextStyle(
                  color: _dark,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              ..._gccPhone.entries.map((entry) {
                final isSelected = entry.key == _phoneCountry;

                return ListTile(
                  leading: Text(
                    entry.value['flag'] as String,
                    style: const TextStyle(fontSize: 24),
                  ),
                  title: Text(
                    entry.key,
                    style: const TextStyle(
                      color: _dark,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        entry.value['dial'] as String,
                        style: TextStyle(
                          color: isSelected ? _primary : _muted,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (isSelected) ...[
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.check_circle_rounded,
                          color: _primary,
                          size: 18,
                        ),
                      ],
                    ],
                  ),
                  onTap: () => Navigator.pop(sheetContext, entry.key),
                );
              }),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );

    if (selected != null && mounted) {
      setState(() => _phoneCountry = selected);
    }
  }

  Widget _buildPhoneField() {
    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recipient Phone Number',
          style: TextStyle(
            color: _dark,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _recipientPhoneController,
          validator: _phoneValidator,
          keyboardType: TextInputType.phone,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')),
            LengthLimitingTextInputFormatter(14),
          ],
          style: const TextStyle(
            color: _dark,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: '50 000 0000',
            hintStyle: const TextStyle(
              color: Color(0xFFADB2BC),
              fontSize: 11,
            ),
            prefixIcon: InkWell(
              onTap: _pickPhoneCountry,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_dialFlag, style: const TextStyle(fontSize: 19)),
                    const SizedBox(width: 6),
                    Text(
                      _dialCode,
                      style: const TextStyle(
                        color: _dark,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: _muted,
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    Container(width: 1, height: 22, color: _border),
                  ],
                ),
              ),
            ),
            filled: true,
            fillColor: _background,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 14,
            ),
            border: border(_border),
            enabledBorder: border(_border),
            focusedBorder: border(_primary, 1.4),
            errorBorder: border(_error),
            focusedErrorBorder: border(_error, 1.4),
            errorStyle: const TextStyle(fontSize: 10),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'GCC numbers only. The code follows the destination country.',
          style: TextStyle(color: _muted, fontSize: 9),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // PACKAGE SECTION
  // --------------------------------------------------

  Widget _buildPackageSection() {
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CustomSelectionField(
            label: 'Package Type',
            hint: 'Select package type',
            value: _parcelType,
            leadingIcon: Icons.inventory_2_outlined,
            options: const [
              SelectionOption(
                label: 'Documents',
                subtitle: 'Letters, contracts and paperwork',
                icon: Icons.description_outlined,
              ),
              SelectionOption(
                label: 'Electronics',
                subtitle: 'Phones, computers and accessories',
                icon: Icons.devices_outlined,
              ),
              SelectionOption(
                label: 'Clothing',
                subtitle: 'Clothes, shoes and accessories',
                icon: Icons.checkroom_outlined,
              ),
              SelectionOption(
                label: 'Personal Items',
                subtitle: 'Personal belongings',
                icon: Icons.shopping_bag_outlined,
              ),
              SelectionOption(
                label: 'Food & Gifts',
                subtitle: 'Gifts and permitted food items',
                icon: Icons.card_giftcard_outlined,
              ),
              SelectionOption(
                label: 'Other',
                subtitle: 'Other package categories',
                icon: Icons.category_outlined,
              ),
            ],
            onChanged: (value) {
              setState(() => _parcelType = value);
            },
          ),

          const SizedBox(height: 15),

          _buildTextField(
            label: 'Package Weight (kg)',
            hint: 'e.g. 2.5',
            controller: _weightController,
            icon: Icons.scale_outlined,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            validator: _numberValidator,
          ),

          const SizedBox(height: 17),

          const Text(
            'Package Dimensions (cm)',
            style: TextStyle(
              color: _dark,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: _buildDimensionField(
                  'Length',
                  _lengthController,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _buildDimensionField(
                  'Width',
                  _widthController,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _buildDimensionField(
                  'Height',
                  _heightController,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDimensionField(
    String label,
    TextEditingController controller,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: _muted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 7),
        TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
          ),
          validator: _optionalNumberValidator,
          style: const TextStyle(
            fontSize: 12,
            color: _dark,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: '0',
            suffixText: 'cm',
            suffixStyle: const TextStyle(
              color: _muted,
              fontSize: 9,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 13,
            ),
            filled: true,
            fillColor: _background,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: _border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: _border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(
                color: _primary,
                width: 1.5,
              ),
            ),
            errorStyle: const TextStyle(fontSize: 9),
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // DELIVERY PREFERENCES
  // --------------------------------------------------

  Widget _buildDeliverySection() {
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Preferred Delivery Service',
            style: TextStyle(
              color: _dark,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 12),

          _buildDeliveryOption(
            title: 'Standard Delivery',
            subtitle: 'Cost-effective delivery option',
            description: 'Regular processing',
            value: 'Standard',
            icon: Icons.local_shipping_outlined,
          ),

          const SizedBox(height: 10),

          _buildDeliveryOption(
            title: 'Express Delivery',
            subtitle: 'Priority shipment request',
            description: 'Faster processing',
            value: 'Express',
            icon: Icons.bolt_rounded,
          ),

          const SizedBox(height: 18),

          const Text(
            'Preferred Pickup Date',
            style: TextStyle(
              color: _dark,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 9),

          InkWell(
            onTap: _selectDate,
            borderRadius: BorderRadius.circular(13),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 15,
              ),
              decoration: BoxDecoration(
                color: _background,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: _border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_month_outlined,
                    color: _primary,
                    size: 20,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      _preferredDate == null
                          ? 'Select your preferred date'
                          : '${_preferredDate!.day.toString().padLeft(2, '0')}/${_preferredDate!.month.toString().padLeft(2, '0')}/${_preferredDate!.year}',
                      style: TextStyle(
                        color: _preferredDate == null
                            ? _muted
                            : _dark,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: _muted,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'This is your preferred date. Actual collection will be confirmed by X10.',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryOption({
    required String title,
    required String subtitle,
    required String description,
    required String value,
    required IconData icon,
  }) {
    final selected = _deliveryType == value;

    return InkWell(
      onTap: () {
        setState(() => _deliveryType = value);
      },
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: selected
              ? _primary.withOpacity(0.055)
              : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? _primary : _border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: selected
                    ? _primary.withOpacity(0.12)
                    : _background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: selected ? _primary : _muted,
                size: 21,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _dark,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: const TextStyle(
                      color: _primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? _primary : _muted,
              size: 21,
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // PAYMENT RESPONSIBILITY
  // --------------------------------------------------

  Widget _buildPaymentSection() {
    return _buildCard(
      child: Column(
        children: [
          _buildPaymentOption(
            title: 'Sender',
            subtitle: 'I will pay for this shipment.',
            description: 'The person requesting the shipment pays.',
            icon: Icons.person_outline_rounded,
            value: 'Sender',
          ),
          const SizedBox(height: 10),
          _buildPaymentOption(
            title: 'Recipient',
            subtitle: 'The recipient will pay.',
            description: 'The person receiving the parcel pays.',
            icon: Icons.person_pin_circle_outlined,
            value: 'Recipient',
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentOption({
    required String title,
    required String subtitle,
    required String description,
    required IconData icon,
    required String value,
  }) {
    final selected = _paymentResponsibility == value;

    return InkWell(
      onTap: () {
        setState(() => _paymentResponsibility = value);
      },
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: selected
              ? _primary.withOpacity(0.055)
              : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? _primary : _border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: selected
                    ? _primary.withOpacity(0.12)
                    : _background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: selected ? _primary : _muted,
                size: 21,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _dark,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: _dark,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 9,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? _primary : _muted,
              size: 21,
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // ADDITIONAL NOTES
  // --------------------------------------------------

  Widget _buildNotesSection() {
    return _buildCard(
      child: _buildTextField(
        label: 'Special Instructions (Optional)',
        hint: 'Add any special handling instructions or additional information...',
        controller: _notesController,
        icon: Icons.notes_rounded,
        maxLines: 4,
      ),
    );
  }

  // --------------------------------------------------
  // NOTICE
  // --------------------------------------------------

  // --------------------------------------------------
  // PRICE ESTIMATE
  // --------------------------------------------------

  Widget _buildPriceEstimate() {
    final quote = _quote;
    final total = quote?['total'];
    final currency = quote?['currency']?.toString() ?? 'AED';

    String value;
    String caption;

    if (_isQuoting) {
      value = '...';
      caption = 'Calculating the price...';
    } else if (_weightController.text.trim().isEmpty) {
      value = '--';
      caption = 'Enter the package weight to see the estimated price.';
    } else if (quote != null && quote['available'] == true && total is num) {
      value = '${total.toStringAsFixed(2)} $currency';
      caption = 'The final price is confirmed once your request is reviewed.';
    } else {
      value = 'On request';
      caption = quote?['message']?.toString() ??
          'The price will be confirmed after review.';
    }

    return _buildCard(
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.payments_outlined,
              color: _primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Estimated price',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    color: _dark,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  caption,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotice() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6EE),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _primary.withOpacity(0.13),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: _primary,
            size: 21,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Your request will be reviewed by the X10 team. Pickup and delivery arrangements will be confirmed after approval.',
              style: TextStyle(
                color: _dark.withOpacity(0.85),
                fontSize: 11,
                height: 1.55,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // SUBMIT BUTTON
  // --------------------------------------------------

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _submitRequest,
        style: ElevatedButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _primary.withOpacity(0.6),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        child: _isSubmitting
            ? const SizedBox(
                width: 23,
                height: 23,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.send_rounded, size: 18),
                  SizedBox(width: 10),
                  Text(
                    'Submit Shipment Request',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, size: 17),
                ],
              ),
      ),
    );
  }

  // --------------------------------------------------
  // TEXT FIELD
  // --------------------------------------------------

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _dark,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          maxLines: maxLines,
          onChanged: onChanged,
          style: const TextStyle(
            color: _dark,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: Color(0xFFADB2BC),
              fontSize: 11,
              fontWeight: FontWeight.w400,
            ),
            prefixIcon: Padding(
              padding: EdgeInsets.only(
                bottom: maxLines > 1 ? 35 : 0,
              ),
              child: Icon(
                icon,
                color: _muted,
                size: 19,
              ),
            ),
            alignLabelWithHint: true,
            filled: true,
            fillColor: _background,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: _primary,
                width: 1.4,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _error),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: _error,
                width: 1.4,
              ),
            ),
            errorStyle: const TextStyle(fontSize: 10),
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // COMMON CARD
  // --------------------------------------------------

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.018),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  // --------------------------------------------------
  // BOTTOM NAVIGATION
  // --------------------------------------------------

  Widget _buildBottomNavigation() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: _border),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 9,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                icon: Icons.home_outlined,
                label: 'Home',
                index: 0,
              ),
              _buildNavItem(
                icon: Icons.inventory_2_outlined,
                label: 'Shipments',
                index: 1,
              ),
              _buildNavItem(
                icon: Icons.add_circle_rounded,
                label: 'Create',
                index: 2,
              ),
              _buildNavItem(
                icon: Icons.support_agent_rounded,
                label: 'Support',
                index: 3,
              ),
              _buildNavItem(
                icon: Icons.person_outline_rounded,
                label: 'Profile',
                index: 4,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required int index,
  }) {
    final selected = index == 2;

    return Expanded(
      child: InkWell(
        onTap: () => _onNavigationTap(index),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 22,
                color: selected ? _primary : _muted,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: selected
                      ? FontWeight.w800
                      : FontWeight.w500,
                  color: selected ? _primary : _muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==================================================
// MAP LOCATION MODEL
// ==================================================

class MapLocation {
  final String address;
  final LatLng coordinates;

  const MapLocation({
    required this.address,
    required this.coordinates,
  });
}

// ==================================================
// GOOGLE MAP LOCATION PICKER SCREEN
// ==================================================

class MapLocationPickerScreen extends StatefulWidget {
  final LatLng initialPosition;

  const MapLocationPickerScreen({
    super.key,
    required this.initialPosition,
  });

  @override
  State<MapLocationPickerScreen> createState() =>
      _MapLocationPickerScreenState();
}

class _MapLocationPickerScreenState
    extends State<MapLocationPickerScreen> {
  static const Color _primary = Color(0xFFF15A00);
  static const Color _dark = Color(0xFF20242C);
  static const Color _muted = Color(0xFF858B98);
  static const Color _border = Color(0xFFE8EAF0);

    final Geocoding _geocoding = Geocoding();

  GoogleMapController? _mapController;

  late LatLng _selectedPosition;

  String _selectedAddress = 'Move the map or tap to select a location';

  bool _isLoadingAddress = false;
  bool _isGettingLocation = false;
  bool _hasSelectedLocation = false;

  @override
  void initState() {
    super.initState();
    _selectedPosition = widget.initialPosition;
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // MAP TAP
  // --------------------------------------------------

  Future<void> _onMapTap(LatLng position) async {
    setState(() {
      _selectedPosition = position;
      _hasSelectedLocation = true;
      _selectedAddress = 'Getting address...';
    });

    await _getAddressFromCoordinates(position);
  }

  // --------------------------------------------------
  // REVERSE GEOCODING
  // --------------------------------------------------


Future<void> _getAddressFromCoordinates(
  LatLng position,
) async {
  setState(() => _isLoadingAddress = true);

  try {
    final placemarks = await _geocoding.placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );

    if (!mounted) return;

    if (placemarks.isNotEmpty) {
      final place = placemarks.first;

      final addressParts = [
        place.name,
        place.street,
        place.subLocality,
        place.locality,
        place.administrativeArea,
        place.postalCode,
        place.country,
      ]
          .where(
            (part) => part != null && part.trim().isNotEmpty,
          )
          .map((part) => part!.trim())
          .toSet()
          .toList();

      setState(() {
        _selectedAddress = addressParts.isNotEmpty
            ? addressParts.join(', ')
            : '${position.latitude}, ${position.longitude}';

        _isLoadingAddress = false;
      });
    } else {
      setState(() {
        _selectedAddress =
            '${position.latitude}, ${position.longitude}';
        _isLoadingAddress = false;
      });
    }
  } catch (e) {
    if (!mounted) return;

    setState(() {
      _selectedAddress =
          '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
      _isLoadingAddress = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Could not retrieve the address. GPS coordinates are available.',
        ),
      ),
    );
  }
}


  // --------------------------------------------------
  // CURRENT LOCATION
  // --------------------------------------------------

  Future<void> _goToCurrentLocation() async {
    setState(() => _isGettingLocation = true);

    try {
      final serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        throw Exception('Location services are disabled.');
      }

      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        throw Exception('Location permission was denied.');
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception(
          'Location permission is permanently denied. Enable it in your device settings.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;

      final newPosition = LatLng(
        position.latitude,
        position.longitude,
      );

      setState(() {
        _selectedPosition = newPosition;
        _hasSelectedLocation = true;
      });

      await _mapController?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: newPosition,
            zoom: 17,
          ),
        ),
      );

      await _getAddressFromCoordinates(newPosition);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isGettingLocation = false);
      }
    }
  }

  // --------------------------------------------------
  // CONFIRM LOCATION
  // --------------------------------------------------

  void _confirmLocation() {
    if (!_hasSelectedLocation || _isLoadingAddress) {
      return;
    }

    Navigator.of(context).pop(
      MapLocation(
        address: _selectedAddress,
        coordinates: _selectedPosition,
      ),
    );
  }

  // --------------------------------------------------
  // BUILD
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: _dark,
          ),
        ),
        title: const Text(
          'Select Location',
          style: TextStyle(
            color: _dark,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(
            height: 1,
            color: _border,
          ),
        ),
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: widget.initialPosition,
              zoom: 13,
            ),
            onMapCreated: (controller) {
              _mapController = controller;
            },
            onTap: _onMapTap,
            markers: {
              if (_hasSelectedLocation)
                Marker(
                  markerId: const MarkerId('selected_location'),
                  position: _selectedPosition,
                  icon: BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueOrange,
                  ),
                ),
            },
            myLocationEnabled: false,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
          ),

          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.10),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.touch_app_rounded,
                    color: _primary,
                    size: 20,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Tap anywhere on the map to select your address.',
                      style: TextStyle(
                        color: _dark,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          Positioned(
            right: 16,
            bottom: 205,
            child: Material(
              color: Colors.white,
              elevation: 4,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: _isGettingLocation
                    ? null
                    : _goToCurrentLocation,
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: _isGettingLocation
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _primary,
                          ),
                        )
                      : const Icon(
                          Icons.my_location_rounded,
                          color: _primary,
                          size: 22,
                        ),
                ),
              ),
            ),
          ),

          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(
                18,
                18,
                18,
                24,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(22),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x18000000),
                    blurRadius: 18,
                    offset: Offset(0, -5),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Selected Address',
                      style: TextStyle(
                        color: _dark,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8F9FB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            color: _primary,
                            size: 19,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: _isLoadingAddress
                                ? const Text(
                                    'Getting address...',
                                    style: TextStyle(
                                      color: _muted,
                                      fontSize: 11,
                                    ),
                                  )
                                : Text(
                                    _selectedAddress,
                                    style: const TextStyle(
                                      color: _dark,
                                      fontSize: 11,
                                      height: 1.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed:
                            _hasSelectedLocation &&
                                    !_isLoadingAddress
                                ? _confirmLocation
                                : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primary,
                          disabledBackgroundColor:
                              _primary.withOpacity(0.35),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              size: 18,
                            ),
                            SizedBox(width: 9),
                            Text(
                              'Use This Location',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}