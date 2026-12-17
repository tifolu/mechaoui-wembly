import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/news_model.dart';
import '../../providers/news_provider.dart';
import 'glossy_button.dart';
import 'news_image.dart';

/// Ouvre le formulaire d'ajout (item == null) ou de modification d'une actualité.
Future<void> showNewsForm(BuildContext context, {NewsItem? item}) {
  final provider = context.read<NewsProvider>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _NewsFormSheet(item: item, provider: provider),
  );
}

class _NewsFormSheet extends StatefulWidget {
  final NewsItem? item;
  final NewsProvider provider;

  const _NewsFormSheet({required this.item, required this.provider});

  @override
  State<_NewsFormSheet> createState() => _NewsFormSheetState();
}

class _NewsFormSheetState extends State<_NewsFormSheet> {
  late final TextEditingController _title =
  TextEditingController(text: widget.item?.title ?? '');
  late final TextEditingController _desc =
  TextEditingController(text: widget.item?.description ?? '');
  late final TextEditingController _image =
  TextEditingController(text: widget.item?.imageUrl ?? '');

  String? _titleError;
  String? _descError;

  XFile? _pickedImageFile;
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;

  bool get _validUrl {
    if (_pickedImageFile != null) return true;
    final u = Uri.tryParse(_image.text.trim());
    return u != null && (u.scheme == 'http' || u.scheme == 'https') && u.host.isNotEmpty;
  }

  bool get _hasContent =>
      _title.text.trim().isNotEmpty ||
          _desc.text.trim().isNotEmpty ||
          _image.text.trim().isNotEmpty ||
          _pickedImageFile != null;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _image.dispose();
    super.dispose();
  }

  /// Upload de l'image locale vers Firebase Storage
  Future<String> _uploadImageToStorage(XFile imageFile, String existingUrl) async {
    try {
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('news_images/${DateTime.now().millisecondsSinceEpoch}_${imageFile.name}');

      if (kIsWeb) {
        var bytes = await imageFile.readAsBytes();
        UploadTask uploadTask = storageRef.putData(bytes);
        TaskSnapshot snapshot = await uploadTask;
        return await snapshot.ref.getDownloadURL();
      } else {
        File file = File(imageFile.path);
        UploadTask uploadTask = storageRef.putFile(file);
        TaskSnapshot snapshot = await uploadTask;
        return await snapshot.ref.getDownloadURL();
      }
    } catch (e) {
      debugPrint('Erreur lors de l\'upload de l\'image : $e');
      return existingUrl;
    }
  }

  Future<void> _cancel() async {
    if (_hasContent) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('إلغاء الخبر ؟'),
            content: const Text('سيتم مسح جميع البيانات المدخلة.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child:
                const Text('رجوع', style: TextStyle(color: Colors.grey)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.red.shade600,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('تأكيد الإلغاء'),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    final desc = _desc.text.trim();
    setState(() {
      _titleError = title.isEmpty ? 'العنوان مطلوب' : null;
      _descError = desc.isEmpty ? 'الوصف مطلوب' : null;
    });
    if (title.isEmpty || desc.isEmpty) return;

    HapticFeedback.mediumImpact();
    setState(() => _isUploading = true);

    String imageUrl = _image.text.trim();

    // Si l'utilisateur a choisi un fichier local, on l'uploade d'abord sur Storage
    if (_pickedImageFile != null) {
      imageUrl = await _uploadImageToStorage(_pickedImageFile!, imageUrl);
    }

    final item = widget.item;
    if (item == null) {
      await widget.provider.addNews(title: title, description: desc, imageUrl: imageUrl);
    } else {
      await widget.provider.updateNews(item.id, title: title, description: desc, imageUrl: imageUrl);
    }

    if (mounted) {
      setState(() => _isUploading = false);
      Navigator.pop(context);
    }
  }

  InputDecoration _decoration(String label, IconData icon, {String? error}) {
    return InputDecoration(
      labelText: label,
      errorText: error,
      prefixIcon: Icon(icon, color: AppColors.bluePrimary, size: 20),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.bluePrimary, width: 1.4),
      ),
    );
  }

  // Halo dot (point avec auréole) — même style que NewsCard
  Widget _buildHaloDot(Color color) {
    return Container(
      width: 16,
      height: 16,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: color.withValues(alpha: 0.45), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 4,
            spreadRadius: 0.5,
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.item != null;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Bandeau dégradé sportif (Na7la -> Blue)
            Container(
              height: 4,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                gradient: const LinearGradient(
                  colors: [AppColors.na7laPrimary, AppColors.bluePrimary],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.na7laPrimary, AppColors.bluePrimary],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.bluePrimary.withValues(alpha: 0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.newspaper_rounded,
                      color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _buildHaloDot(AppColors.na7laPrimary),
                          const SizedBox(width: 6),
                          Text(
                            editing ? 'تعديل الخبر' : 'خبر جديد',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: AppColors.navy,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        editing ? "Modifier l'actualité" : 'Nouvelle actualité',
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: _decoration('العنوان', Icons.title_rounded, error: _titleError),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _desc,
              minLines: 4,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              decoration: _decoration('الوصف', Icons.notes_rounded, error: _descError),
            ),
            const SizedBox(height: 12),

            // Champ URL + Bouton d'upload de fichier local
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _image,
                    keyboardType: TextInputType.url,
                    onChanged: (_) => setState(() {}),
                    decoration: _decoration(
                        'رابط الصورة (https://...) أو اختر ملف',
                        Icons.image_outlined),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.bluePrimary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    minimumSize: const Size(48, 48),
                  ),
                  icon: const Icon(Icons.upload_file_rounded,
                      color: Colors.white),
                  tooltip: 'اختر ملف من الجهاز',
                  onPressed: () async {
                    final XFile? image =
                    await _picker.pickImage(source: ImageSource.gallery);
                    if (image != null) {
                      setState(() {
                        _pickedImageFile = image;
                        _image.text = image.name;
                      });
                    }
                  },
                ),
              ],
            ),
            if (_pickedImageFile != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.check_circle,
                      size: 16, color: Color(0xFF22C55E)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'تم اختيار الملف: ${_pickedImageFile!.name}',
                      style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF166534),
                          fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
            if (_validUrl) ...[
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.bluePrimary.withValues(alpha: 0.18),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.bluePrimary.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: SizedBox(
                    height: 150,
                    width: double.infinity,
                    child: _pickedImageFile != null
                        ? Image.file(File(_pickedImageFile!.path),
                        fit: BoxFit.cover)
                        : NewsImage(url: _image.text.trim()),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red.shade600,
                    side: BorderSide(color: Colors.red.shade300),
                    padding: const EdgeInsets.symmetric(
                        vertical: 14, horizontal: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _cancel,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text(
                    'إلغاء',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GlossyButton(
                    topColor: AppColors.bluePrimary,
                    bottomColor: AppColors.bluePrimary.withValues(alpha: 0.75),
                    icon: _isUploading ? Icons.hourglass_top : Icons.publish_rounded,
                    label: _isUploading ? 'جاري التحميل...' : (editing ? 'حفظ التعديلات' : 'نشر الخبر'),
                    onPressed: _isUploading ? () {} : _save,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}