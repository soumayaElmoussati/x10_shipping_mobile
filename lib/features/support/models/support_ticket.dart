
import 'package:flutter/material.dart';



class SupportTicket {
  final int? databaseId;
  final String reference;
  final String email;
  final String customerName;
  final String subject;
  final String category;
  final String description;
  final String date;
  final String status;
  final String priority;
  final int? customerOwnerId;
  final String? attachment;
  final String? attachmentUrl;

  SupportTicket({
    this.databaseId,
    required this.reference,
    required this.email,
    required this.customerName,
    required this.subject,
    required this.category,
    required this.description,
    required this.date,
    required this.status,
    required this.priority,
    this.customerOwnerId,
    this.attachment,
    this.attachmentUrl,
  });

  factory SupportTicket.fromJson(Map<String, dynamic> json) {
    return SupportTicket(
      databaseId: json['id'] is int
          ? json['id']
          : int.tryParse('${json['id']}'),
      reference: json['reference']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      customerName: json['customer_name']?.toString() ?? '',
      subject: json['subject']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      date: _formatDate(json['created_at']?.toString()),
      status: _formatStatus(json['status']?.toString() ?? 'open'),
      priority: _formatPriority(json['priority']?.toString() ?? 'medium'),
      customerOwnerId: json['customer_owner_id'] == null
          ? null
          : int.tryParse('${json['customer_owner_id']}'),
      attachment: json['attachment']?.toString(),
      attachmentUrl: json['attachment_url']?.toString(),
    );
  }

  static String _formatStatus(String value) {
    switch (value.toLowerCase()) {
      case 'open':
        return 'Open';
      case 'in_progress':
        return 'In Progress';
      case 'waiting_for_customer':
        return 'Waiting for Customer';
      case 'resolved':
        return 'Resolved';
      case 'closed':
        return 'Closed';
      default:
        return value;
    }
  }

  static String _formatPriority(String value) {
    if (value.isEmpty) return 'Medium';
    return value[0].toUpperCase() + value.substring(1).toLowerCase();
  }

  static String _formatDate(String? value) {
    if (value == null || value.isEmpty) return '';

    final parsed = DateTime.tryParse(value)?.toLocal();
    if (parsed == null) return value;

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];

    return '${months[parsed.month - 1]} ${parsed.day}, ${parsed.year}';
  }
}

