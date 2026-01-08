import 'package:equatable/equatable.dart';

abstract class ExcelExportEvent extends Equatable {
  const ExcelExportEvent();

  @override
  List<Object> get props => [];
}

class LoadExcelFilesEvent extends ExcelExportEvent {
  const LoadExcelFilesEvent();
}

class AddEntryEvent extends ExcelExportEvent {
  final List<String> fieldValues;

  const AddEntryEvent(this.fieldValues);

  @override
  List<Object> get props => [fieldValues];
}

class ExportFileEvent extends ExcelExportEvent {
  final String filePath;

  const ExportFileEvent(this.filePath);

  @override
  List<Object> get props => [filePath];
}

class DeleteExcelFileEvent extends ExcelExportEvent {
  final String filePath;

  const DeleteExcelFileEvent(this.filePath);

  @override
  List<Object> get props => [filePath];
}
