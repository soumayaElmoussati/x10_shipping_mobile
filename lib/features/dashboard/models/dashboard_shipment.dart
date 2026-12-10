import 'package:flutter/material.dart';

/// A recent shipment request displayed on the dashboard.
class DashboardShipment {
  final String trackingNumber;
  final String recipient;
  final String destination;
  final String origin;
  final String carrier;
  final String date;
  final String status;
  final double progress;
  final Color statusColor;
  final IconData icon;

  const DashboardShipment({
    required this.trackingNumber,
    required this.recipient,
    required this.destination,
    required this.origin,
    required this.carrier,
    required this.date,
    required this.status,
    required this.progress,
    required this.statusColor,
    required this.icon,
  });

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  factory DashboardShipment.fromApi(Map<String, dynamic> json) {
    final isAssigned = json['status'] == 'assigned';

    final created = DateTime.tryParse('${json['created_at']}')?.toLocal();
    final carrier = json['carrier'];

    return DashboardShipment(
      trackingNumber: '${json['reference']}',
      recipient: '${json['recipient_name'] ?? ''}',
      origin: '${json['origin_city']}, ${json['origin_country']}',
      destination:
          '${json['destination_city']}, ${json['destination_country']}',
      carrier: carrier is Map && carrier['name'] != null
          ? '${carrier['name']}'
          : 'Not assigned',
      date: created == null
          ? '-'
          : '${created.day} ${_months[created.month - 1]} ${created.year}',
      status: isAssigned ? 'Assigned' : 'New Request',
      progress: isAssigned ? 0.40 : 0.15,
      statusColor:
          isAssigned ? const Color(0xFF3488D8) : const Color(0xFFF0A020),
      icon: isAssigned
          ? Icons.assignment_ind_rounded
          : Icons.fiber_new_rounded,
    );
  }
}

/// Customer information returned by the dashboard endpoint.
class DashboardUser {
  final String name;
  final String firstname;
  final String email;

  const DashboardUser({
    required this.name,
    required this.firstname,
    required this.email,
  });

  String get initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();

    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();

    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  factory DashboardUser.fromApi(Map<String, dynamic> json) {
    final name = '${json['name'] ?? ''}'.trim();
    final firstname = '${json['firstname'] ?? ''}'.trim();

    return DashboardUser(
      name: name,
      firstname: firstname.isNotEmpty
          ? firstname
          : (name.isNotEmpty ? name.split(' ').first : ''),
      email: '${json['email'] ?? ''}',
    );
  }
}

class DashboardData {
  final DashboardUser user;
  final int total;
  final int thisMonth;
  final int newRequests;
  final int assigned;
  final int openTickets;
  final List<DashboardShipment> recent;

  const DashboardData({
    required this.user,
    required this.total,
    required this.thisMonth,
    required this.newRequests,
    required this.assigned,
    required this.openTickets,
    required this.recent,
  });

  factory DashboardData.fromApi(Map<String, dynamic> json) {
    final stats = Map<String, dynamic>.from(json['stats'] ?? {});

    int read(String key) => int.tryParse('${stats[key]}') ?? 0;

    final recent = (json['recent_requests'] as List? ?? [])
        .map((e) => DashboardShipment.fromApi(Map<String, dynamic>.from(e)))
        .toList();

    return DashboardData(
      user: DashboardUser.fromApi(
        Map<String, dynamic>.from(json['user'] ?? {}),
      ),
      total: read('total'),
      thisMonth: read('this_month'),
      newRequests: read('new_request'),
      assigned: read('assigned'),
      openTickets: read('open_tickets'),
      recent: recent,
    );
  }
}