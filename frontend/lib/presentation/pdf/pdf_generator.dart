import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../core/utils/amount_words.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/models.dart';

class PdfGenerator {
  /// Generate clean HTML with tight content-height framing and proper Tamil shaping.
  static String generateHtml(TransactionModel txn, String staffName) {
    final isVoucher = txn.type == 'expense';
    final isTransfer = txn.type == 'transfer';
    final docTitle = isVoucher
        ? 'Payment Voucher'
        : isTransfer
            ? 'Cash Transfer Note'
            : 'Receipt — ${txn.type == "tax" ? "Temple Tax Collection" : "Donation Collection"}';

    final amountFormatted = formatINR(txn.amount);
    final amountInWords = amountToWords(txn.amount);
    final formattedDate = formatDateTime(txn.createdAt);

    final detailsRows = StringBuffer();
    if (!isVoucher && !isTransfer) {
      detailsRows.write('''
        <div class="row"><span class="label">Received From</span><span class="val">${_escapeHtml(txn.memberName.isNotEmpty ? txn.memberName : '—')}</span></div>
        <div class="row"><span class="label">Address</span><span class="val">${_escapeHtml(txn.address.isNotEmpty ? txn.address : '—')}</span></div>
        <div class="row"><span class="label">Phone Number</span><span class="val">${_escapeHtml(txn.memberPhone.isNotEmpty ? txn.memberPhone : '—')}</span></div>
        <div class="row"><span class="label">Purpose</span><span class="val">${_escapeHtml(txn.purpose.isNotEmpty ? txn.purpose : docTitle)}</span></div>
        <div class="row"><span class="label">Mode of Payment</span><span class="val">${txn.mode == 'cash' ? 'Cash' : 'Bank Transfer'}</span></div>
        ${txn.utrNumber.isNotEmpty ? '<div class="row"><span class="label">UTR No. / Ref No.</span><span class="val">${_escapeHtml(txn.utrNumber)}</span></div>' : ''}
      ''');
    } else if (isVoucher) {
      detailsRows.write('''
        <div class="row"><span class="label">Paid To</span><span class="val">${_escapeHtml(txn.paidTo.isNotEmpty ? txn.paidTo : '—')}</span></div>
        <div class="row"><span class="label">Purpose</span><span class="val">${_escapeHtml(txn.remarks.isNotEmpty ? txn.remarks : '—')}</span></div>
        <div class="row"><span class="label">Paid From</span><span class="val">${txn.mode == 'cash' ? 'Cash' : 'Bank'}</span></div>
      ''');
    } else {
      detailsRows.write('''
        <div class="row"><span class="label">Transaction</span><span class="val">${txn.direction == 'deposit' ? 'Cash Deposited to Bank' : 'Cash Withdrawn from Bank'}</span></div>
        <div class="row"><span class="label">Remarks</span><span class="val">${_escapeHtml(txn.remarks.isNotEmpty ? txn.remarks : '—')}</span></div>
      ''');
    }

    return '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <style>
    @import url('https://fonts.googleapis.com/css2?family=Noto+Sans+Tamil:wght@400;600;700&display=swap');
    @page {
      size: auto;
      margin: 12mm;
    }
    * { box-sizing: border-box; }
    body {
      font-family: 'Noto Sans Tamil', 'Noto Sans', 'Roboto', 'Segoe UI', Arial, sans-serif;
      margin: 0;
      padding: 0;
      color: #1f2937;
      background: #ffffff;
    }
    .card {
      border: 2px solid #721c24;
      border-radius: 10px;
      padding: 24px 28px;
      width: 100%;
      max-width: 560px;
      margin: 0 auto;
    }
    .header {
      text-align: center;
      margin-bottom: 14px;
    }
    .om {
      font-size: 28px;
      color: #721c24;
      line-height: 1.1;
      font-weight: 700;
    }
    .title {
      font-size: 22px;
      font-weight: 700;
      color: #721c24;
      margin: 4px 0 2px 0;
    }
    .subtitle {
      font-size: 12px;
      color: #6b7280;
      letter-spacing: 0.6px;
    }
    .divider {
      border-bottom: 2px solid #721c24;
      margin: 12px 0;
    }
    .thin-divider {
      border-bottom: 1px solid #d1d5db;
      margin: 10px 0;
    }
    .row {
      display: flex;
      justify-content: space-between;
      align-items: flex-start;
      gap: 16px;
      margin: 8px 0;
      font-size: 13.5px;
      line-height: 1.45;
    }
    .label {
      color: #4b5563;
      font-size: 13px;
      flex-shrink: 0;
    }
    .val {
      font-weight: 700;
      text-align: right;
      color: #111827;
      word-break: break-word;
    }
    .amount-box {
      text-align: center;
      background: #fdf6e9;
      border: 1.5px dashed #721c24;
      border-radius: 8px;
      padding: 14px 12px;
      margin: 16px 0 14px 0;
    }
    .amount {
      font-size: 26px;
      font-weight: 700;
      color: #721c24;
    }
    .words {
      font-size: 12px;
      font-style: italic;
      color: #4b5563;
      margin-top: 4px;
    }
    .sig-row {
      margin-top: 28px;
      display: flex;
      justify-content: flex-end;
      font-size: 12.5px;
      color: #374151;
    }
    .sig-line {
      border-top: 1px solid #374151;
      padding-top: 4px;
      min-width: 180px;
      text-align: center;
    }
  </style>
</head>
<body>
  <div class="card">
    <div class="header">
      <div class="om">ௐ</div>
      <div class="title">Sembukutty Sastha Kovil</div>
      <div class="subtitle">${_escapeHtml(docTitle)}</div>
      <div class="divider"></div>
    </div>

    <div class="row">
      <span class="label">${_escapeHtml(txn.documentLabel)} No.</span>
      <span class="val">${_escapeHtml(txn.serialNumber ?? '—')}</span>
    </div>
    <div class="row">
      <span class="label">Date &amp; Time</span>
      <span class="val">${_escapeHtml(formattedDate)}</span>
    </div>

    <div class="thin-divider"></div>

    $detailsRows

    <div class="amount-box">
      <div class="amount">${_escapeHtml(amountFormatted)}</div>
      <div class="words">${_escapeHtml(amountInWords)}</div>
    </div>

    <div class="thin-divider"></div>

    <div class="row">
      <span class="label">Handled by</span>
      <span class="val">${_escapeHtml(staffName)}</span>
    </div>

    <div class="sig-row">
      <div class="sig-line">Authorized Signature</div>
    </div>
  </div>
</body>
</html>
''';
  }

  static String _escapeHtml(String text) {
    return text
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }

  /// Captures the Flutter receipt widget as a crisp PNG wrapped in a PDF page.
  /// Used on Web/Windows where Printing.convertHtml is unimplemented, keeping
  /// 100% accurate Tamil complex-script shaping via Flutter's HarfBuzz engine.
  static Future<Uint8List?> _captureBoundaryAsPdf(
    GlobalKey? boundaryKey,
    PdfPageFormat format,
  ) async {
    if (boundaryKey == null) return null;
    final ctx = boundaryKey.currentContext;
    if (ctx == null) return null;
    final renderObject = ctx.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) return null;

    final image = await renderObject.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (byteData == null) return null;

    final pngBytes = byteData.buffer.asUint8List();
    final pdfImage = pw.MemoryImage(pngBytes);
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(24),
        build: (_) => pw.Align(
          alignment: pw.Alignment.topCenter,
          child: pw.Image(pdfImage, fit: pw.BoxFit.contain),
        ),
      ),
    );
    return doc.save();
  }

  /// Compact pure-Dart PDF fallback (content-sized border, aligned to top of page).
  static Future<Uint8List> _buildFallbackPdf(
    TransactionModel txn,
    String staffName,
    PdfPageFormat format,
  ) async {
    final isVoucher = txn.type == 'expense';
    final isTransfer = txn.type == 'transfer';
    final docTitle = isVoucher
        ? 'Payment Voucher'
        : isTransfer
            ? 'Cash Transfer Note'
            : 'Receipt — ${txn.type == "tax" ? "Temple Tax Collection" : "Donation Collection"}';

    final amountFormatted = formatINR(txn.amount);
    final amountInWords = amountToWords(txn.amount);
    final formattedDate = formatDateTime(txn.createdAt);
    final maroonColor = PdfColor.fromHex('#721c24');

    pw.Font mainFont;
    pw.Font boldFont;
    try {
      mainFont = await PdfGoogleFonts.notoSansTamilRegular();
      boldFont = await PdfGoogleFonts.notoSansTamilBold();
    } catch (_) {
      mainFont = pw.Font.helvetica();
      boldFont = pw.Font.helveticaBold();
    }

    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(28),
        build: (_) => pw.Align(
          alignment: pw.Alignment.topCenter,
          child: pw.Container(
            width: 460,
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: maroonColor, width: 2),
              borderRadius: pw.BorderRadius.circular(10),
            ),
            padding: const pw.EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: pw.Column(
              mainAxisSize: pw.MainAxisSize.min,
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Center(
                  child: pw.Text(
                    'Sembukutty Sastha Kovil',
                    style: pw.TextStyle(font: boldFont, fontSize: 18, color: maroonColor),
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Center(
                  child: pw.Text(
                    docTitle,
                    style: pw.TextStyle(font: mainFont, fontSize: 11, color: PdfColors.grey700),
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Divider(color: maroonColor, thickness: 1.5),
                pw.SizedBox(height: 8),
                _buildRow('${txn.documentLabel} No.', txn.serialNumber ?? '—', mainFont, boldFont),
                pw.SizedBox(height: 4),
                _buildRow('Date & Time', formattedDate, mainFont, boldFont),
                pw.SizedBox(height: 8),
                pw.Divider(color: PdfColors.grey300, thickness: 0.8),
                pw.SizedBox(height: 8),
                if (!isVoucher && !isTransfer) ...[
                  _buildRow('Received From', txn.memberName.isNotEmpty ? txn.memberName : '—', mainFont, boldFont),
                  pw.SizedBox(height: 4),
                  _buildRow('Address', txn.address.isNotEmpty ? txn.address : '—', mainFont, boldFont),
                  pw.SizedBox(height: 4),
                  _buildRow('Phone Number', txn.memberPhone.isNotEmpty ? txn.memberPhone : '—', mainFont, boldFont),
                  pw.SizedBox(height: 4),
                  _buildRow('Purpose', txn.purpose.isNotEmpty ? txn.purpose : docTitle, mainFont, boldFont),
                  pw.SizedBox(height: 4),
                  _buildRow('Mode of Payment', txn.mode == 'cash' ? 'Cash' : 'Bank Transfer', mainFont, boldFont),
                  if (txn.utrNumber.isNotEmpty) ...[
                    pw.SizedBox(height: 4),
                    _buildRow('UTR No. / Ref No.', txn.utrNumber, mainFont, boldFont),
                  ],
                ] else if (isVoucher) ...[
                  _buildRow('Paid To', txn.paidTo.isNotEmpty ? txn.paidTo : '—', mainFont, boldFont),
                  pw.SizedBox(height: 4),
                  _buildRow('Purpose', txn.remarks.isNotEmpty ? txn.remarks : '—', mainFont, boldFont),
                  pw.SizedBox(height: 4),
                  _buildRow('Paid From', txn.mode == 'cash' ? 'Cash' : 'Bank', mainFont, boldFont),
                ] else ...[
                  _buildRow(
                    'Transaction',
                    txn.direction == 'deposit' ? 'Cash Deposited to Bank' : 'Cash Withdrawn from Bank',
                    mainFont,
                    boldFont,
                  ),
                  pw.SizedBox(height: 4),
                  _buildRow('Remarks', txn.remarks.isNotEmpty ? txn.remarks : '—', mainFont, boldFont),
                ],
                pw.SizedBox(height: 14),
                pw.Container(
                  decoration: pw.BoxDecoration(
                    color: PdfColors.amber50,
                    border: pw.Border.all(color: maroonColor, style: pw.BorderStyle.dashed),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                  child: pw.Column(
                    mainAxisSize: pw.MainAxisSize.min,
                    children: [
                      pw.Text(
                        amountFormatted,
                        style: pw.TextStyle(font: boldFont, fontSize: 22, color: maroonColor),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        amountInWords,
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(font: mainFont, fontSize: 10, fontStyle: pw.FontStyle.italic, color: PdfColors.grey700),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 12),
                pw.Divider(color: PdfColors.grey300, thickness: 0.8),
                pw.SizedBox(height: 8),
                _buildRow('Handled by', staffName, mainFont, boldFont),
                pw.SizedBox(height: 24),
                pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Column(
                    mainAxisSize: pw.MainAxisSize.min,
                    children: [
                      pw.Container(width: 150, height: 0.8, color: PdfColors.grey800),
                      pw.SizedBox(height: 4),
                      pw.Text('Authorized Signature', style: pw.TextStyle(font: mainFont, fontSize: 10, color: PdfColors.grey800)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return doc.save();
  }

  static pw.Widget _buildRow(String label, String value, pw.Font mainFont, pw.Font boldFont) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(label, style: pw.TextStyle(font: mainFont, fontSize: 11, color: PdfColors.grey700)),
        pw.SizedBox(width: 12),
        pw.Expanded(
          child: pw.Text(
            value,
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(font: boldFont, fontSize: 11, color: PdfColors.black),
          ),
        ),
      ],
    );
  }

  /// Generate PDF bytes using native HTML conversion when available (Android/iOS/macOS)
  /// for vector Tamil shaping, otherwise capturing the preview widget or falling back.
  static Future<Uint8List> generatePdf(
    TransactionModel txn,
    String staffName, {
    PdfPageFormat format = PdfPageFormat.a4,
    GlobalKey? boundaryKey,
  }) async {
    if (!kIsWeb) {
      try {
        final htmlString = generateHtml(txn, staffName);
        return await Printing.convertHtml(format: format, html: htmlString);
      } on UnimplementedError {
        // Windows or unsupported platform — fall through to widget capture
      } catch (_) {
        // Fall through to widget capture
      }
    }

    final captured = await _captureBoundaryAsPdf(boundaryKey, format);
    if (captured != null) return captured;

    return _buildFallbackPdf(txn, staffName, format);
  }

  /// Direct printing / PDF preview. Defaults to A4 and adapts if user changes paper size.
  static Future<void> printOrShare(
    TransactionModel txn,
    String staffName, {
    GlobalKey? boundaryKey,
  }) async {
    // Capture widget snapshot upfront before opening print sheet (Web/Windows fallback)
    Uint8List? preCapturedBytes;
    if (kIsWeb) {
      preCapturedBytes = await _captureBoundaryAsPdf(boundaryKey, PdfPageFormat.a4);
    }

    await Printing.layoutPdf(
      format: PdfPageFormat.a4,
      onLayout: (format) async {
        if (!kIsWeb) {
          try {
            final htmlString = generateHtml(txn, staffName);
            return await Printing.convertHtml(format: format, html: htmlString);
          } on UnimplementedError {
            // Fall through
          } catch (_) {
            // Fall through
          }
        }
        final captured = await _captureBoundaryAsPdf(boundaryKey, format);
        if (captured != null) return captured;
        if (preCapturedBytes != null) return preCapturedBytes;
        return _buildFallbackPdf(txn, staffName, format);
      },
      name: '${txn.serialNumber ?? "doc"}.pdf',
    );
  }
}
