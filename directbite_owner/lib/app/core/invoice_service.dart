import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../data/models/order_models.dart';
import 'helpers.dart';

class InvoiceService {
  /// Generates and opens a share/print preview for the order invoice.
  /// [kind] is shown on the invoice (e.g. "Customer Invoice" or "Order Invoice").
  static Future<void> generate({
    required OrderModel order,
    required String restaurantName,
    required String kind,
  }) async {
    final doc = pw.Document();
    final primary = PdfColor.fromHex('#C8421B');
    final muted = PdfColor.fromHex('#6B6B6B');
    final light = PdfColor.fromHex('#FAF7F2');
    final border = PdfColor.fromHex('#E6E0D8');

    final issuedAt = dateTimeOf(DateTime.now());
    final placed = dateTimeOf(order.placedAt);
    final customer = (order.customerName != null && order.customerName!.trim().isNotEmpty)
        ? order.customerName!.trim()
        : 'Customer';
    final phone = (order.customerPhone ?? '').trim();
    final address =
        order.deliveryAddress.trim().isEmpty ? '-' : order.deliveryAddress.trim();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(18),
            decoration: pw.BoxDecoration(
              color: light,
              borderRadius: pw.BorderRadius.circular(10),
              border: pw.Border.all(color: border),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('DirectBite',
                        style: pw.TextStyle(
                            fontSize: 22, fontWeight: pw.FontWeight.bold, color: primary)),
                    pw.SizedBox(height: 4),
                    pw.Text(restaurantName,
                        style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 2),
                    pw.Text('Restaurant partner invoice',
                        style: pw.TextStyle(fontSize: 10, color: muted)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: pw.BoxDecoration(
                        color: primary,
                        borderRadius: pw.BorderRadius.circular(20),
                      ),
                      child: pw.Text(kind.toUpperCase(),
                          style: pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold)),
                    ),
                    pw.SizedBox(height: 8),
                    pw.Text('Invoice #: ${order.reference}',
                        style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                    pw.Text('Order placed: $placed',
                        style: pw.TextStyle(fontSize: 9, color: muted)),
                    pw.Text('Invoice generated: $issuedAt',
                        style: pw.TextStyle(fontSize: 9, color: muted)),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: _infoBlock('Bill to', [
                  customer,
                  if (phone.isNotEmpty) phone,
                  address,
                ], muted: muted, border: border),
              ),
              pw.SizedBox(width: 14),
              pw.Expanded(
                child: _infoBlock('Order details', [
                  'Status: ${OrderStatus.label(order.status)}',
                  'Payment: ${order.paymentMethod.isEmpty ? '-' : order.paymentMethod}',
                  'Order ID: ${order.reference}',
                  if (order.couponCode != null && order.couponCode!.isNotEmpty)
                    'Coupon: ${order.couponCode}',
                ], muted: muted, border: border),
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Text('Items',
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: border, width: 0.6),
            columnWidths: {
              0: const pw.FlexColumnWidth(4),
              1: const pw.FlexColumnWidth(1.2),
              2: const pw.FlexColumnWidth(2),
              3: const pw.FlexColumnWidth(2),
            },
            children: [
              pw.TableRow(
                decoration: pw.BoxDecoration(color: PdfColor.fromHex('#F6EFEA')),
                children: [
                  _cell('Item', bold: true),
                  _cell('Qty', bold: true, align: pw.TextAlign.center),
                  _cell('Line total', bold: true, align: pw.TextAlign.right),
                  _cell('Notes', bold: true),
                ],
              ),
              ...order.items.map((item) {
                final noteParts = <String>[
                  if (item.modifiers.isNotEmpty) item.modifiers.join(', '),
                  if (item.instructions.isNotEmpty) item.instructions,
                ];
                return pw.TableRow(
                  children: [
                    _cell(item.name),
                    _cell('${item.quantity}', align: pw.TextAlign.center),
                    _cell(money(item.lineTotal), align: pw.TextAlign.right),
                    _cell(noteParts.isEmpty ? '-' : noteParts.join(' | '),
                        size: 9, color: muted),
                  ],
                );
              }),
              if (order.items.isEmpty)
                pw.TableRow(children: [
                  _cell('No items', color: muted),
                  _cell('-', align: pw.TextAlign.center),
                  _cell('-', align: pw.TextAlign.right),
                  _cell('-'),
                ]),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Container(
              width: 260,
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: border),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                children: [
                  _totalRow('Subtotal', money(order.subtotal), muted: muted),
                  if (order.discount > 0)
                    _totalRow('Discount', '- ${money(order.discount)}', muted: muted, valueColor: PdfColor.fromHex('#2E7D5B')),
                  _totalRow('Delivery fee', money(order.deliveryFee), muted: muted),
                  if (order.tax > 0) _totalRow('Tax', money(order.tax), muted: muted),
                  if (order.serviceFee > 0)
                    _totalRow('Service fee', money(order.serviceFee), muted: muted),
                  pw.Divider(color: border),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Total',
                          style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
                      pw.Text(money(order.total),
                          style: pw.TextStyle(
                              fontSize: 13, fontWeight: pw.FontWeight.bold, color: primary)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          pw.SizedBox(height: 24),
          pw.Divider(color: border),
          pw.SizedBox(height: 6),
          pw.Text(
            'Thank you for ordering with DirectBite. This is a system-generated invoice.',
            style: pw.TextStyle(fontSize: 9, color: muted),
          ),
          pw.Text(
            '$restaurantName • ${order.reference} • ${OrderStatus.label(order.status)}',
            style: pw.TextStyle(fontSize: 9, color: muted),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      name: 'invoice-${order.reference}.pdf',
      onLayout: (format) async => doc.save(),
    );
  }

  static pw.Widget _infoBlock(String title, List<String> lines,
      {required PdfColor muted, required PdfColor border}) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: border),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(title,
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: muted)),
          pw.SizedBox(height: 6),
          for (final line in lines)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 2),
              child: pw.Text(line, style: const pw.TextStyle(fontSize: 10)),
            ),
        ],
      ),
    );
  }

  static pw.Widget _cell(String text,
      {bool bold = false,
      pw.TextAlign align = pw.TextAlign.left,
      double size = 10,
      PdfColor? color}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: size,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color,
        ),
      ),
    );
  }

  static pw.Widget _totalRow(String label, String value,
      {required PdfColor muted, PdfColor? valueColor}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(fontSize: 10, color: muted)),
          pw.Text(value, style: pw.TextStyle(fontSize: 10, color: valueColor)),
        ],
      ),
    );
  }
}
