import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbit/core/utils/app_error_handler.dart';
import 'package:orbit/features/feed/models/product_post.dart';
import 'package:orbit/features/feed/widgets/product_post_card.dart';
import 'package:orbit/features/feed/widgets/product_post_shimmer.dart';
import 'package:orbit/features/selling_studio/repositories/product_repository.dart';

class SearchScreen extends ConsumerStatefulWidget {
  final String? category;
  final List<String>? categories;

  const SearchScreen({super.key, this.category, this.categories});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<ProductPost> _results = [];
  bool _isLoading = false;
  Timer? _debounce;

  List<String>? get _effectiveCategories {
    if (widget.categories != null && widget.categories!.isNotEmpty) {
      return widget.categories;
    }
    if (widget.category != null && widget.category!.isNotEmpty) {
      return [widget.category!];
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    if (_effectiveCategories != null) {
      _performSearch('');
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _performSearch(value);
    });
  }

  Future<void> _performSearch(String query) async {
    setState(() => _isLoading = true);

    try {
      final filtered = await ref.read(productRepositoryProvider).searchProducts(
            categories: _effectiveCategories,
            query: query,
            limit: 50,
          );

      if (mounted) {
        setState(() {
          _results = filtered;
        });
      }
    } catch (e) {
      if (mounted) {
        AppErrorHandler.showError(context, e);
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
          autofocus: _effectiveCategories == null,
          decoration: InputDecoration(
            hintText: widget.category != null ? 'Search in ${widget.category}...' : 'Search products...',
            border: InputBorder.none,
          ),
          onChanged: _onSearchChanged,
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
