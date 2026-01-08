import 'package:equatable/equatable.dart';
import 'package:rapor_excel/services/excel_service.dart';

abstract class ExcelExportState extends Equatable {
  const ExcelExportState();

  @override
  List<Object> get props => [];
}

class ExcelExportInitial extends ExcelExportState {
  const ExcelExportInitial();
}

class ExcelExportLoading extends ExcelExportState {
  const ExcelExportLoading();
}

class ExcelFilesLoadedState extends ExcelExportState {
  final List<ExcelFileInfo> files;
  final Map<String, List<ExcelFileInfo>> filesByMonth;

  const ExcelFilesLoadedState({
    required this.files,
    required this.filesByMonth,
  });

  @override
  List<Object> get props => [files, filesByMonth];
}

class EntryAddedState extends ExcelExportState {
  final String filePath;

  const EntryAddedState(this.filePath);

  @override
  List<Object> get props => [filePath];
}

class ExcelExportError extends ExcelExportState {
  final String message;

  const ExcelExportError(this.message);

  @override
  List<Object> get props => [message];
}
