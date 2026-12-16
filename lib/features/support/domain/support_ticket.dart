/// Ticket categories the rider can pick (the server validates the value).
const kTicketCategories = [
  'RIDE_FARE',
  'ACCOUNT_APP',
  'REFERRALS',
  'SAFETY',
  'OTHER',
];

class SupportTicket {
  const SupportTicket({
    required this.id,
    required this.ticketCode,
    required this.category,
    required this.subject,
    required this.message,
    required this.status,
    this.adminReply,
    this.createdAt,
  });

  factory SupportTicket.fromJson(Map<String, dynamic> j) => SupportTicket(
    id: '${j['id'] ?? j['_id'] ?? ''}',
    ticketCode: (j['ticketCode'] as String?) ?? '',
    category: ((j['category'] as String?) ?? 'OTHER').toUpperCase(),
    subject: (j['subject'] as String?) ?? '',
    message: (j['message'] as String?) ?? '',
    status: ((j['status'] as String?) ?? 'open').toLowerCase(),
    adminReply: (j['adminReply'] as String?)?.trim().isEmpty ?? true
        ? null
        : (j['adminReply'] as String).trim(),
    createdAt: DateTime.tryParse((j['createdAt'] as String?) ?? '')?.toLocal(),
  );

  final String id;
  final String ticketCode;
  final String category;
  final String subject;
  final String message;
  final String status;
  final String? adminReply;
  final DateTime? createdAt;

  bool get isResolved => status == 'resolved';
}
