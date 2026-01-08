import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cross_file/cross_file.dart';
import 'package:open_filex/open_filex.dart';
import 'package:rapor_excel/bloc/excel_export/excel_export_bloc.dart';
import 'package:rapor_excel/bloc/excel_export/excel_export_event.dart';
import 'package:rapor_excel/bloc/excel_export/excel_export_state.dart';
import 'package:rapor_excel/services/excel_service.dart';
import 'package:rapor_excel/services/timezone_service.dart';
import 'package:rapor_excel/screens/new_entry_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isSearchActive = false;

  @override
  void initState() {
    super.initState();
    // Ekran yüklendiğinde dosyaları yükle
    context.read<ExcelExportBloc>().add(const LoadExcelFilesEvent());
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text.toLowerCase();
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _shareFile(String filePath) async {
    try {
      await Share.shareXFiles(
        [XFile(filePath)],
        subject: 'Excel Dosyası',
        text: 'Excel dosyasını paylaşıyorum',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Paylaşma hatası: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _openFile(String filePath) async {
    try {
      final result = await OpenFilex.open(filePath);
      if (!mounted) return;
      
      if (result.type != ResultType.done) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Dosya açılamadı: ${result.message ?? "Bilinmeyen hata"}'),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Dosya açma hatası: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _deleteFile(String filePath, String fileName) async {
    if (!mounted) return;
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dosyayı Sil'),
        content: Text('"$fileName" dosyasını silmek istediğinize emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      context.read<ExcelExportBloc>().add(DeleteExcelFileEvent(filePath));
    }
  }

  @override
  Widget build(BuildContext context) {
      return Scaffold(
      appBar: AppBar(
        title: _isSearchActive
            ? Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  style: const TextStyle(color: Colors.black, fontSize: 16),
                  decoration: InputDecoration(
                    hintText: 'Dosya adı veya tarih ara...',
                    hintStyle: TextStyle(color: Colors.grey.shade600),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear, color: Colors.black),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _isSearchActive = false;
                          _searchQuery = '';
                        });
                      },
                    ),
                  ),
                ),
              )
            : const Text('Excel Dosyaları'),
        centerTitle: !_isSearchActive,
        elevation: 0,
        actions: [
          if (!_isSearchActive)
            IconButton(
              icon: const Icon(Icons.search),
              onPressed: () {
                setState(() {
                  _isSearchActive = true;
                });
              },
              tooltip: 'Ara',
            ),
        ],
      ),
      body: BlocConsumer<ExcelExportBloc, ExcelExportState>(
        listener: (context, state) {
          if (state is ExcelExportError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Hata: ${state.message}'),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is ExcelExportLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is ExcelFilesLoadedState) {
            if (state.files.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.table_chart_outlined,
                      size: 64,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Henüz Excel dosyası yok',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Yeni bilgi eklemek için + butonuna tıklayın',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              );
            }

            final latestFile = state.files.first;
            
            // Arama sorgusuna göre dosyaları filtrele
            Map<String, List<ExcelFileInfo>> filteredFilesByMonth = {};
            if (_searchQuery.isEmpty) {
              filteredFilesByMonth = state.filesByMonth;
            } else {
              for (var entry in state.filesByMonth.entries) {
                final filteredFiles = entry.value.where((file) {
                  final fileName = file.fileName.toLowerCase();
                  final dateStr = TimezoneService.formatDisplayDateShort(file.date).toLowerCase();
                  return fileName.contains(_searchQuery) || dateStr.contains(_searchQuery);
                }).toList();
                if (filteredFiles.isNotEmpty) {
                  filteredFilesByMonth[entry.key] = filteredFiles;
                }
              }
            }

            return RefreshIndicator(
              onRefresh: () async {
                context.read<ExcelExportBloc>().add(const LoadExcelFilesEvent());
              },
              child: CustomScrollView(
                slivers: [
                  // Arama ile eşleşen dosya yoksa "Dosya Bulunamadı" göster
                  if (filteredFilesByMonth.isEmpty && _searchQuery.isNotEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search_off,
                              size: 64,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Dosya Bulunamadı',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    // En son dosya kartından önce Ay/Yıl başlığı
                    SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Text(
                        TimezoneService.formatMonthYear(latestFile.date),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade800,
                        ),
                      ),
                    ),
                  ),
                  // En son dosya kartı
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Card(
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.blue.shade600,
                                Colors.blue.shade800,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.star,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'En Son Dosya',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                latestFile.fileName,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                TimezoneService.formatDisplayDate(latestFile.date),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () => _openFile(latestFile.filePath),
                                      icon: const Icon(Icons.open_in_new),
                                      label: const Text('Aç'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor: Colors.blue.shade800,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () => _shareFile(latestFile.filePath),
                                      icon: const Icon(Icons.share),
                                      label: const Text('Paylaş'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor: Colors.blue.shade800,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton(
                                    onPressed: () => _deleteFile(latestFile.filePath, latestFile.fileName),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red.shade600,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: const Icon(Icons.delete),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Aya göre gruplanmış dosya listesi
                  ...filteredFilesByMonth.entries.map((entry) {
                    return SliverMainAxisGroup(
                      slivers: [
                        // Ay başlığı
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                            child: Text(
                              entry.key,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ),
                        ),
                        // Bu ayın dosyaları
                        SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final file = entry.value[index];
                              final isLatest = file.filePath == latestFile.filePath;

                              // Listede en son dosyayı atla (zaten kartta gösteriliyor)
                              if (isLatest && index == 0 && entry.key == state.filesByMonth.keys.first) {
                                return const SizedBox.shrink();
                              }

                              return Card(
                                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                child: ListTile(
                                  title: Text(
                                    file.fileName,
                                    style: const TextStyle(fontWeight: FontWeight.w500),
                                  ),
                                  subtitle: Text(
                                    TimezoneService.formatDisplayDateShort(file.date),
                                  ),
                                  onTap: () => _openFile(file.filePath),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.share),
                                        onPressed: () => _shareFile(file.filePath),
                                        tooltip: 'Dışa Aktar / Paylaş',
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete, color: Colors.red),
                                        onPressed: () => _deleteFile(file.filePath, file.fileName),
                                        tooltip: 'Sil',
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                            childCount: entry.value.length,
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: 80), // FAB için boşluk
                    ),
                  ],
                ],
              ),
            );
          }

          return const Center(child: Text('Yükleniyor...'));
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const NewEntryScreen()),
          );

          if (result == true && mounted) {
            context.read<ExcelExportBloc>().add(const LoadExcelFilesEvent());
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Yeni Bilgi'),
        backgroundColor: Colors.blue,
      ),
    );
  }
}

