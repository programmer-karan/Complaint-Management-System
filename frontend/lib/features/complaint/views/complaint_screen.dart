import 'dart:io';

import 'package:cms/core/theme/app_colors.dart';
import 'package:cms/core/widgets/primary_button.dart';
import 'package:cms/features/complaint/viewmodels/complaint_viewmodel.dart';
import 'package:cms/features/complaint/models/complaint_state.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cms/features/dashboard/viewmodels/dashboard_viewmodel.dart';

class ComplaintScreen extends ConsumerStatefulWidget {
  const ComplaintScreen({super.key});

  @override
  ConsumerState<ComplaintScreen> createState() => _ComplaintScreenState();
}

class _ComplaintScreenState extends ConsumerState<ComplaintScreen> {
  final _pageController = PageController();
  int _currentStep = 0;

  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _selectedCategory = '';

  final List<String> _categories = [
    'Facilities & Maintenance',
    'IT & Technical Support',
    'Academics',
    'Hostel & Accommodation',
    'Administration',
    'Other'
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep == 0 && _selectedCategory.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a category')));
      return;
    }
    if (_currentStep == 1 && !_formKey.currentState!.validate()) {
      return;
    }

    if (_currentStep < 2) {
      _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
      setState(() => _currentStep++);
    } else {
      _submit();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      _pageController.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
      setState(() => _currentStep--);
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _pickImages() async {
    final picked = await ImagePicker().pickMultiImage(imageQuality: 90);
    if (picked.isEmpty) return;
    ref.read(complaintViewModelProvider.notifier).addImages(picked.map((f) => f.path).toList());
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'xls', 'xlsx'],
    );
    if (result == null) return;
    ref.read(complaintViewModelProvider.notifier).addFiles(result.paths.whereType<String>().toList());
  }

  Future<void> _submit() async {
    await ref.read(complaintViewModelProvider.notifier).submit();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(complaintViewModelProvider);
    final theme = Theme.of(context);

    ref.listen<ComplaintState>(complaintViewModelProvider, (prev, next) {
      if (next.status == SubmitStatus.success) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Complaint submitted successfully!')));
        ref.read(complaintViewModelProvider.notifier).reset();
        ref.read(dashboardViewmodelProvider.notifier).loadData();
        Navigator.of(context).pop();
        return;
      }
      final err = next.error;
      if (err != null && err != prev?.error) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: theme.colorScheme.error));
      }
    });

    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        backgroundColor: cs.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _prevStep,
        ),
        title: const Text('New Complaint', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_currentStep + 1) / 3,
            backgroundColor: cs.surfaceContainerHighest,
            color: cs.primary,
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
            child: Row(
              children: [
                Text('Step ${_currentStep + 1} of 3', style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 13)),
                const Spacer(),
                Text(_getStepTitle(), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              ],
            ),
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildStep1Category(),
                _buildStep2Details(),
                _buildStep3Evidence(state),
              ],
            ),
          ),
          // Bottom Navigation
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -5)),
              ],
            ),
            child: SafeArea(
              child: PrimaryButton(
                text: _currentStep == 2 
                    ? (state.status == SubmitStatus.submitting || state.status == SubmitStatus.uploading ? 'Submitting...' : 'Submit Complaint') 
                    : 'Continue',
                isLoading: state.isLoading,
                onPressed: _nextStep,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getStepTitle() {
    switch (_currentStep) {
      case 0: return 'Select Category';
      case 1: return 'Complaint Details';
      case 2: return 'Add Evidence';
      default: return '';
    }
  }

  Widget _buildStep1Category() {
    final cs = Theme.of(context).colorScheme;
    return ListView.separated(
      padding: const EdgeInsets.all(24),
      itemCount: _categories.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final cat = _categories[index];
        final isSelected = _selectedCategory == cat;
        return GestureDetector(
          onTap: () {
            setState(() => _selectedCategory = cat);
            ref.read(complaintViewModelProvider.notifier).setCategory(cat.toLowerCase().replaceAll(' ', '_'));
          },
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isSelected ? cs.primaryContainer.withValues(alpha: 0.1) : cs.surfaceContainerLow,
              border: Border.all(
                color: isSelected ? cs.primary : cs.outlineVariant.withValues(alpha: 0.5),
                width: isSelected ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(
                  isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                  color: isSelected ? cs.primary : cs.outline,
                ),
                const SizedBox(width: 16),
                Text(
                  cat,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? cs.primary : cs.onSurface,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStep2Details() {
    final cs = Theme.of(context).colorScheme;
    final state = ref.watch(complaintViewModelProvider);
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('What is the issue?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                hintText: 'e.g., Broken projector in Room 302',
                filled: true,
                fillColor: cs.surfaceContainerLow,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
              onChanged: ref.read(complaintViewModelProvider.notifier).setTitle,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Title is required' : null,
            ),
            const SizedBox(height: 24),
            const Text('Provide more details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descCtrl,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Describe the issue, when it started, and how it affects you...',
                filled: true,
                fillColor: cs.surfaceContainerLow,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
              onChanged: ref.read(complaintViewModelProvider.notifier).setDescription,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Description is required' : null,
            ),
            const SizedBox(height: 32),
            const Text('Options', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            _buildOptionTile(
              icon: Icons.priority_high,
              title: 'Priority Level',
              trailing: DropdownButton<String>(
                value: state.priority,
                underline: const SizedBox(),
                items: ['low', 'medium', 'high', 'urgent'].map((p) => DropdownMenuItem(value: p, child: Text(p.toUpperCase()))).toList(),
                onChanged: (v) => ref.read(complaintViewModelProvider.notifier).setPriority(v!),
              ),
            ),
            const SizedBox(height: 8),
            _buildOptionTile(
              icon: Icons.visibility_off_outlined,
              title: 'Submit Anonymously',
              trailing: Switch(
                value: state.isAnonymous,
                onChanged: ref.read(complaintViewModelProvider.notifier).setAnonymous,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionTile({required IconData icon, required String title, required Widget trailing}) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: cs.primary),
          const SizedBox(width: 12),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
          const Spacer(),
          trailing,
        ],
      ),
    );
  }

  Widget _buildStep3Evidence(ComplaintState state) {
    final cs = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Attach Evidence (Optional)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text('Photos or documents help us resolve the issue faster.', style: TextStyle(color: cs.onSurfaceVariant)),
          const SizedBox(height: 24),

          // Upload Buttons
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: state.isLoading ? null : _pickImages,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: cs.outlineVariant, style: BorderStyle.solid),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.add_photo_alternate_outlined, size: 32, color: cs.primary),
                        const SizedBox(height: 8),
                        const Text('Add Photos', style: TextStyle(fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: GestureDetector(
                  onTap: state.isLoading ? null : _pickFiles,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: cs.outlineVariant, style: BorderStyle.solid),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.upload_file_outlined, size: 32, color: cs.primary),
                        const SizedBox(height: 8),
                        const Text('Add Documents', style: TextStyle(fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),

          if (state.imagePaths.isNotEmpty) ...[
            Text('Photos (${state.imagePaths.length})', style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            _ImageGrid(
              paths: state.imagePaths,
              onRemove: state.isLoading ? null : ref.read(complaintViewModelProvider.notifier).removeImage,
            ),
            const SizedBox(height: 24),
          ],

          if (state.filePaths.isNotEmpty) ...[
            Text('Documents (${state.filePaths.length})', style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            _FileList(
              paths: state.filePaths,
              onRemove: state.isLoading ? null : ref.read(complaintViewModelProvider.notifier).removeFile,
            ),
          ],

          if (state.status == SubmitStatus.uploading) ...[
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Uploading files...'),
                Text('${(state.uploadProgress * 100).toInt()}%'),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: state.uploadProgress, color: AppColors.primary),
          ],
        ],
      ),
    );
  }
}

class _ImageGrid extends StatelessWidget {
  final List<String> paths;
  final void Function(String)? onRemove;

  const _ImageGrid({required this.paths, this.onRemove});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: paths.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemBuilder: (_, i) => Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(File(paths[i]), fit: BoxFit.cover),
          ),
          if (onRemove != null)
            Positioned(
              top: 4,
              right: 4,
              child: GestureDetector(
                onTap: () => onRemove!(paths[i]),
                child: const CircleAvatar(
                  radius: 12,
                  backgroundColor: Colors.black54,
                  child: Icon(Icons.close, size: 14, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FileList extends StatelessWidget {
  final List<String> paths;
  final void Function(String)? onRemove;

  const _FileList({required this.paths, this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: paths
          .map(
            (p) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.picture_as_pdf, color: AppColors.error),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      p.split('/').last,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                  if (onRemove != null)
                    GestureDetector(
                      onTap: () => onRemove!(p),
                      child: const Icon(Icons.close, color: AppColors.outline, size: 20),
                    ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}
