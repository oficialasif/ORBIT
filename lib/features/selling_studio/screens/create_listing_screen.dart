import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/services/cloudinary_service.dart';
import '../repositories/product_repository.dart';
import '../../feed/models/product_post.dart';
import '../../feed/models/category_model.dart' as cat_model;
import '../../auth/providers/user_provider.dart';
import 'dart:io';
import 'package:flutter/foundation.dart'; // for kIsWeb
import '../../../../core/providers/navigation_provider.dart';
import 'package:permission_handler/permission_handler.dart';

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepository(FirebaseFirestore.instance);
});

class CreateListingScreen extends ConsumerStatefulWidget {
  final ProductPost? editProduct;
  final bool isMainTab;
  const CreateListingScreen({super.key, this.editProduct, this.isMainTab = false});

  @override
  ConsumerState<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends ConsumerState<CreateListingScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedCategory;
  String _selectedCondition = 'new';
  bool _priceNegotiable = false;
  bool _boostPost = false;
  bool _termsAccepted = false;
  
  // Real Integration
  List<XFile> _selectedImages = [];
  // Keep track of existing images separately if needed, or mix them.
  // For simplicity, let's say we only handle adding NEW images or keeping ALL old ones.
  // But a better approach is to load URL strings.
  // Let's change _selectedImages to handle both URLs and XFiles, or just convert logic.
  // Actually, easiest is to just populate controllers and handle images specifically.
  
  List<String> _existingImageUrls = []; // For edit mode

  bool _isLoading = false;
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _locationController = TextEditingController(text: 'Dhaka, Mirpur');

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.editProduct != null) {
      final p = widget.editProduct!;
      _titleController.text = p.title;
      _priceController.text = p.price.toString();
      _descriptionController.text = p.description;
      _locationController.text = p.location;
      
      _selectedCategory = p.category;
      _selectedCondition = p.condition;
      _existingImageUrls = List.from(p.images);
      
      // We don't load boost state for editing usually as it's a one-time payment action,
      // or we disable it if already boosted.
    }
  }

  Future<void> _showImageSelectionModal() async {
    final remainingSlots = 3 - (_selectedImages.length + _existingImageUrls.length);
    if (remainingSlots <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Maximum 3 photos allowed')));
      return;
    }

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: AppColors.primary),
              title: const Text('Take a Photo'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: AppColors.secondary),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    // Permission Check
    Permission permission = source == ImageSource.camera ? Permission.camera : (Platform.isAndroid ? Permission.storage : Permission.photos);
    
    // For Android 13+, separate permissions
    if (Platform.isAndroid && source == ImageSource.gallery) {
       final sdkInt = 33; // Mocking check, usually device_info
       // We can just rely on pickMultiImage handling implementation or request photos
       if (await Permission.photos.request().isGranted) {
         // good
       } else if (await Permission.storage.request().isGranted) {
         // good
       }
       // If camera
    }
    
    if (source == ImageSource.camera) {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Camera permission is required')));
        return;
      }
    }

    try {
      if (source == ImageSource.camera) {
        final XFile? image = await _picker.pickImage(source: ImageSource.camera, imageQuality: 80);
        if (image != null) {
          setState(() {
            _selectedImages.add(image);
          });
        }
      } else {
        // Gallery - Multi selection
        final List<XFile> images = await _picker.pickMultiImage(imageQuality: 80);
        if (images.isNotEmpty) {
           final totalImages = _selectedImages.length + _existingImageUrls.length + images.length;
           if (totalImages > 3) {
             if (!mounted) return;
             ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Maximum 3 photos allowed. Some images were not added.')));
             
             // Add only up to limit
             final slots = 3 - (_selectedImages.length + _existingImageUrls.length);
             setState(() {
               _selectedImages.addAll(images.take(slots));
             });
           } else {
             setState(() {
               _selectedImages.addAll(images);
             });
           }
        }
      }
    } catch (e) {
      print("Error picking image: $e");
    }
  }

  void _removeNewImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  void _removeExistingImage(int index) {
      setState(() {
        _existingImageUrls.removeAt(index);
      });
  }

  Future<void> _submitListing() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedImages.isEmpty && _existingImageUrls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please upload at least 1 photo')));
      return;
    }
    
    final user = ref.read(userProvider).value;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('You must be logged in')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Upload NEW Images
      List<String> finalImageUrls = List.from(_existingImageUrls);
      
      for (var img in _selectedImages) {
        String? url = await CloudinaryService.uploadImage(img);
        if (url != null) finalImageUrls.add(url);
      }

      if (finalImageUrls.isEmpty) throw Exception("Image upload failed");

      // 2. Create/Update Product
      final isEdit = widget.editProduct != null;
      final productId = isEdit ? widget.editProduct!.id : const Uuid().v4();
      final createdAt = isEdit ? widget.editProduct!.createdAt : DateTime.now();

      final product = ProductPost(
        id: productId,
        userId: user.uid,
        userName: user.displayName ?? 'User',
        userAvatarUrl: user.photoUrl ?? '',
        createdAt: createdAt,
        description: _descriptionController.text.trim(),
        price: double.tryParse(_priceController.text) ?? 0.0,
        images: finalImageUrls,
        category: _selectedCategory!,
        condition: _selectedCondition,
        location: _locationController.text,
        title: _titleController.text.trim(),
        isBoosted: _boostPost, // If editing, we might overwrite, handle with care.
      );

      // 3. Save to Firestore
      if (isEdit) {
         await ref.read(productRepositoryProvider).updateProduct(product);
         if (!mounted) return;
         Navigator.pop(context);
         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Product Updated Successfully!')));
      } else {
         await ref.read(productRepositoryProvider).createProduct(product);
         if (!mounted) return;
         
         if (widget.isMainTab) {
           // If in main tab, switch to home screen instead of popping
           // Also clear form if needed, but for now just switch
           ref.read(navigationProvider.notifier).setIndex(0);
           // We also need to notify MainScreen to switch page, but since we are inside it,
           // triggering provider change might be enough if MainScreen listens to it.
           // However, MainScreen uses PageController. We might need a global event or just let user discover
           // For simplicity in this structure: Just show snackbar. 
           // Ideally we should reset the form.
           setState(() {
             _titleController.clear();
             _priceController.clear();
             _descriptionController.clear();
             _selectedImages.clear();
             _selectedCategory = null;
           });
         } else {
           Navigator.pop(context);
         }
         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Product Published Successfully!')));
      }

    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    // Split titles
    String getMainTitle(String text) => text.split('•').first.trim();
    String getSubTitle(String text) => text.contains('•') ? text.split('•').last.trim() : '';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: widget.isMainTab ? null : IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: Column(
          children: [
            Text(getMainTitle(l10n.sellProduct), style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 18)),
            if (getSubTitle(l10n.sellProduct).isNotEmpty)
              Text(getSubTitle(l10n.sellProduct), style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ],
        ),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.more_vert, color: AppColors.textPrimary)),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Photo Upload Section
              _SectionHeader(title: l10n.uploadPhotos, isRequired: true),
              Text(l10n.min3Photos, style: const TextStyle(color: Colors.grey, fontSize: 12)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(3, (index) {
                  // Determine what is in this slot
                  // Order: Existing Images first, then New Images
                  final existingCount = _existingImageUrls.length;
                  final newCount = _selectedImages.length;
                  
                  bool hasExisting = index < existingCount;
                  bool hasNew = !hasExisting && (index < existingCount + newCount);
                  
                  ImageProvider? imageProvider;
                  if (hasExisting) {
                    imageProvider = NetworkImage(_existingImageUrls[index]);
                  } else if (hasNew) {
                    final newIndex = index - existingCount;
                    imageProvider = kIsWeb 
                        ? NetworkImage(_selectedImages[newIndex].path) 
                        : FileImage(File(_selectedImages[newIndex].path)) as ImageProvider;
                  }

                  return Expanded(
                    child: GestureDetector(
                      onTap: () {
                         if (hasExisting) {
                           _removeExistingImage(index);
                         } else if (hasNew) {
                           _removeNewImage(index - existingCount);
                         } else {
                           _showImageSelectionModal();
                         }
                      },
                      child: Container(
                        height: 100,
                        margin: EdgeInsets.only(right: index == 2 ? 0 : 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: (hasExisting || hasNew) ? AppColors.primary : Colors.grey.shade300, style: BorderStyle.solid),
                          borderRadius: BorderRadius.circular(12),
                          image: imageProvider != null ? DecorationImage(
                             image: imageProvider,
                             fit: BoxFit.cover,
                          ) : null,
                        ),
                        child: (hasExisting || hasNew) ? Align(
                          alignment: Alignment.topRight,
                          child: Container(
                             margin: const EdgeInsets.all(4),
                             decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                             child: const Icon(Icons.close, size: 16, color: Colors.red),
                          ),
                        ) : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.camera_alt, color: Colors.grey),
                            const SizedBox(height: 4),
                            Text(
                              index == 0 ? l10n.photo1 : index == 1 ? l10n.photo2 : l10n.photo3, 
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                            const Text('Required', style: TextStyle(fontSize: 10, color: Colors.red)),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              
              // Photo Tips
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFDE7), // Light Yellow
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lightbulb, color: AppColors.secondary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(getMainTitle(l10n.photoTips), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.brown)),
                          Text(l10n.photoTipsText, style: const TextStyle(fontSize: 12, color: Colors.brown)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              
              // Product Title
              _Label(text: l10n.productTitle, isRequired: true),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titleController,
                validator: (val) => val == null || val.isEmpty ? 'Title is required' : null,
                decoration: InputDecoration(
                  hintText: l10n.titleHint,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.grey)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                ),
              ),
              const SizedBox(height: 16),
              
              // Category
              _Label(text: l10n.category, isRequired: true),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                validator: (val) => val == null ? 'Category is required' : null,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.grey)),
                   enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                   contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                hint: Text(getMainTitle(l10n.selectCategory)),
                items: cat_model.Category.getAllCategories(l10n).map((e) => DropdownMenuItem(
                  value: e.id, 
                  child: Text(e.nameBuilder(l10n)),
                )).toList(),
                onChanged: (val) => setState(() => _selectedCategory = val),
              ),
              const SizedBox(height: 16),
              
              // Price
              _Label(text: l10n.price, isRequired: true),
              const SizedBox(height: 8),
              TextFormField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                validator: (val) => val == null || val.isEmpty ? 'Price is required' : null,
                decoration: InputDecoration(
                  prefixText: '৳ ',
                  hintText: '0',
                  filled: true,
                   fillColor: Colors.white,
                   border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.grey)),
                   enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                   contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                ),
              ),
              Row(
                children: [
                  Checkbox(
                     value: _priceNegotiable, 
                     onChanged: (val) => setState(() => _priceNegotiable = val!),
                     activeColor: AppColors.primary,
                     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                  ),
                  Text(getMainTitle(l10n.priceNegotiable), style: const TextStyle(fontSize: 14)),
                ],
              ),
              const SizedBox(height: 16),
              
              // Condition
              _Label(text: l10n.condition, isRequired: true),
              const SizedBox(height: 8),
              Row(
                children: [
                   _ConditionChip(label: l10n.conditionNew, value: 'new', groupValue: _selectedCondition, onChanged: (v) => setState(() => _selectedCondition = v)),
                   const SizedBox(width: 8),
                   _ConditionChip(label: l10n.conditionExcellent, value: 'excellent', groupValue: _selectedCondition, onChanged: (v) => setState(() => _selectedCondition = v)),
                   const SizedBox(width: 8),
                   _ConditionChip(label: l10n.conditionGood, value: 'good', groupValue: _selectedCondition, onChanged: (v) => setState(() => _selectedCondition = v)),
                ],
              ),
               const SizedBox(height: 16),
               
               // Description
              _Label(text: l10n.description, isRequired: true),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                maxLines: 5,
                validator: (val) => val == null || val.isEmpty ? 'Description is required' : null,
                decoration: InputDecoration(
                  hintText: l10n.descHint,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.grey)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),
              const SizedBox(height: 16),
              
               // Location
              _Label(text: l10n.location, isRequired: true),
              const SizedBox(height: 8),
              TextFormField(
                controller: _locationController,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.location_on, color: Colors.grey),
                  filled: true,
                   fillColor: Colors.white,
                   border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.grey)),
                   enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                   contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                ),
              ),
               const SizedBox(height: 8),
               Row(
                 children: [
                   const Icon(Icons.my_location, size: 16, color: AppColors.primary),
                   const SizedBox(width: 4),
                   Text(getMainTitle(l10n.useCurrentLocation), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12)),
                 ],
               ),
               const SizedBox(height: 24),
               
               // Boost Card
               Container(
                 padding: const EdgeInsets.all(16),
                 decoration: BoxDecoration(
                   gradient: const LinearGradient(
                     colors: [Color(0xFFFFB800), Color(0xFFFFE082)], // Amber Gradient
                   ),
                   borderRadius: BorderRadius.circular(16),
                   border: Border.all(color: Colors.amber),
                 ),
                 child: Column(
                   children: [
                     Row(
                       children: [
                         Container(padding: const EdgeInsets.all(8), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.bolt, color: Colors.amber)),
                         const SizedBox(width: 12),
                         Expanded(
                           child: Column(
                             crossAxisAlignment: CrossAxisAlignment.start,
                             children: [
                               Text(l10n.boostPost, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
                               Text(l10n.boostDesc, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                             ],
                           ),
                         ),
                         Switch(
                           value: _boostPost,
                           onChanged: (val) => setState(() => _boostPost = val),
                           activeColor: Colors.white,
                           activeTrackColor: Colors.black,
                         ),
                       ],
                     ),
                     if (_boostPost) ...[
                       const Divider(color: Colors.black12),
                       Row(
                         mainAxisAlignment: MainAxisAlignment.spaceBetween,
                         children: [
                           Column(
                             crossAxisAlignment: CrossAxisAlignment.start,
                             children: [
                               Text(getMainTitle(l10n.cost), style: const TextStyle(color: Colors.black54, fontSize: 12)),
                               Text(l10n.currentBalance(12), style: const TextStyle(fontSize: 10, color: Colors.black45)),
                             ],
                           ),
                           Row(
                             children: [
                               const Icon(Icons.bolt, size: 16, color: Colors.black87),
                               const SizedBox(width: 4),
                               Text('2 ${l10n.credits}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
                             ],
                           ),
                         ],
                       ),
                     ],
                   ],
                 ),
               ),
               const SizedBox(height: 24),
               
               // Terms & Submit
               Row(
                 children: [
                   Checkbox(
                     value: _termsAccepted,
                     onChanged: (val) => setState(() => _termsAccepted = val!),
                     activeColor: AppColors.primary,
                     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                   ),
                   Expanded(child: Text(l10n.confirmTerms, style: const TextStyle(fontSize: 12, color: Colors.grey))),
                 ],
               ),
               const SizedBox(height: 16),
               
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _termsAccepted && !_isLoading
                      ? _submitListing
                      : null,
                    icon: _isLoading 
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                      : const Icon(Icons.check_circle, color: Colors.white),
                    label: Text(_isLoading ? 'Publishing...' : getMainTitle(l10n.publishProduct)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
               const SizedBox(height: 12),
               const Center(child: Text('Post goes live in 5 minutes', style: TextStyle(color: Colors.grey, fontSize: 10))),
               const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final bool isRequired;
  const _SectionHeader({required this.title, this.isRequired = false});

  @override
  Widget build(BuildContext context) {
    String getMainTitle(String text) => text.split('•').first.trim();
    String getSubTitle(String text) => text.contains('•') ? text.split('•').last.trim() : '';
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
         RichText(
          text: TextSpan(
            text: getMainTitle(title),
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.bold),
            children: [
              if (getSubTitle(title).isNotEmpty)
                 TextSpan(text: ' • ${getSubTitle(title)}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
              if (isRequired)
                 const TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
         if (title.contains('Upload')) // Hack for specific header action
           Container(
             padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
             decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(12)),
             child: const Text('0/3', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
           ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  final bool isRequired;
  const _Label({required this.text, this.isRequired = false});
  
  @override
  Widget build(BuildContext context) {
      String getMainTitle(String t) => t.split('•').first.trim();
      String getSubTitle(String t) => t.contains('•') ? t.split('•').last.trim() : '';

      return RichText(
        text: TextSpan(
          text: getMainTitle(text),
          style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 14),
          children: [
             if (getSubTitle(text).isNotEmpty)
                TextSpan(text: ' • ${getSubTitle(text)}', style: const TextStyle(color: AppColors.textSecondary)),
             if (isRequired)
                const TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
          ],
        ),
      );
  }
}

class _ConditionChip extends StatelessWidget {
  final String label;
  final String value;
  final String? groupValue;
  final Function(String) onChanged;

  const _ConditionChip({required this.label, required this.value, required this.groupValue, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isSelected = value == groupValue;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? AppColors.primary : Colors.grey.shade300),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}
