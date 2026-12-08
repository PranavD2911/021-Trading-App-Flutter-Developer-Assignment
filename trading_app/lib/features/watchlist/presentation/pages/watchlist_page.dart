import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app/core/constants/stock_universe.dart';
import 'package:trading_app/core/widgets/empty_state.dart';
import 'package:trading_app/core/widgets/quote_flash_row.dart';
import 'package:trading_app/core/widgets/simulated_banner.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/presentation/bloc/market_bloc.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_bloc.dart';

class WatchlistPage extends StatelessWidget {
  const WatchlistPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<WatchlistBloc, WatchlistState>(
      listenWhen: (previous, current) =>
          previous.actionNonce != current.actionNonce &&
          current.actionMessage != null,
      listener: (context, state) {
        final message = state.actionMessage;
        if (message == null) {
          return;
        }
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Watchlist'),
          actions: const [
            _CreateButton(),
            _RenameButton(),
            _DeleteButton(),
            _AddButton(),
          ],
        ),
        body: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SimulatedTradingBanner(),
            _ActionBanner(),
            _WatchlistSwitcher(),
            Expanded(child: _WatchlistBody()),
          ],
        ),
      ),
    );
  }
}

class _ActionBanner extends StatelessWidget {
  const _ActionBanner();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<WatchlistBloc, WatchlistState, String?>(
      selector: (state) => state.actionMessage,
      builder: (context, message) {
        if (message == null) {
          return const SizedBox.shrink();
        }
        return Material(
          color: Theme.of(context).colorScheme.errorContainer,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              message,
              key: const Key('watchlist-error'),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WatchlistSwitcher extends StatelessWidget {
  const _WatchlistSwitcher();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WatchlistBloc, WatchlistState>(
      buildWhen: (previous, current) =>
          previous.lists != current.lists ||
          previous.activeId != current.activeId,
      builder: (context, state) {
        if (state.lists.isEmpty) {
          return const SizedBox.shrink();
        }
        return SizedBox(
          height: 56,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            itemCount: state.lists.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final list = state.lists[index];
              return ChoiceChip(
                key: Key('watchlist-chip-${list.id}'),
                label: Text(list.name),
                selected: list.id == state.activeId,
                onSelected: (_) => context.read<WatchlistBloc>().add(
                  WatchlistSelectRequested(list.id),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _WatchlistBody extends StatelessWidget {
  const _WatchlistBody();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WatchlistBloc, WatchlistState>(
      buildWhen: (previous, current) =>
          previous.lists != current.lists ||
          previous.activeId != current.activeId,
      builder: (context, state) {
        final active = state.active;
        if (active == null) {
          return EmptyState(
            key: const Key('watch-none'),
            icon: Icons.star_outline,
            title: 'No watchlists',
            message: 'Create a watchlist to follow stocks.',
            actionLabel: 'Create watchlist',
            onAction: () => _promptCreate(context),
          );
        }
        if (active.symbols.isEmpty) {
          return EmptyState(
            key: const Key('watch-empty'),
            icon: Icons.playlist_add,
            title: '${active.name} is empty',
            message: 'Add one of the ten stocks.',
            actionLabel: 'Add stock',
            onAction: () => _promptAdd(context, active),
          );
        }
        return ReorderableListView.builder(
          buildDefaultDragHandles: false,
          itemCount: active.symbols.length,
          onReorderItem: (oldIndex, newIndex) {
            context.read<WatchlistBloc>().add(
              WatchlistReorderRequested(
                id: active.id,
                oldIndex: oldIndex,
                newIndex: newIndex,
              ),
            );
          },
          itemBuilder: (context, index) {
            final symbol = active.symbols[index];
            return _WatchlistRow(
              key: ValueKey(symbol),
              listId: active.id,
              symbol: symbol,
              index: index,
            );
          },
        );
      },
    );
  }
}

class _WatchlistRow extends StatelessWidget {
  const _WatchlistRow({
    required this.listId,
    required this.symbol,
    required this.index,
    super.key,
  });

  final String listId;
  final String symbol;
  final int index;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<MarketBloc, MarketState, Quote?>(
      selector: (state) => state.snapshot.quoteFor(symbol),
      builder: (context, quote) {
        if (quote == null) {
          return ListTile(title: Text(symbol));
        }
        return Row(
          children: [
            ReorderableDragStartListener(
              index: index,
              child: Icon(Icons.drag_handle, key: Key('drag-$symbol')),
            ),
            Expanded(
              child: QuoteFlashRow(
                quote: quote,
                onTap: () => context.push('/ticket/$symbol'),
                trailing: IconButton(
                  key: Key('remove-$symbol'),
                  tooltip: 'Remove $symbol',
                  onPressed: () => context.read<WatchlistBloc>().add(
                    WatchlistRemoveSymbolRequested(listId, symbol),
                  ),
                  icon: const Icon(Icons.close),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CreateButton extends StatelessWidget {
  const _CreateButton();

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('create-watchlist'),
      tooltip: 'Create watchlist',
      onPressed: () => _promptCreate(context),
      icon: const Icon(Icons.add),
    );
  }
}

class _RenameButton extends StatelessWidget {
  const _RenameButton();

  @override
  Widget build(BuildContext context) {
    final active = context.select<WatchlistBloc, Watchlist?>(
      (bloc) => bloc.state.active,
    );
    return IconButton(
      key: const Key('rename-watchlist'),
      tooltip: 'Rename watchlist',
      onPressed: active == null ? null : () => _promptRename(context, active),
      icon: const Icon(Icons.edit_outlined),
    );
  }
}

class _DeleteButton extends StatelessWidget {
  const _DeleteButton();

  @override
  Widget build(BuildContext context) {
    final active = context.select<WatchlistBloc, Watchlist?>(
      (bloc) => bloc.state.active,
    );
    return IconButton(
      key: const Key('delete-watchlist'),
      tooltip: 'Delete watchlist',
      onPressed: active == null ? null : () => _confirmDelete(context, active),
      icon: const Icon(Icons.delete_outline),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton();

  @override
  Widget build(BuildContext context) {
    final active = context.select<WatchlistBloc, Watchlist?>(
      (bloc) => bloc.state.active,
    );
    return IconButton(
      key: const Key('add-stock'),
      tooltip: 'Add stock',
      onPressed: active == null ? null : () => _promptAdd(context, active),
      icon: const Icon(Icons.playlist_add),
    );
  }
}

Future<void> _promptCreate(BuildContext context) async {
  final name = await _askName(context, title: 'New watchlist', initial: '');
  if (name == null || !context.mounted) {
    return;
  }
  context.read<WatchlistBloc>().add(WatchlistCreateRequested(name));
}

Future<void> _promptRename(BuildContext context, Watchlist list) async {
  final name = await _askName(
    context,
    title: 'Rename watchlist',
    initial: list.name,
  );
  if (name == null || !context.mounted) {
    return;
  }
  context.read<WatchlistBloc>().add(WatchlistRenameRequested(list.id, name));
}

Future<void> _confirmDelete(BuildContext context, Watchlist list) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Delete watchlist?'),
        content: Text('Delete "${list.name}"? Stocks in other lists stay.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm-delete-watchlist'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      );
    },
  );
  if (confirmed != true || !context.mounted) {
    return;
  }
  context.read<WatchlistBloc>().add(WatchlistDeleteRequested(list.id));
}

Future<void> _promptAdd(BuildContext context, Watchlist list) async {
  final symbol = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _StockPicker(existing: list.symbols),
  );
  if (symbol == null || !context.mounted) {
    return;
  }
  context.read<WatchlistBloc>().add(
    WatchlistAddSymbolRequested(list.id, symbol),
  );
}

Future<String?> _askName(
  BuildContext context, {
  required String title,
  required String initial,
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => _NameDialog(title: title, initial: initial),
  );
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.initial});

  final String title;
  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const Key('watchlist-name-field'),
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Name',
          hintText: 'My Watchlist',
        ),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('watchlist-dialog-confirm'),
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _StockPicker extends StatefulWidget {
  const _StockPicker({required this.existing});

  final List<String> existing;

  @override
  State<_StockPicker> createState() => _StockPickerState();
}

class _StockPickerState extends State<_StockPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final symbols = [
      for (final symbol in StockUniverse.symbols)
        if (query.isEmpty || symbol.toLowerCase().contains(query)) symbol,
    ];
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        child: SizedBox(
          height: 480,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: TextField(
                  key: const Key('stock-search'),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    labelText: 'Search stocks',
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: symbols.length,
                  itemBuilder: (context, index) {
                    final symbol = symbols[index];
                    final added = widget.existing.contains(symbol);
                    return ListTile(
                      key: Key('pick-$symbol'),
                      title: Text(symbol),
                      trailing: added ? const Text('Added') : null,
                      enabled: !added,
                      onTap: added
                          ? null
                          : () => Navigator.of(context).pop(symbol),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
