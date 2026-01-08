import 'dart:io';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:rapor_excel/services/timezone_service.dart';
import 'package:intl/intl.dart';

class ExcelFileInfo {
  final String filePath;
  final String fileName;
  final DateTime date;

  ExcelFileInfo({
    required this.filePath,
    required this.fileName,
    required this.date,
  });
}

class ExcelService {
  Future<Directory> _getExcelDirectory() async {
    final directory = await getApplicationDocumentsDirectory();
    return directory;
  }

  Future<String> getFileNameForToday() async {
    final today = TimezoneService.getIstanbulDateOnly();
    final dateStr = TimezoneService.getFileNameForDate(today);
    final now = TimezoneService.getIstanbulNow();
    final timeStr = DateFormat('HHmmss').format(now);
    return 'excel_${dateStr}_$timeStr.xlsx';
  }

  Future<String?> findTodayFile() async {
    final directory = await _getExcelDirectory();
    final today = TimezoneService.getIstanbulDateOnly();
    final dateStr = TimezoneService.getFileNameForDate(today);
    final pattern = RegExp('excel_${dateStr}_\\d{6}\\.xlsx');

    if (await directory.exists()) {
      final files = directory.listSync();
      String? latestFile;
      DateTime? latestDate;
      
      for (var file in files) {
        if (file is File) {
          final fileName = file.path.split(Platform.pathSeparator).last;
          if (pattern.hasMatch(fileName)) {
            try {
              final fileDate = TimezoneService.parseFileNameDate(fileName);
              // Regex tarihin eşleştiğini zaten garanti ediyor, sadece en son zaman damgasına ihtiyacımız var
              if (latestDate == null || fileDate.isAfter(latestDate)) {
                latestFile = file.path;
                latestDate = fileDate;
              }
            } catch (e) {
              // Geçersiz tarih ayrıştırması olan dosyaları atla
              continue;
            }
          }
        }
      }
      return latestFile;
    }
    return null;
  }

  Future<String> createOrAppendExcelFile(List<String> fieldValues) async {
    final todayFile = await findTodayFile();

    if (todayFile != null && await File(todayFile).exists()) {
      // Mevcut dosyaya ekle
      return await _appendRowToExcel(todayFile, fieldValues);
    } else {
      // Yeni dosya oluştur
      return await _createNewExcelFile(fieldValues);
    }
  }

  Future<String> _createNewExcelFile(List<String> fieldValues) async {
    try {
      var excel = Excel.createExcel();
      // Varsayılan Sheet1'i al ve Veriler olarak yeniden adlandır
      excel.rename('Sheet1', 'Veriler');
      Sheet sheetObject = excel['Veriler'];

      // Başlıkları ekle
      sheetObject.appendRow([
        TextCellValue('DST Kodu'),
        TextCellValue('Stok Kodu'),
        TextCellValue('Ürün Tipi'),
        TextCellValue('Cihaz Kodu'),
        TextCellValue('Hatalı Ürün Sayısı'),
        TextCellValue('Hata Noktası'),
        TextCellValue('Açıklama'),
        TextCellValue('Hatanın Sorumlusu Bölüm'),
      ]);

      // Veri satırını ekle
      sheetObject.appendRow(
        fieldValues.map((value) => TextCellValue(value)).toList(),
      );

      // Sütunları otomatik boyutlandır
      for (int i = 0; i < 8; i++) {
        sheetObject.setColumnWidth(i, 20.0);
      }

      // Dizin ve dosya adını al
      final directory = await _getExcelDirectory();
      final fileName = await getFileNameForToday();
      final filePath = '${directory.path}/$fileName';

      // Dosyayı kaydet
      List<int>? fileBytes = excel.save();
      if (fileBytes != null) {
        File(filePath)
          ..createSync(recursive: true)
          ..writeAsBytesSync(fileBytes);
      }

      return filePath;
    } catch (e) {
      throw Exception('Excel dosyası oluşturulurken hata: $e');
    }
  }

  Future<String> _appendRowToExcel(String filePath, List<String> fieldValues) async {
    try {
      // Mevcut dosyayı oku
      final fileBytes = await File(filePath).readAsBytes();
      var excel = Excel.decodeBytes(fileBytes);

      // Sayfayı al
      if (!excel.tables.containsKey('Veriler')) {
        throw Exception('Sheet "Veriler" bulunamadı');
      }
      Sheet sheetObject = excel['Veriler'];

      // Yeni satır ekle
      sheetObject.appendRow(
        fieldValues.map((value) => TextCellValue(value)).toList(),
      );

      // Dosyayı kaydet
      List<int>? updatedBytes = excel.save();
      if (updatedBytes != null) {
        await File(filePath).writeAsBytes(updatedBytes);
      }

      return filePath;
    } catch (e) {
      throw Exception('Excel dosyasına ekleme yapılırken hata: $e');
    }
  }

  /// Desene uyan tüm Excel dosyalarını listeler, önceki günlerden eski dosyalar dahil.
  /// Tüm dosyaları tarihe göre sıralanmış olarak döndürür (en yeni önce).
  Future<List<ExcelFileInfo>> listExcelFiles() async {
    final directory = await _getExcelDirectory();
    final List<ExcelFileInfo> files = [];

    if (await directory.exists()) {
      final fileList = directory.listSync();
      final pattern = RegExp(r'excel_\d{8}_\d{6}\.xlsx');

      for (var file in fileList) {
        if (file is File) {
          final fileName = file.path.split(Platform.pathSeparator).last;
          if (pattern.hasMatch(fileName)) {
            try {
              final date = TimezoneService.parseFileNameDate(fileName);
              files.add(ExcelFileInfo(
                filePath: file.path,
                fileName: fileName,
                date: date,
              ));
            } catch (e) {
              // Geçersiz isimli dosyaları atla
              continue;
            }
          }
        }
      }
    }

    // Tarihe göre sırala (en yeni önce) - tarih ne olursa olsun tüm dosyaları içerir
    files.sort((a, b) => b.date.compareTo(a.date));

    return files;
  }

  Future<void> deleteExcelFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      } else {
        throw Exception('Dosya bulunamadı: $filePath');
      }
    } catch (e) {
      throw Exception('Dosya silinirken hata: $e');
    }
  }
}
