import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:universal_html/html.dart' as html;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io' as io;
import '../models/models.dart';
import '../utils/date_helper.dart';

class ExcelExportService {
  /// Filter date string (format: "YYYY-MM-DD") against a date range
  static bool _isInRange(String dateStr, DateTime startDate, DateTime endDate) {
    final date = DateHelper.parseDate(dateStr);
    if (date == null) return false;
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return !date.isBefore(start) && !date.isAfter(end);
  }

  /// Generate Excel file bytes with 3 sheets: Produksi, Distribusi, Retur
  static Uint8List exportToExcel({
    required List<ProductionReport> productions,
    required List<DistributionReport> distributions,
    required List<ReturnReport> returns,
    required DateTime startDate,
    required DateTime endDate,
  }) {
    final excel = Excel.createExcel();

    // ── Sheet 1: Produksi ──────────────────────────────────────────
    final sheetProduksi = excel['Produksi'];

    // Header style
    final headerStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#4A2C1D'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
    );

    final headersProduksi = ['No', 'Batch Code', 'Nama Produk', 'Tanggal Produksi', 'Tanggal Expired', 'Jumlah (Pcs)'];
    for (var i = 0; i < headersProduksi.length; i++) {
      final cell = sheetProduksi.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
      cell.value = TextCellValue(headersProduksi[i]);
      cell.cellStyle = headerStyle;
    }

    // Set column widths
    sheetProduksi.setColumnWidth(0, 5);
    sheetProduksi.setColumnWidth(1, 25);
    sheetProduksi.setColumnWidth(2, 20);
    sheetProduksi.setColumnWidth(3, 18);
    sheetProduksi.setColumnWidth(4, 18);
    sheetProduksi.setColumnWidth(5, 15);

    final filteredProductions = productions
        .where((p) => _isInRange(p.productionDate, startDate, endDate))
        .toList();

    for (var i = 0; i < filteredProductions.length; i++) {
      final p = filteredProductions[i];
      final row = i + 1;
      sheetProduksi.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = IntCellValue(i + 1);
      sheetProduksi.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue(p.batchCode);
      sheetProduksi.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row)).value = TextCellValue(p.productName);
      sheetProduksi.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row)).value = TextCellValue(p.productionDate);
      sheetProduksi.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row)).value = TextCellValue(p.expiredDate);
      sheetProduksi.cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row)).value = IntCellValue(p.quantity);
    }

    // ── Sheet 2: Distribusi ────────────────────────────────────────
    final sheetDistribusi = excel['Distribusi'];

    final headersDistribusi = ['No', 'Batch Code', 'Nama Produk', 'Toko/Outlet', 'Pengirim', 'Jumlah (Pcs)', 'Tanggal Distribusi', 'Tanggal Expired', 'Status'];
    for (var i = 0; i < headersDistribusi.length; i++) {
      final cell = sheetDistribusi.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
      cell.value = TextCellValue(headersDistribusi[i]);
      cell.cellStyle = headerStyle;
    }

    sheetDistribusi.setColumnWidth(0, 5);
    sheetDistribusi.setColumnWidth(1, 25);
    sheetDistribusi.setColumnWidth(2, 20);
    sheetDistribusi.setColumnWidth(3, 20);
    sheetDistribusi.setColumnWidth(4, 18);
    sheetDistribusi.setColumnWidth(5, 15);
    sheetDistribusi.setColumnWidth(6, 18);
    sheetDistribusi.setColumnWidth(7, 18);
    sheetDistribusi.setColumnWidth(8, 15);

    final filteredDistributions = distributions
        .where((d) => _isInRange(d.distributionDate, startDate, endDate))
        .toList();

    for (var i = 0; i < filteredDistributions.length; i++) {
      final d = filteredDistributions[i];
      final row = i + 1;
      final status = d.isSoldOut ? 'Habis Terjual' : 'Aktif';

      sheetDistribusi.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = IntCellValue(i + 1);
      sheetDistribusi.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue(d.batchCode ?? '-');
      sheetDistribusi.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row)).value = TextCellValue(d.productName);
      sheetDistribusi.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row)).value = TextCellValue(d.storeName);
      sheetDistribusi.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row)).value = TextCellValue(d.senderName);
      sheetDistribusi.cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row)).value = IntCellValue(d.quantity);
      sheetDistribusi.cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: row)).value = TextCellValue(d.distributionDate);
      sheetDistribusi.cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: row)).value = TextCellValue(d.expiredDate);

      final statusCell = sheetDistribusi.cell(CellIndex.indexByColumnRow(columnIndex: 8, rowIndex: row));
      statusCell.value = TextCellValue(status);
      statusCell.cellStyle = CellStyle(
        fontColorHex: d.isSoldOut
            ? ExcelColor.fromHexString('#2E7D32')
            : ExcelColor.fromHexString('#1565C0'),
        bold: true,
      );
    }

    // ── Sheet 3: Retur ─────────────────────────────────────────────
    final sheetRetur = excel['Retur'];

    final headersRetur = ['No', 'Nama Produk', 'Outlet', 'Jumlah (Pcs)', 'Alasan', 'Tanggal Retur', 'Catatan'];
    for (var i = 0; i < headersRetur.length; i++) {
      final cell = sheetRetur.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
      cell.value = TextCellValue(headersRetur[i]);
      cell.cellStyle = headerStyle;
    }

    sheetRetur.setColumnWidth(0, 5);
    sheetRetur.setColumnWidth(1, 20);
    sheetRetur.setColumnWidth(2, 20);
    sheetRetur.setColumnWidth(3, 15);
    sheetRetur.setColumnWidth(4, 25);
    sheetRetur.setColumnWidth(5, 18);
    sheetRetur.setColumnWidth(6, 30);

    final filteredReturns = returns
        .where((r) => _isInRange(r.returnDate, startDate, endDate))
        .toList();

    for (var i = 0; i < filteredReturns.length; i++) {
      final r = filteredReturns[i];
      final row = i + 1;
      sheetRetur.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = IntCellValue(i + 1);
      sheetRetur.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue(r.productName);
      sheetRetur.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row)).value = TextCellValue(r.outletName);
      sheetRetur.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row)).value = IntCellValue(r.quantity);
      sheetRetur.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row)).value = TextCellValue(r.reason);
      sheetRetur.cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row)).value = TextCellValue(r.returnDate);
      sheetRetur.cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: row)).value = TextCellValue(r.notes);
    }

    // Remove default "Sheet1" if exists
    if (excel.sheets.containsKey('Sheet1')) {
      excel.delete('Sheet1');
    }

    final bytes = excel.save();
    return Uint8List.fromList(bytes!);
  }

  /// Trigger file download on Web, or save & share on native (Android/iOS)
  static Future<void> downloadFile(Uint8List bytes, String filename) async {
    if (kIsWeb) {
      // Web: Trigger browser download via hidden anchor element
      final blob = html.Blob(
        [bytes],
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      final url = html.Url.createObjectUrlFromBlob(blob);
      html.AnchorElement(href: url)
        ..setAttribute('download', filename)
        ..click();
      html.Url.revokeObjectUrl(url);
    } else {
      // Android / iOS: Save to temp dir, then open native share sheet.
      // No storage permission needed for temp/cache directories.
      final tempDir = await getTemporaryDirectory();
      final filePath = '${tempDir.path}/$filename';
      final file = io.File(filePath);
      await file.writeAsBytes(bytes, flush: true);

      await Share.shareXFiles(
        [XFile(filePath, mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')],
        subject: filename,
      );
    }
  }
}
