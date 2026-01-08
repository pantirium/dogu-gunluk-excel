import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rapor_excel/screens/home_screen.dart';
import 'package:rapor_excel/bloc/excel_export/excel_export_bloc.dart';
import 'package:rapor_excel/services/excel_service.dart';
import 'package:rapor_excel/services/timezone_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TimezoneService.initialize();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ExcelExportBloc(ExcelService()),
      child: MaterialApp(
        title: 'Excel Dışa Aktarım',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
