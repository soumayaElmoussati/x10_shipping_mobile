
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../services/support_ticket_service.dart';
import '../models/support_ticket.dart';
import '../../dashboard/widgets/dashboard_drawer.dart';

class SupportTicketsScreen extends StatefulWidget {
  const SupportTicketsScreen({super.key});

  @override
  State<SupportTicketsScreen> createState() =>
      _SupportTicketsScreenState();
}

class _SupportTicketsScreenState extends State<SupportTicketsScreen> {
  // --------------------------------------------------
  // DASHBOARD STYLE
  // --------------------------------------------------

  static const String _customerName = 'Soumaya El Moussati';
  static const String _customerEmail = 'soumaya@example.com';
  static const String _customerInitials = 'SE';

  static const Color orange = Color(0xFFF15A00);
  static const Color orangeLight = Color(0xFFFF8500);
  static const Color background = Color(0xFFF8F9FB);
  static const Color text = Color(0xFF20242C);
  static const Color muted = Color(0xFF858B98);
  static const Color border = Color(0xFFE8EAF0);

  // --------------------------------------------------
  // STATE
  // --------------------------------------------------

  final SupportTicketService _ticketService =
      SupportTicketService();

  final TextEditingController _searchController =
      TextEditingController();

  List<SupportTicket> _tickets = [];

  bool _isLoading = true;
  String _selectedFilter = 'All';
  String _activeDrawerItem = 'My Support Tickets';

  int _selectedIndex = 3;

  int get _totalTickets => _tickets.length;

  int get _openTickets => _tickets
      .where((ticket) => _statusOf(ticket) == 'open')
      .length;

  int get _pendingTickets => _tickets
      .where((ticket) => _statusOf(ticket) == 'pending')
      .length;

  int get _resolvedTickets => _tickets
      .where((ticket) => _statusOf(ticket) == 'resolved')
      .length;

  @override
  void initState() {
    super.initState();
    _loadTickets();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // DATA
  // --------------------------------------------------

  Future<void> _loadTickets() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final result = await _ticketService.getMyTickets();

      if (!mounted) return;

      setState(() {
        _tickets = result;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  String _statusOf(SupportTicket ticket) {
    return ticket.status.toString().toLowerCase();
  }

  List<SupportTicket> get _filteredTickets {
    final query = _searchController.text.trim().toLowerCase();

    return _tickets.where((ticket) {
      final status = _statusOf(ticket);

      final matchesFilter = switch (_selectedFilter) {
        'Open' => status == 'open',
        'Pending' => status == 'pending',
        'Resolved' => status == 'resolved',
        'Closed' => status == 'closed',
        _ => true,
      };

      final matchesSearch =
          query.isEmpty ||
          ticket.subject.toLowerCase().contains(query) ||
          ticket.reference.toLowerCase().contains(query);

      return matchesFilter && matchesSearch;
    }).toList();
  }

  // --------------------------------------------------
  // NAVIGATION - SAME AS DASHBOARD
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
      'Saved Addresses': '/addresses',
      'Shipment History': '/shipments',
      'Customer Support': '/support',
      'My Support Tickets': '/support',
      'Help Center': '/support',
      'Settings': '/settings',
      'About X10': '/about',
    };

    final route = routes[item];

    if (route == null) return;

    if (route == '/support') {
      setState(() {
        _selectedIndex = 3;
        _activeDrawerItem = item;
      });
      return;
    }

    context.go(route);
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'Sign Out',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 18,
              color: text,
            ),
          ),
          content: const Text(
            'Are you sure you want to sign out of your X10 Shipping account?',
            style: TextStyle(
              color: muted,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE54848),
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: const Text('Sign out'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    await AppConstants.storage.delete(key: 'auth_token');
    await AppConstants.storage.delete(key: 'user_role');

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

    if (index < 0 || index >= routes.length) return;

    setState(() => _selectedIndex = index);

    if (index == 3) return;

    context.go(routes[index]);
  }

  // --------------------------------------------------
  // BUILD
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      drawer: DashboardDrawer(
        customerName: _customerName,
        customerEmail: _customerEmail,
        initials: _customerInitials,
        activeItem: _activeDrawerItem,
        onItemSelected: _handleDrawerNavigation,
        onLogout: _confirmLogout,
      ),

      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: orange,
          onRefresh: _loadTickets,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildHeader()
                        .animate()
                        .fadeIn(duration: 450.ms)
                        .slideY(begin: -0.08, end: 0),

                    const SizedBox(height: 27),

                    _buildPageHeading(),

                    const SizedBox(height: 20),

                    _buildStatistics(),

                    const SizedBox(height: 27),

                    _buildCreateTicketBanner(),

                    const SizedBox(height: 26),

                    _buildSearchField(),

                    const SizedBox(height: 17),

                    _buildFilters(),

                    const SizedBox(height: 20),

                    _buildTicketsHeader(),

                    const SizedBox(height: 14),

                    if (_isLoading)
                      _buildLoading()
                    else if (_filteredTickets.isEmpty)
                      _buildEmptyState()
                    else
                      ..._filteredTickets
                          .asMap()
                          .entries
                          .map((entry) {
                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: 13,
                          ),
                          child: _buildTicketCard(entry.value)
                              .animate()
                              .fadeIn(
                                delay: (100 + entry.key * 70).ms,
                              )
                              .slideY(begin: 0.06, end: 0),
                        );
                      }),

                    const SizedBox(height: 15),

                    _buildHelpBanner(),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateTicketDialog,
        backgroundColor: orange,
        foregroundColor: Colors.white,
        elevation: 5,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New Ticket',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),

      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  // --------------------------------------------------
  // HEADER - SAME AS DASHBOARD
  // --------------------------------------------------

  Widget _buildHeader() {
    return Row(
      children: [
        Builder(
          builder: (context) => GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              Scaffold.of(context).openDrawer();
            },
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: border),
              ),
              child: const Icon(
                Icons.menu_rounded,
                color: text,
                size: 23,
              ),
            ),
          ),
        ),

        const SizedBox(width: 10),

        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [orange, orangeLight],
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: orange.withOpacity(0.20),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            Icons.local_shipping_rounded,
            color: Colors.white,
            size: 22,
          ),
        ),

        const SizedBox(width: 9),

        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'X10 SHIPPING',
                style: TextStyle(
                  color: text,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.4,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Votre logistique, simplifiée.',
                style: TextStyle(
                  color: muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),

        _buildNotificationButton(),

        const SizedBox(width: 9),

        GestureDetector(
          onTap: () => _onNavigationTap(4),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFFFE9DB),
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFFFFD4BB),
              ),
            ),
            child: const Center(
              child: Text(
                'SE',
                style: TextStyle(
                  color: orange,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationButton() {
    return GestureDetector(
      onTap: () => context.go('/notifications'),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(
              Icons.notifications_none_rounded,
              color: text,
              size: 23,
            ),
            Positioned(
              top: 9,
              right: 9,
              child: Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: orange,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // PAGE HEADING
  // --------------------------------------------------

  Widget _buildPageHeading() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Support Tickets',
                style: TextStyle(
                  color: text,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Manage your requests and get assistance',
                style: TextStyle(
                  color: muted,
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: const Color(0xFFFFF0E7),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.support_agent_rounded,
            color: orange,
            size: 24,
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // STATISTICS
  // --------------------------------------------------

  Widget _buildStatistics() {
    final items = [
      _TicketStatistic(
        'Total',
        _totalTickets,
        Icons.confirmation_number_outlined,
        orange,
        const Color(0xFFFFF0E7),
      ),
      _TicketStatistic(
        'Open',
        _openTickets,
        Icons.mark_email_unread_outlined,
        const Color(0xFF3488D8),
        const Color(0xFFEAF3FF),
      ),
      _TicketStatistic(
        'Pending',
        _pendingTickets,
        Icons.schedule_rounded,
        const Color(0xFFF0A020),
        const Color(0xFFFFF5E4),
      ),
      _TicketStatistic(
        'Resolved',
        _resolvedTickets,
        Icons.check_circle_outline_rounded,
        const Color(0xFF16A36A),
        const Color(0xFFE7F7EF),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate:
          const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.8,
      ),
      itemBuilder: (context, index) {
        final item = items[index];

        return Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: item.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  item.icon,
                  color: item.color,
                  size: 20,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item.value}',
                      style: const TextStyle(
                        color: text,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ).animate().fadeIn(
              delay: (100 + index * 80).ms,
            );
      },
    );
  }

  // --------------------------------------------------
  // CREATE TICKET BANNER
  // --------------------------------------------------

  Widget _buildCreateTicketBanner() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [orange, orangeLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: orange.withOpacity(0.19),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.add_comment_rounded,
              color: Colors.white,
              size: 23,
            ),
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Need help?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Create a support request',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _showCreateTicketDialog,
            icon: const Icon(
              Icons.arrow_forward_rounded,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // SEARCH
  // --------------------------------------------------

  Widget _buildSearchField() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: border),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'Search tickets...',
          hintStyle: const TextStyle(
            color: muted,
            fontSize: 12,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: muted,
            size: 21,
          ),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                  },
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                  ),
                ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 15,
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // FILTERS
  // --------------------------------------------------

  Widget _buildFilters() {
    const filters = [
      'All',
      'Open',
      'Pending',
      'Resolved',
      'Closed',
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final selected = _selectedFilter == filter;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () {
                setState(() => _selectedFilter = filter);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: selected ? orange : Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: selected ? orange : border,
                  ),
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    color: selected ? Colors.white : muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // --------------------------------------------------
  // TICKETS HEADER
  // --------------------------------------------------

  Widget _buildTicketsHeader() {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My Tickets',
                style: TextStyle(
                  color: text,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Your support request history',
                style: TextStyle(
                  color: muted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
        Text(
          '${_filteredTickets.length} tickets',
          style: const TextStyle(
            color: orange,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // TICKET CARD
  // --------------------------------------------------

  Widget _buildTicketCard(SupportTicket ticket) {
    final status = _statusOf(ticket);
    final statusInfo = _statusStyle(status);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        onTap: () => _showTicketDetails(ticket),
        borderRadius: BorderRadius.circular(19),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.015),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      ticket.reference,
                      style: const TextStyle(
                        color: orange,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusInfo.background,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      statusInfo.label,
                      style: TextStyle(
                        color: statusInfo.color,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              Text(
                ticket.subject,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: text,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    color: muted,
                    size: 13,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      ticket.date,
                      style: const TextStyle(
                        color: muted,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  const Text(
                    'View details',
                    style: TextStyle(
                      color: orange,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: orange,
                    size: 14,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // STATUS STYLE
  // --------------------------------------------------

  _TicketStatusStyle _statusStyle(String status) {
    switch (status) {
      case 'open':
        return const _TicketStatusStyle(
          'Open',
          Color(0xFF3488D8),
          Color(0xFFEAF3FF),
        );
      case 'pending':
        return const _TicketStatusStyle(
          'Pending',
          Color(0xFFF0A020),
          Color(0xFFFFF5E4),
        );
      case 'resolved':
        return const _TicketStatusStyle(
          'Resolved',
          Color(0xFF16A36A),
          Color(0xFFE7F7EF),
        );
      case 'closed':
        return const _TicketStatusStyle(
          'Closed',
          muted,
          Color(0xFFF0F1F3),
        );
      default:
        return const _TicketStatusStyle(
          'In progress',
          orange,
          Color(0xFFFFF0E7),
        );
    }
  }

  // --------------------------------------------------
  // EMPTY / LOADING
  // --------------------------------------------------

  Widget _buildLoading() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 45),
      child: Center(
        child: CircularProgressIndicator(color: orange),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 25,
        vertical: 35,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Container(
            width: 65,
            height: 65,
            decoration: const BoxDecoration(
              color: Color(0xFFFFF0E7),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.confirmation_number_outlined,
              color: orange,
              size: 30,
            ),
          ),
          const SizedBox(height: 15),
          const Text(
            'No tickets found',
            style: TextStyle(
              color: text,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Your support requests will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: muted,
              fontSize: 11,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 17),
          TextButton.icon(
            onPressed: _showCreateTicketDialog,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Create a ticket'),
            style: TextButton.styleFrom(
              foregroundColor: orange,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // CREATE TICKET DIALOG
  // --------------------------------------------------

  Future<void> _showCreateTicketDialog() async {
    final formKey = GlobalKey<FormState>();

    final subjectController = TextEditingController();
    final descriptionController = TextEditingController();

    String category = 'General Inquiry';
    String priority = 'Medium';

    File? selectedAttachment;
    String? selectedFileName;
    bool submitting = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: !submitting,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> submit() async {
              if (!formKey.currentState!.validate()) return;

              setDialogState(() => submitting = true);

              try {
                await _ticketService.createTicket(
                  subject: subjectController.text.trim(),
                  category: category,
                  priority: priority,
                  description: descriptionController.text.trim(),
                  attachment: selectedAttachment,
                );

                if (!mounted) return;

                Navigator.of(dialogContext).pop();
                _showMessage('Your ticket has been created successfully.');
                await _loadTickets();
              } catch (e) {
                setDialogState(() => submitting = false);
                _showMessage(_cleanError(e), isError: true);
              }
            }

            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(23),
              ),
              title: const Text(
                'Create Support Ticket',
                style: TextStyle(
                  color: text,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              content: SizedBox(
                width: 430,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _dialogLabel('Subject'),
                        TextFormField(
                          controller: subjectController,
                          decoration: _dialogInputDecoration(
                            'Enter ticket subject',
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                                  ? 'Subject is required'
                                  : null,
                        ),
                        const SizedBox(height: 15),

                        _dialogLabel('Category'),
                        DropdownButtonFormField<String>(
                          value: category,
                          decoration: _dialogInputDecoration(
                            'Select category',
                          ),
                          items: const [
                            'General Inquiry',
                            'Shipment Issue',
                            'Delivery Problem',
                            'Payment Issue',
                            'Account Issue',
                            'Other',
                          ].map((value) {
                            return DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setDialogState(() => category = value);
                            }
                          },
                        ),
                        const SizedBox(height: 15),

                        _dialogLabel('Priority'),
                        DropdownButtonFormField<String>(
                          value: priority,
                          decoration: _dialogInputDecoration(
                            'Select priority',
                          ),
                          items: const [
                            'Low',
                            'Medium',
                            'High',
                            'Urgent',
                          ].map((value) {
                            return DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setDialogState(() => priority = value);
                            }
                          },
                        ),
                        const SizedBox(height: 15),

                        _dialogLabel('Description'),
                        TextFormField(
                          controller: descriptionController,
                          minLines: 4,
                          maxLines: 6,
                          decoration: _dialogInputDecoration(
                            'Describe your issue...',
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                                  ? 'Description is required'
                                  : null,
                        ),
                        const SizedBox(height: 15),

                        _dialogLabel('Attachment (optional)'),
                        OutlinedButton.icon(
                          onPressed: submitting
                              ? null
                              : () async {
                                  // Uses the file-picker API already
                                  // configured in your project.
                                  final file = await _pickAttachment();

                                  if (file == null) return;

                                  setDialogState(() {
                                    selectedAttachment = file;
                                    selectedFileName =
                                        file.path.split(Platform.pathSeparator).last;
                                  });
                                },
                          icon: const Icon(
                            Icons.attach_file_rounded,
                            size: 18,
                          ),
                          label: Text(
                            selectedFileName ?? 'Choose file',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: orange,
                            side: const BorderSide(color: border),
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'Maximum file size: 10 MB',
                          style: TextStyle(
                            color: muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: submitting
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: muted),
                  ),
                ),
                ElevatedButton(
                  onPressed: submitting ? null : submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: orange,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  child: submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Submit Ticket',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ],
            );
          },
        );
      },
    );

    subjectController.dispose();
    descriptionController.dispose();
  }

  // --------------------------------------------------
  // ATTACHMENT PICKER
  // --------------------------------------------------

  Future<File?> _pickAttachment() async {
    // Replace this method with the exact FilePicker API
    // supported by the installed file_picker version.
    return null;
  }

  // --------------------------------------------------
  // TICKET DETAILS
  // --------------------------------------------------

  Future<void> _showTicketDetails(SupportTicket ticket) async {
    try {
      final details =
          await _ticketService.getTicketDetails(ticket.reference);

      if (!mounted) return;

      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) {
          return Container(
            height: MediaQuery.of(context).size.height * 0.78,
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 25),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(27),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: border,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Ticket Details',
                        style: TextStyle(
                          color: text,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Expanded(
                  child: SingleChildScrollView(
                    child: Text(
                      details.toString(),
                      style: const TextStyle(
                        color: muted,
                        fontSize: 12,
                        height: 1.7,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  // --------------------------------------------------
  // HELP BANNER
  // --------------------------------------------------

  Widget _buildHelpBanner() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5EF),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: const Color(0xFFFFE2D0),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.support_agent_rounded,
              color: orange,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Need assistance?',
                  style: TextStyle(
                    color: text,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Our team is here to help you.',
                  style: TextStyle(
                    color: muted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => context.go('/support'),
            icon: const Icon(
              Icons.arrow_forward_rounded,
              color: orange,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // BOTTOM NAVIGATION - SAME AS DASHBOARD
  // --------------------------------------------------

  Widget _buildBottomNavigation() {
    const items = [
      _NavigationItem(
        icon: Icons.grid_view_rounded,
        label: 'Accueil',
      ),
      _NavigationItem(
        icon: Icons.inventory_2_outlined,
        label: 'Colis',
      ),
      _NavigationItem(
        icon: Icons.add_rounded,
        label: 'Créer',
      ),
      _NavigationItem(
        icon: Icons.headset_mic_outlined,
        label: 'Support',
      ),
      _NavigationItem(
        icon: Icons.person_outline_rounded,
        label: 'Profil',
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: border, width: 0.8),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 18,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: List.generate(items.length, (index) {
              final selected = _selectedIndex == index;
              final item = items[index];

              if (index == 2) {
                return Expanded(
                  child: GestureDetector(
                    onTap: () => _onNavigationTap(index),
                    child: Center(
                      child: Container(
                        width: 49,
                        height: 49,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [orange, orangeLight],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: orange.withOpacity(0.27),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          color: Colors.white,
                          size: 29,
                        ),
                      ),
                    ),
                  ),
                );
              }

              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _onNavigationTap(index),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        item.icon,
                        size: 21,
                        color: selected ? orange : muted,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.label,
                        style: TextStyle(
                          color: selected ? orange : muted,
                          fontSize: 9,
                          fontWeight: selected
                              ? FontWeight.w900
                              : FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: selected ? 13 : 0,
                        height: 3,
                        decoration: BoxDecoration(
                          color: orange,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // HELPERS
  // --------------------------------------------------

  Widget _dialogLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        label,
        style: const TextStyle(
          color: text,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  InputDecoration _dialogInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: muted,
        fontSize: 11,
      ),
      filled: true,
      fillColor: background,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 13,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: orange, width: 1.4),
      ),
    );
  }

  String _formatDate(dynamic value) {
    if (value == null) return '';

    try {
      final date = value is DateTime
          ? value
          : DateTime.parse(value.toString());

      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');

      return '$day/$month/${date.year}';
    } catch (_) {
      return value.toString();
    }
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            isError ? Colors.red.shade700 : const Color(0xFF20242C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}

// --------------------------------------------------
// LOCAL DATA CLASSES
// --------------------------------------------------

class _TicketStatistic {
  final String title;
  final int value;
  final IconData icon;
  final Color color;
  final Color background;

  const _TicketStatistic(
    this.title,
    this.value,
    this.icon,
    this.color,
    this.background,
  );
}

class _TicketStatusStyle {
  final String label;
  final Color color;
  final Color background;

  const _TicketStatusStyle(
    this.label,
    this.color,
    this.background,
  );
}

class _NavigationItem {
  final IconData icon;
  final String label;

  const _NavigationItem({
    required this.icon,
    required this.label,
  });
}
