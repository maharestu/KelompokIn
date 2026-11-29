import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/utils/file_formatter.dart';
import '../../core/utils/validators.dart';
import '../../providers/file_provider.dart';
import '../../providers/group_provider.dart';
import '../../providers/task_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';

/// Modal BottomSheet untuk Upload File sesuai Use Case:
/// - Pilih Kelompok Tujuan (`group_id`)
/// - Opsional kaitkan dengan Tugas (`task_id`)
/// - Pilih file nyata dari perangkat (`file_picker`) + validasi batas 10 MB
class UploadFileSheet extends StatefulWidget {
  final String? initialGroupId;

  const UploadFileSheet({
    super.key,
    this.initialGroupId,
  });

  static Future<void> show(
    BuildContext context, {
    String? initialGroupId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => UploadFileSheet(initialGroupId: initialGroupId),
    );
  }

  @override
  State<UploadFileSheet> createState() => _UploadFileSheetState();
}

class _UploadFileSheetState extends State<UploadFileSheet> {
  final _formKey = GlobalKey<FormState>();
  final _fileNameController = TextEditingController();

  String? _selectedGroupId;
  String? _selectedTaskId;
  String _selectedMimeType = 'application/pdf';
  int _selectedSizeBytes = 1024;
  List<int>? _selectedBytes;
  String? _selectedFilePath;
  bool _hasPickedRealFile = false;

  static const _samplePresets = [
    _SampleFilePreset(
      label: 'PDF · 1.8 MB',
      fileName: 'Dokumen_Proposal_Tim.pdf',
      mimeType: 'application/pdf',
      sizeBytes: 1850000,
    ),
    _SampleFilePreset(
      label: 'MP4 · 14.5 MB (Uji Batas >10MB)',
      fileName: 'Video_Demo_14MB.mp4',
      mimeType: 'video/mp4',
      sizeBytes: 15204352,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _fileNameController.text = _samplePresets.first.fileName;
    _selectedSizeBytes = _samplePresets.first.sizeBytes;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<FileProvider>().clearSubmitErrors();
      final groups = context.read<GroupProvider>().groups;
      final taskProvider = context.read<TaskProvider>();
      if (taskProvider.allTasks.isEmpty) {
        taskProvider.loadAllTasks(silent: true);
      }
      setState(() {
        _selectedGroupId = widget.initialGroupId ??
            (groups.isNotEmpty ? groups.first.id : null);
      });
    });
  }

  @override
  void dispose() {
    _fileNameController.dispose();
    super.dispose();
  }

  Future<void> _pickFileFromDevice() async {
    context.read<FileProvider>().clearSubmitErrors();
    try {
      final picked = await FilePicker.pickFile();
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final length = await picked.length() ?? bytes.length;
      if (!mounted) return;

      setState(() {
        _hasPickedRealFile = true;
        _fileNameController.text = picked.name;
        _selectedSizeBytes = length;
        _selectedBytes = bytes;
        _selectedFilePath = picked.path;
        _selectedMimeType = _guessMimeType(picked.name);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal membuka pemilih berkas perangkat.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  String _guessMimeType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.zip')) return 'application/zip';
    if (lower.endsWith('.docx')) {
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }
    return 'application/octet-stream';
  }

  void _applyPreset(_SampleFilePreset preset) {
    context.read<FileProvider>().clearSubmitErrors();
    setState(() {
      _hasPickedRealFile = false;
      _selectedBytes = null;
      _selectedFilePath = null;
      _fileNameController.text = preset.fileName;
      _selectedMimeType = preset.mimeType;
      _selectedSizeBytes = preset.sizeBytes;
    });
  }

  Future<void> _submit() async {
    final fileProvider = context.read<FileProvider>();
    fileProvider.clearSubmitErrors();

    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedGroupId == null || _selectedGroupId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih kelompok tujuan terlebih dahulu.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    final uploaded = await fileProvider.uploadFile(
      groupId: _selectedGroupId!,
      taskId: _selectedTaskId,
      fileName: _fileNameController.text,
      mimeType: _selectedMimeType,
      fileSizeBytes: _selectedSizeBytes,
      fileBytes: _selectedBytes,
      filePath: _selectedFilePath,
    );

    if (!mounted) return;

    if (uploaded != null) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('File "${uploaded.fileName}" berhasil diunggah.'),
          backgroundColor: AppColors.success,
        ),
      );
    } else if (fileProvider.submitError != null &&
        fileProvider.fieldErrors.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(fileProvider.submitError!),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final fileProvider = context.watch<FileProvider>();
    final groups = context.watch<GroupProvider>().groups;
    final tasks = context.watch<TaskProvider>().allTasks;

    final groupTasks = _selectedGroupId == null
        ? const []
        : tasks.where((t) => t.groupId == _selectedGroupId).toList();

    final isOverLimit = !FileFormatter.isWithinSizeLimit(_selectedSizeBytes);
    final sizeError = fileProvider.fieldErrors['file'] ??
        fileProvider.fieldErrors['file_size_bytes'];
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pagePadding,
        AppSpacing.lg,
        AppSpacing.pagePadding,
        bottomInset + AppSpacing.xxl,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Upload File Repositori',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Pilih kelompok tujuan dan berkas yang ingin dibagikan (maks. ${FileFormatter.maxUploadLabel}).',
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Kelompok Tujuan',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _selectedGroupId,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.groups_outlined, size: 20),
                  errorText: fileProvider.fieldErrors['group_id'],
                ),
                items: groups
                    .map(
                      (g) => DropdownMenuItem(
                        value: g.id,
                        child: Text(g.name),
                      ),
                    )
                    .toList(),
                onChanged: widget.initialGroupId != null
                    ? null
                    : (value) {
                        fileProvider.clearFieldError('group_id');
                        setState(() {
                          _selectedGroupId = value;
                          _selectedTaskId = null;
                        });
                      },
              ),
              if (groupTasks.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Kaitkan ke Tugas (Opsional)',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  initialValue: _selectedTaskId,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.assignment_outlined, size: 20),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Tidak dikaitkan ke tugas tertentu'),
                    ),
                    ...groupTasks.map(
                      (t) => DropdownMenuItem<String?>(
                        value: t.id,
                        child: Text(
                          t.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => _selectedTaskId = value),
                ),
              ],
              const SizedBox(height: 16),
              AppButton(
                label: _hasPickedRealFile
                    ? 'Ganti File dari Perangkat'
                    : 'Pilih File dari Perangkat',
                variant: AppButtonVariant.outlined,
                icon: Icons.attach_file_rounded,
                isCompact: true,
                onPressed:
                    fileProvider.isSubmitting ? null : _pickFileFromDevice,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _samplePresets.map((preset) {
                  final selected = !_hasPickedRealFile &&
                      _selectedSizeBytes == preset.sizeBytes &&
                      _fileNameController.text == preset.fileName;
                  return ChoiceChip(
                    label: Text(preset.label),
                    selected: selected,
                    selectedColor: AppColors.primaryLight,
                    onSelected: (_) => _applyPreset(preset),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _fileNameController,
                label: 'Nama File',
                hintText: 'Contoh: Laporan_Akhir.pdf',
                prefixIcon: Icons.insert_drive_file_outlined,
                validator: (v) =>
                    AppValidators.requiredField(v, 'Nama file'),
                serverError: fileProvider.fieldErrors['file_name'],
                onChanged: (_) => fileProvider.clearFieldError('file_name'),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isOverLimit || sizeError != null
                      ? AppColors.dangerLight
                      : AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: Row(
                  children: [
                    Icon(
                      isOverLimit || sizeError != null
                          ? Icons.warning_amber_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 18,
                      color: isOverLimit || sizeError != null
                          ? AppColors.danger
                          : AppColors.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        sizeError ??
                            (isOverLimit
                                ? 'Ukuran ${FileFormatter.formatBytes(_selectedSizeBytes)} melebihi batas maksimal ${FileFormatter.maxUploadLabel}.'
                                : 'Ukuran berkas: ${FileFormatter.formatBytes(_selectedSizeBytes)} (memenuhi batas maks. ${FileFormatter.maxUploadLabel}).'),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: isOverLimit || sizeError != null
                              ? AppColors.danger
                              : AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              AppButton(
                label: 'Upload File',
                icon: Icons.cloud_upload_rounded,
                isLoading: fileProvider.isSubmitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SampleFilePreset {
  final String label;
  final String fileName;
  final String mimeType;
  final int sizeBytes;

  const _SampleFilePreset({
    required this.label,
    required this.fileName,
    required this.mimeType,
    required this.sizeBytes,
  });
}
