import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../app_theme.dart';
import '../database/database_helper.dart';
import '../models/song.dart';

class AddSongScreen extends StatefulWidget {
  const AddSongScreen({super.key});

  @override
  State<AddSongScreen> createState() => _AddSongScreenState();
}

class _AddSongScreenState extends State<AddSongScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  final _titleCtrl = TextEditingController();
  final _artistCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  String? _pickedFilePath;
  String? _pickedFileName;
  bool _saving = false;
  double _downloadProgress = 0;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    _titleCtrl.dispose();
    _artistCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: false,
    );
    if (result != null && result.files.single.path != null) {
      final file = result.files.single;
      setState(() {
        _pickedFilePath = file.path;
        _pickedFileName = file.name;
        if (_titleCtrl.text.isEmpty) {
          _titleCtrl.text = p.basenameWithoutExtension(file.name);
        }
      });
    }
  }

  Future<void> _saveFromFile() async {
    if (!_formKey.currentState!.validate()) return;
    if (_pickedFilePath == null) {
      _showSnack('Selecciona un archivo de audio primero');
      return;
    }
    setState(() => _saving = true);
    try {
      final song = Song(
        title: _titleCtrl.text.trim(),
        artist: _artistCtrl.text.trim().isEmpty ? null : _artistCtrl.text.trim(),
        sourcePath: _pickedFilePath,
        sourceType: 'file',
        createdAt: DateTime.now(),
      );
      await DatabaseHelper().insertSong(song);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      _showSnack('Error al guardar: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveFromUrl() async {
    if (!_formKey.currentState!.validate()) return;
    final url = _urlCtrl.text.trim();
    setState(() { _saving = true; _downloadProgress = 0; });
    try {
      final dir = await getApplicationDocumentsDirectory();
      final fileName = 'song_${DateTime.now().millisecondsSinceEpoch}.mp3';
      final savePath = p.join(dir.path, 'songs', fileName);
      await Directory(p.join(dir.path, 'songs')).create(recursive: true);

      final dio = Dio();
      await dio.download(
        url,
        savePath,
        onReceiveProgress: (received, total) {
          if (total > 0 && mounted) {
            setState(() => _downloadProgress = received / total);
          }
        },
      );

      final song = Song(
        title: _titleCtrl.text.trim(),
        artist: _artistCtrl.text.trim().isEmpty ? null : _artistCtrl.text.trim(),
        sourcePath: savePath,
        sourceUrl: url,
        sourceType: 'url',
        createdAt: DateTime.now(),
      );
      await DatabaseHelper().insertSong(song);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      _showSnack('Error al descargar: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: const Color(0xFF2D0D3A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'Agregar Canción',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          bottom: TabBar(
            controller: _tab,
            indicatorColor: AppTheme.orangeStart,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            tabs: const [
              Tab(icon: Icon(Icons.folder_open_rounded), text: 'Desde Dispositivo'),
              Tab(icon: Icon(Icons.link_rounded), text: 'Desde Enlace'),
            ],
          ),
        ),
        body: Form(
          key: _formKey,
          child: TabBarView(
            controller: _tab,
            children: [
              _buildFileTab(),
              _buildUrlTab(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCommonFields() {
    return Column(
      children: [
        _GlassField(
          controller: _titleCtrl,
          label: 'Título *',
          icon: Icons.title_rounded,
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Ingresa un título' : null,
        ),
        const SizedBox(height: 16),
        _GlassField(
          controller: _artistCtrl,
          label: 'Artista (opcional)',
          icon: Icons.person_rounded,
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildFileTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 8),
          _buildCommonFields(),
          GestureDetector(
            onTap: _pickedFilePath != null ? null : _pickFile,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppTheme.cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _pickedFilePath != null
                      ? AppTheme.orangeStart.withOpacity(0.6)
                      : AppTheme.cardBorder,
                  width: _pickedFilePath != null ? 2 : 1,
                ),
              ),
              child: Column(
                children: [
                  ShaderMask(
                    shaderCallback: (b) => AppTheme.mainGradient.createShader(b),
                    child: Icon(
                      _pickedFilePath != null
                          ? Icons.audio_file_rounded
                          : Icons.cloud_upload_rounded,
                      size: 56,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _pickedFileName ?? 'Toca para seleccionar un archivo de audio',
                    style: TextStyle(
                      color: _pickedFilePath != null ? Colors.white : Colors.white54,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (_pickedFilePath != null) ...[
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: _pickFile,
                      icon: const Icon(Icons.swap_horiz_rounded, color: AppTheme.orangeStart),
                      label: const Text('Cambiar archivo',
                          style: TextStyle(color: AppTheme.orangeStart)),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),
          if (_saving)
            const CircularProgressIndicator(color: AppTheme.orangeStart)
          else
            GradientButton(
              label: 'Guardar Canción',
              icon: Icons.save_rounded,
              onTap: _saveFromFile,
            ),
        ],
      ),
    );
  }

  Widget _buildUrlTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 8),
          _buildCommonFields(),
          _GlassField(
            controller: _urlCtrl,
            label: 'URL del audio',
            icon: Icons.link_rounded,
            keyboardType: TextInputType.url,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Ingresa una URL';
              final uri = Uri.tryParse(v.trim());
              if (uri == null || !uri.hasScheme) return 'URL inválida';
              return null;
            },
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.purpleEnd.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.purpleEnd.withOpacity(0.2)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline_rounded, color: AppTheme.purpleEnd, size: 18),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'El audio se descargará a tu dispositivo.\nFormatos soportados: MP3, WAV, AAC, OGG.',
                    style: TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          if (_saving) ...[
            LinearProgressIndicator(
              value: _downloadProgress > 0 ? _downloadProgress : null,
              backgroundColor: AppTheme.cardBorder,
              color: AppTheme.orangeStart,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 12),
            Text(
              _downloadProgress > 0
                  ? 'Descargando ${(_downloadProgress * 100).toStringAsFixed(0)}%...'
                  : 'Preparando descarga...',
              style: const TextStyle(color: Colors.white60, fontSize: 13),
            ),
          ] else
            GradientButton(
              label: 'Descargar y Guardar',
              icon: Icons.download_rounded,
              onTap: _saveFromUrl,
            ),
        ],
      ),
    );
  }
}

class _GlassField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  const _GlassField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppTheme.orangeStart, size: 20),
      ),
      validator: validator,
    );
  }
}
