import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rapor_excel/services/excel_service.dart';
import 'package:rapor_excel/services/timezone_service.dart';
import 'package:rapor_excel/bloc/excel_export/excel_export_event.dart';
import 'package:rapor_excel/bloc/excel_export/excel_export_state.dart';

class ExcelExportBloc extends Bloc<ExcelExportEvent, ExcelExportState> {
  final ExcelService _excelService;

  ExcelExportBloc(this._excelService) : super(const ExcelExportInitial()) {
    on<LoadExcelFilesEvent>(_onLoadExcelFiles);
    on<AddEntryEvent>(_onAddEntry);
    on<DeleteExcelFileEvent>(_onDeleteExcelFile);
  }

  Future<void> _onLoadExcelFiles(
    LoadExcelFilesEvent event,
    Emitter<ExcelExportState> emit,
  ) async {
    emit(const ExcelExportLoading());

    try {
      final files = await _excelService.listExcelFiles();
      
      // Dosyaları aya göre grupla
      final Map<String, List<ExcelFileInfo>> filesByMonth = {};
      for (var file in files) {
        final monthKey = TimezoneService.formatMonthYear(file.date);
        if (!filesByMonth.containsKey(monthKey)) {
          filesByMonth[monthKey] = [];
        }
        filesByMonth[monthKey]!.add(file);
      }

      emit(ExcelFilesLoadedState(
        files: files,
        filesByMonth: filesByMonth,
      ));
    } catch (e) {
      emit(ExcelExportError(e.toString()));
    }
  }

  Future<void> _onAddEntry(
    AddEntryEvent event,
    Emitter<ExcelExportState> emit,
  ) async {
    emit(const ExcelExportLoading());

    try {
      final filePath = await _excelService.createOrAppendExcelFile(event.fieldValues);
      emit(EntryAddedState(filePath));
      
      // Listeyi güncellemek için dosyaları yeniden yükle
      add(const LoadExcelFilesEvent());
    } catch (e) {
      emit(ExcelExportError(e.toString()));
    }
  }

  Future<void> _onDeleteExcelFile(
    DeleteExcelFileEvent event,
    Emitter<ExcelExportState> emit,
  ) async {
    try {
      await _excelService.deleteExcelFile(event.filePath);
      // Silme işleminden sonra dosyaları yeniden yükle
      final files = await _excelService.listExcelFiles();
      
      // Dosyaları aya göre grupla
      final Map<String, List<ExcelFileInfo>> filesByMonth = {};
      for (var file in files) {
        final monthKey = TimezoneService.formatMonthYear(file.date);
        if (!filesByMonth.containsKey(monthKey)) {
          filesByMonth[monthKey] = [];
        }
        filesByMonth[monthKey]!.add(file);
      }
      
      emit(ExcelFilesLoadedState(
        files: files,
        filesByMonth: filesByMonth,
      ));
    } catch (e) {
      emit(ExcelExportError(e.toString()));
    }
  }
}
