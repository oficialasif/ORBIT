import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:orbit/features/feed/models/product_post.dart';
import 'package:orbit/features/feed/widgets/product_post_card.dart';
import 'package:orbit/features/feed/widgets/product_post_shimmer.dart';

class SearchScreen extends StatefulWidget {
  final String? category;
  
  const SearchScreen({super.key, this.category});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<ProductPost> _results = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.category != null) {
      _performSearch('');
    }
  }

  Future<void> _performSearch(String query) async {
    setState(() => _isLoading = true);
    
    // Basic search on title (case-sensitive unfortunately in basic Firestore)
    // Production app would use Algolia or similar.
    // Hack: searching by array-contains-any or client side filtering for small datasets.
    // For this prototype: query startsWith or exact match, or client side filter.
    
    try {
      final snapshot = await FirebaseFirestore.instance.collection('products').get();
      final allProducts = snapshot.docs.map((doc) => ProductPost.fromMap(doc.data())).toList();
      
      final filtered = allProducts.where((p) {
        final matchesQuery = query.isEmpty || 
                             p.title.toLowerCase().contains(query.toLowerCase()) || 
                             p.description.toLowerCase().contains(query.toLowerCase());
        
        final matchesCategory = widget.category == null || 
                                p.category.toLowerCase() == widget.category!.toLowerCase();
                                
        return matchesQuery && matchesCategory;
      }).toList();

      setState(() {
        _results = filtered;
      });
    } catch (e) {
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          autofocus: widget.category == null,
          decoration: InputDecoration(
            hintText: widget.category != null ? 'Search in ${widget.category}...' : 'Search products...',
            border: InputBorder.none,
          ),
          onSubmitted: _performSearch,
          textInputAction: TextInputAction.search,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _performSearch(_searchController.text),
          ),
        ],
      ),
      body: _isLoading 
        ? ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: 3,
            itemBuilder: (context, index) => const ProductPostShimmer(),
          )
        : _results.isEmpty 
          ? const Center(child: Text('No results found'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _results.length,
              itemBuilder: (context, index) {
                return ProductPostCard(post: _results[index]);
              },
            ),
    );
  }
}
