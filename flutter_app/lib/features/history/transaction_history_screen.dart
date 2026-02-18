import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/transaction_provider.dart';
import 'widgets/transaction_tile.dart';

class TransactionHistoryScreen extends ConsumerStatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  ConsumerState<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState
    extends ConsumerState<TransactionHistoryScreen> {
  String _statusFilter = 'all';
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    Future.microtask(
        () => ref.read(transactionProvider.notifier).fetchHistory());
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref
          .read(transactionProvider.notifier)
          .loadMore(status: _statusFilter);
    }
  }

  @override
  Widget build(BuildContext context) {
    final txnState = ref.watch(transactionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction History'),
      ),
      body: Column(
        children: [
          // Filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: ['all', 'completed', 'pending', 'processing', 'failed']
                  .map((status) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(
                            status == 'all'
                                ? 'All'
                                : status[0].toUpperCase() + status.substring(1),
                          ),
                          selected: _statusFilter == status,
                          selectedColor: Theme.of(context)
                              .colorScheme
                              .primary
                              .withOpacity(0.2),
                          onSelected: (selected) {
                            setState(() => _statusFilter = status);
                            ref
                                .read(transactionProvider.notifier)
                                .fetchHistory(status: status);
                          },
                        ),
                      ))
                  .toList(),
            ),
          ),

          // Transaction list
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref
                  .read(transactionProvider.notifier)
                  .fetchHistory(status: _statusFilter),
              child: txnState.isLoading && txnState.items.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : txnState.items.isEmpty
                      ? ListView(
                          children: [
                            const SizedBox(height: 100),
                            Center(
                              child: Column(
                                children: [
                                  Icon(Icons.history,
                                      size: 64, color: Colors.grey.shade400),
                                  const SizedBox(height: 16),
                                  const Text('No transactions found',
                                      style: TextStyle(color: Colors.grey)),
                                ],
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount: txnState.items.length +
                              (txnState.hasMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index >= txnState.items.length) {
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(16),
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }
                            final txn = txnState.items[index];
                            return TransactionTile(
                              transaction: txn,
                              onTap: () =>
                                  context.push('/history/${txn.id}'),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}
