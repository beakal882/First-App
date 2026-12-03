import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../models/models.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/widgets.dart';

// ═══════════════════════════════════════════════════════════════════════════════
//  INVOICE MODEL
// ═══════════════════════════════════════════════════════════════════════════════
class InvoiceModel {
  final String id;
  final String requestId;
  final String payerId;
  final String payerName;
  final String payerEmail;
  final String recipientName;
  final String foodItem;
  final String deliveryLocation;
  final double amount;
  final double platformFee;
  final double total;
  final String currency;
  final String? transactionHash;
  final String? downloadUrl;
  final DateTime issuedAt;

  const InvoiceModel({
    required this.id,
    required this.requestId,
    required this.payerId,
    required this.payerName,
    required this.payerEmail,
    required this.recipientName,
    required this.foodItem,
    required this.deliveryLocation,
    required this.amount,
    required this.platformFee,
    required this.total,
    this.currency = 'EUR',
    this.transactionHash,
    this.downloadUrl,
    required this.issuedAt,
  });

  factory InvoiceModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return InvoiceModel(
      id: doc.id,
      requestId: d['request_id'] ?? '',
      payerId: d['payer_id'] ?? '',
      payerName: d['payer_name'] ?? '',
      payerEmail: d['payer_email'] ?? '',
      recipientName: d['recipient_name'] ?? '',
      foodItem: d['food_item'] ?? '',
      deliveryLocation: d['delivery_location'] ?? '',
      amount: (d['amount'] as num).toDouble(),
      platformFee: (d['platform_fee'] as num).toDouble(),
      total: (d['total'] as num).toDouble(),
      currency: d['currency'] ?? 'EUR',
      transactionHash: d['transaction_hash'],
      downloadUrl: d['download_url'],
      issuedAt: (d['issued_at'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'request_id': requestId,
        'payer_id': payerId,
        'payer_name': payerName,
        'payer_email': payerEmail,
        'recipient_name': recipientName,
        'food_item': foodItem,
        'delivery_location': deliveryLocation,
        'amount': amount,
        'platform_fee': platformFee,
        'total': total,
        'currency': currency,
        'transaction_hash': transactionHash,
        'download_url': downloadUrl,
        'issued_at': Timestamp.fromDate(issuedAt),
      };

  String get invoiceNumber =>
      'MWH-${issuedAt.year}-${id.substring(0, 6).toUpperCase()}';

  String get formattedDate =>
      DateFormat('dd MMMM yyyy, HH:mm').format(issuedAt);
}

// ═══════════════════════════════════════════════════════════════════════════════
//  INVOICE SERVICE
// ═══════════════════════════════════════════════════════════════════════════════
class InvoiceService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Creates an invoice record in Firestore for a completed order.
  /// Returns the [InvoiceModel] with Firestore ID.
  Future<InvoiceModel> createInvoice({
    required RequestModel request,
    required UserModel payer,
    required String? transactionHash,
  }) async {
    final amount = request.agreedPrice ?? 0.0;
    final platformFee = amount * 0.05;
    final total = amount + platformFee;

    final invoice = InvoiceModel(
      id: '',
      requestId: request.id,
      payerId: payer.uid,
      payerName: payer.name,
      payerEmail: payer.email,
      recipientName: request.requesterName,
      foodItem: request.foodType,
      deliveryLocation: request.deliveryLocation,
      amount: amount,
      platformFee: platformFee,
      total: total,
      transactionHash: transactionHash,
      issuedAt: DateTime.now(),
    );

    final ref = await _db.collection('invoices').add(invoice.toFirestore());

    // Return with generated ID
    return InvoiceModel(
      id: ref.id,
      requestId: invoice.requestId,
      payerId: invoice.payerId,
      payerName: invoice.payerName,
      payerEmail: invoice.payerEmail,
      recipientName: invoice.recipientName,
      foodItem: invoice.foodItem,
      deliveryLocation: invoice.deliveryLocation,
      amount: invoice.amount,
      platformFee: invoice.platformFee,
      total: invoice.total,
      currency: invoice.currency,
      transactionHash: invoice.transactionHash,
      issuedAt: invoice.issuedAt,
    );
  }

  /// Fetches all invoices for a given user (payer).
  Stream<List<InvoiceModel>> invoicesStream(String userId) {
    return _db
        .collection('invoices')
        .where('payer_id', isEqualTo: userId)
        .orderBy('issued_at', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => InvoiceModel.fromFirestore(d)).toList());
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  INVOICE PROVIDER
// ═══════════════════════════════════════════════════════════════════════════════
class InvoiceProvider extends ChangeNotifier {
  final InvoiceService _service = InvoiceService();

  List<InvoiceModel> _invoices = [];
  bool _isLoading = false;

  List<InvoiceModel> get invoices => _invoices;
  bool get isLoading => _isLoading;

  void init(String userId) {
    _service.invoicesStream(userId).listen((list) {
      _invoices = list;
      notifyListeners();
    });
  }

  Future<InvoiceModel?> createInvoice({
    required RequestModel request,
    required UserModel payer,
    String? transactionHash,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final invoice = await _service.createInvoice(
        request: request,
        payer: payer,
        transactionHash: transactionHash,
      );
      _invoices.insert(0, invoice);
      notifyListeners();
      return invoice;
    } catch (_) {
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  INVOICES SCREEN — lists all digital invoices for the user
// ═══════════════════════════════════════════════════════════════════════════════
class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  @override
  void initState() {
    super.initState();
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid != null) context.read<InvoiceProvider>().init(uid);
  }

  @override
  Widget build(BuildContext context) {
    final invoices = context.watch<InvoiceProvider>();

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      appBar: AppBar(
        backgroundColor: AppTheme.lightBg,
        title: const Text('My Invoices'),
      ),
      body: invoices.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.sunOrange))
          : invoices.invoices.isEmpty
              ? _EmptyInvoices()
              : ListView.builder(
                  padding: const EdgeInsets.all(AppConstants.defaultPadding),
                  itemCount: invoices.invoices.length,
                  itemBuilder: (_, i) {
                    return _InvoiceCard(invoice: invoices.invoices[i])
                        .animate(delay: Duration(milliseconds: i * 60))
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.1, end: 0);
                  },
                ),
    );
  }
}

// ─── Invoice Card ─────────────────────────────────────────────────────────────
class _InvoiceCard extends StatelessWidget {
  final InvoiceModel invoice;
  const _InvoiceCard({required this.invoice});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _InvoiceDetailSheet(invoice: invoice),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: AppTheme.whiteCard(),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppTheme.leafGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Center(
                  child: Text('🧾', style: TextStyle(fontSize: 26)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invoice.invoiceNumber,
                      style: GoogleFonts.fredoka(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkText,
                      ),
                    ),
                    Text(
                      invoice.foodItem,
                      style: AppTheme.labelStyle,
                    ),
                    Text(
                      invoice.formattedDate,
                      style: AppTheme.bodyStyle.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '€${invoice.total.toStringAsFixed(2)}',
                    style: GoogleFonts.fredoka(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.sunOrange,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.leafGreen.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '✅ Paid',
                      style: GoogleFonts.nunito(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.leafGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Invoice Detail Sheet ─────────────────────────────────────────────────────
class _InvoiceDetailSheet extends StatelessWidget {
  final InvoiceModel invoice;
  const _InvoiceDetailSheet({required this.invoice});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0ECF5),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Header
            Center(
              child: Column(
                children: [
                  const Text('🧾', style: TextStyle(fontSize: 52)),
                  const SizedBox(height: 8),
                  Text('Digital Invoice', style: AppTheme.headingStyle),
                  Text(invoice.invoiceNumber, style: AppTheme.labelStyle),
                ],
              ),
            ),

            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),

            // Details
            _Row(label: 'Date', value: invoice.formattedDate),
            _Row(label: 'Paid by', value: invoice.payerName),
            _Row(label: 'Email', value: invoice.payerEmail),
            _Row(label: 'Recipient', value: invoice.recipientName),
            _Row(label: 'Food item', value: invoice.foodItem),
            _Row(label: 'Delivery', value: invoice.deliveryLocation),

            const Divider(height: 28),

            _Row(
              label: 'Food price',
              value: '€${invoice.amount.toStringAsFixed(2)}',
            ),
            _Row(
              label: 'Platform fee (5%)',
              value: '€${invoice.platformFee.toStringAsFixed(2)}',
              valueColor: AppTheme.midText,
            ),
            _Row(
              label: 'Total paid',
              value: '€${invoice.total.toStringAsFixed(2)} ${invoice.currency}',
              bold: true,
              valueColor: AppTheme.sunOrange,
            ),

            if (invoice.transactionHash != null) ...[
              const Divider(height: 28),
              Text('Transaction Hash',
                  style: AppTheme.labelStyle.copyWith(fontSize: 11)),
              const SizedBox(height: 4),
              Text(
                invoice.transactionHash!,
                style: GoogleFonts.sourceCodePro(
                  fontSize: 10,
                  color: AppTheme.leafGreen,
                ),
              ),
            ],

            const SizedBox(height: 28),

            MewahdiButton(
              label: 'Close',
              gradientColors: const [AppTheme.deepSky, AppTheme.skyBlue],
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  const _Row({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child:
                Text(label, style: AppTheme.labelStyle.copyWith(fontSize: 12)),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.nunito(
                fontSize: bold ? 15 : 13,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                color: valueColor ?? AppTheme.darkText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Empty state ──────────────────────────────────────────────────────────────
class _EmptyInvoices extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🧾', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 16),
          Text('No invoices yet', style: AppTheme.headingStyle),
          const SizedBox(height: 8),
          Text(
            'Your receipts will appear here\nafter each completed gift.',
            style: AppTheme.bodyStyle,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
