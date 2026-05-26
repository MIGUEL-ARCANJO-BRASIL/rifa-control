import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/venda.dart';
import '../providers/venda_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

// Provedores locais para filtros de compradores
final compradoresSearchProvider = StateProvider<String>((ref) => '');
final compradoresStatusFilterProvider = StateProvider<String>(
  (ref) => 'todos',
); // 'todos' | 'pago' | 'pendente'
final compradoresFormaFilterProvider = StateProvider<String>(
  (ref) => 'todos',
); // 'todos' | 'pix' | 'dinheiro' | 'cartao' | 'pendente'

class CompradoresScreen extends ConsumerWidget {
  final int campanhaId;

  const CompradoresScreen({super.key, required this.campanhaId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vendas = ref.watch(vendasByCampanhaProvider(campanhaId));
    final busca = ref.watch(compradoresSearchProvider);
    final statusFiltro = ref.watch(compradoresStatusFilterProvider);
    final formaFiltro = ref.watch(compradoresFormaFilterProvider);

    // 1. Filtragem reativa na memória para alta performance
    final vendasFiltradas = vendas.where((venda) {
      // Filtro de busca (Nome ou Celular)
      final termo = busca.toLowerCase().trim();
      final bateBusca =
          termo.isEmpty ||
          venda.nomeComprador.toLowerCase().contains(termo) ||
          venda.celular.replaceAll(RegExp(r'\D'), '').contains(termo);

      // Filtro de Status
      bool bateStatus = true;
      if (statusFiltro == 'pago') {
        bateStatus = venda.statusVenda == 'pago';
      } else if (statusFiltro == 'pendente') {
        bateStatus = venda.statusVenda == 'pendente';
      } else if (statusFiltro == 'parcial') {
        bateStatus = venda.statusVenda == 'parcial';
      }

      // Filtro de Forma de Pagamento
      bool bateForma = true;
      if (formaFiltro != 'todos') {
        bateForma = venda.formaPagamento == formaFiltro;
      }

      return bateBusca && bateStatus && bateForma;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Tabela de Vendedores')),
      body: SafeArea(
        child: Column(
          children: [
            // Painel Superior de Busca e Filtros
            _buildSearchAndFilters(
              context,
              ref,
              busca,
              statusFiltro,
              formaFiltro,
            ),

            // Listagem de Compradores
            Expanded(
              child: vendasFiltradas.isEmpty
                  ? _buildEmptyState()
                  : _buildBuyersList(context, ref, vendasFiltradas),
            ),
          ],
        ),
      ),
    );
  }

  // Seletor de busca e chips de filtros
  Widget _buildSearchAndFilters(
    BuildContext context,
    WidgetRef ref,
    String busca,
    String statusFiltro,
    String formaFiltro,
  ) {
    return Container(
      color: AppTheme.brancoPuro,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Column(
        children: [
          // Campo de Busca
          TextField(
            onChanged: (val) =>
                ref.read(compradoresSearchProvider.notifier).state = val,
            decoration: InputDecoration(
              hintText: 'Buscar por nome ou celular...',
              prefixIcon: const Icon(
                Icons.search,
                color: AppTheme.cinzaSubtitulo,
              ),
              suffixIcon: busca.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        ref.read(compradoresSearchProvider.notifier).state = '';
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          // Filtros compactos
          Row(
            children: [
              const Icon(
                Icons.filter_list,
                color: AppTheme.cinzaSubtitulo,
                size: 20,
              ),
              const SizedBox(width: 8),

              // Dropdown Status
              Expanded(
                child: _buildModernDropdown(
                  ref,
                  compradoresStatusFilterProvider,
                  [
                    {
                      'key': 'todos',
                      'label': 'Todos',
                      'icon': Icons.filter_alt_outlined,
                      'color': AppTheme.cinzaSubtitulo,
                    },
                    {
                      'key': 'pago',
                      'label': 'Concluído',
                      'icon': Icons.check_circle,
                      'color': AppTheme.sucessoPago,
                    },
                    {
                      'key': 'parcial',
                      'label': 'Parcial',
                      'icon': Icons.timelapse,
                      'color': Colors.blue,
                    },
                    {
                      'key': 'pendente',
                      'label': 'Pendente',
                      'icon': Icons.schedule,
                      'color': AppTheme.alertaPendente,
                    },
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Dropdown Forma
              Expanded(
                child: _buildModernDropdown(
                  ref,
                  compradoresFormaFilterProvider,
                  [
                    {
                      'key': 'todos',
                      'label': 'Todas',
                      'icon': Icons.filter_alt_outlined,
                      'color': AppTheme.cinzaSubtitulo,
                    },
                    {
                      'key': 'pix',
                      'label': 'PIX',
                      'icon': Icons.pix,
                      'color': AppTheme.pixColor,
                    },
                    {
                      'key': 'dinheiro',
                      'label': 'Dinheiro',
                      'icon': Icons.payments_outlined,
                      'color': AppTheme.dinheiroColor,
                    },
                    {
                      'key': 'pendente',
                      'label': 'Pendente',
                      'icon': Icons.schedule,
                      'color': AppTheme.alertaPendente,
                    },
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModernDropdown(
    WidgetRef ref,
    StateProvider<String> provider,
    List<Map<String, dynamic>> options,
  ) {
    final activeVal = ref.watch(provider);
    final activeOption = options.firstWhere(
      (opt) => opt['key'] == activeVal,
      orElse: () => options.first,
    );

    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppTheme.brancoPuro,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.cinzaBorda.withOpacity(0.6)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.azulMarinhoProfundo.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: activeOption['key'] as String,
          isExpanded: true,
          icon: const Icon(
            Icons.keyboard_arrow_down,
            size: 20,
            color: AppTheme.cinzaSubtitulo,
          ),
          dropdownColor: AppTheme.brancoPuro,
          borderRadius: BorderRadius.circular(12),
          onChanged: (String? newValue) {
            if (newValue != null) {
              ref.read(provider.notifier).state = newValue;
            }
          },
          items: options.map<DropdownMenuItem<String>>((opt) {
            final key = opt['key'] as String;
            final label = opt['label'] as String;
            final icon = opt['icon'] as IconData;
            final color = opt['color'] as Color;

            return DropdownMenuItem<String>(
              value: key,
              child: Row(
                children: [
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.azulMarinhoProfundo,
                        fontWeight: activeVal == key
                            ? FontWeight.bold
                            : FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // Lista de compradores
  Widget _buildBuyersList(
    BuildContext context,
    WidgetRef ref,
    List<Venda> lista,
  ) {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16.0),
      itemCount: lista.length,
      itemBuilder: (context, index) {
        final venda = lista[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Dismissible(
            key: Key('vendedor_dismiss_${venda.id}'),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              decoration: BoxDecoration(
                color: Colors.redAccent,
                borderRadius: AppTheme.borderRadius,
              ),
              child: const Icon(Icons.delete, color: Colors.white),
            ),
            confirmDismiss: (dir) => _confirmarExclusao(context),
            onDismissed: (dir) async {
              await ref
                  .read(vendasByCampanhaProvider(campanhaId).notifier)
                  .deletarVenda(venda.id!);
            },
            child: Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: InkWell(
                onTap: () =>
                    context.push('/campanha/$campanhaId/vendedor/${venda.id}'),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Avatar
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: _getPaymentColor(
                          venda,
                        ).withOpacity(0.12),
                        child: Icon(
                          venda.statusVenda == 'pago'
                              ? Icons.check_circle_outline
                              : venda.statusVenda == 'parcial'
                              ? Icons.timelapse
                              : Icons.schedule,
                          color: _getPaymentColor(venda),
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Details
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Nome e Qtd
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    venda.nomeComprador,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 17,
                                      color: AppTheme.azulMarinhoProfundo,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.douradoPremium.withOpacity(
                                      0.15,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.confirmation_number,
                                        size: 16,
                                        color: AppTheme.douradoPremium,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${venda.qtdPendente}',
                                        style: const TextStyle(
                                          color: AppTheme.douradoPremium,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            // Celular
                            Row(
                              children: [
                                const Icon(
                                  Icons.phone_android,
                                  size: 18,
                                  color: AppTheme.cinzaSubtitulo,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  Formatters.formatPhone(venda.celular),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: AppTheme.cinzaSubtitulo,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Valor e Pagamento
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      venda.statusVenda == 'pago'
                                          ? Icons.check_circle
                                          : venda.statusVenda == 'parcial'
                                          ? Icons.timelapse
                                          : Icons.warning_amber,
                                      size: 18,
                                      color: _getPaymentColor(venda),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      venda.statusVenda.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: _getPaymentColor(venda),
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.monetization_on_outlined,
                                      size: 18,
                                      color: AppTheme.azulMarinhoProfundo,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      Formatters.formatCurrency(
                                        venda.valorTotal,
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                        color: AppTheme.azulMarinhoProfundo,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Color _getPaymentColor(Venda venda) {
    if (venda.statusVenda == 'pendente') return AppTheme.alertaPendente;
    if (venda.statusVenda == 'parcial') return Colors.blue;
    return AppTheme.sucessoPago;
  }

  // Modais de Diálogo Auxiliares
  Future<bool?> _confirmarExclusao(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir Venda'),
        content: const Text(
          'Tem certeza que deseja excluir esta venda? Esta ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off_outlined,
            size: 64,
            color: AppTheme.cinzaSubtitulo,
          ),
          const SizedBox(height: 12),
          Text(
            'Nenhum vendedor encontrado',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppTheme.azulMarinhoProfundo,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tente mudar os filtros ou o termo da busca.',
            style: TextStyle(color: AppTheme.cinzaSubtitulo, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
