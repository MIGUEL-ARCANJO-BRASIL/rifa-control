import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/campanha.dart';
import '../providers/campanha_provider.dart';
import '../providers/venda_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

// Provedor do filtro selecionado na Home
final homeFilterProvider = StateProvider<String>((ref) => 'todos');

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campaigns = ref.watch(campanhaListProvider);
    final filter = ref.watch(homeFilterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('RifaControl'),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.refresh,
              color: AppTheme.azulMarinhoProfundo,
            ),
            onPressed: () {
              ref.read(campanhaListProvider.notifier).carregarCampanhas();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              // Painel de Métricas Gerais (Resumo Geral)
              _buildGeneralMetricsSummary(campaigns, ref),
              const SizedBox(height: 20),

              Text(
                'Suas Campanhas',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),

              // Barra de Filtros
              _buildFilterBar(ref, filter),
              const SizedBox(height: 12),

              // Lista de Campanhas
              Expanded(
                child: campaigns.isEmpty
                    ? _buildEmptyState(context)
                    : _buildCampaignList(campaigns, filter),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/campanha/nova'),
        icon: const Icon(Icons.add, color: AppTheme.azulMarinhoProfundo),
        label: const Text(
          'Nova Campanha',
          style: TextStyle(
            color: AppTheme.azulMarinhoProfundo,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // Widget do resumo geral de métricas
  Widget _buildGeneralMetricsSummary(List<Campanha> campaigns, WidgetRef ref) {
    double arrecadadoGeral = 0.0;
    for (var campanha in campaigns) {
      final vendas = ref.read(vendasByCampanhaProvider(campanha.id ?? 0));
      for (var venda in vendas) {
        if (venda.pago) {
          arrecadadoGeral += venda.valorTotal;
        }
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: AppTheme.azulMarinhoProfundo,
        borderRadius: AppTheme.borderRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TOTAL ARRECADADO (TODAS AS RIFAS)',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            Formatters.formatCurrency(arrecadadoGeral),
            style: const TextStyle(
              color: AppTheme.douradoPremium,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.campaign_outlined,
                color: Colors.white70,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                '${campaigns.length} Campanhas no total',
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.douradoPremium.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${campaigns.where((c) => c.isAtiva).length} Ativas',
                  style: const TextStyle(
                    color: AppTheme.douradoPremium,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Seletor de filtros
  Widget _buildFilterBar(WidgetRef ref, String selectedFilter) {
    final filters = [
      {'key': 'todos', 'label': 'Todos'},
      {'key': 'ativas', 'label': 'Ativas'},
      {'key': 'encerradas', 'label': 'Encerradas'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((f) {
          final isSelected = selectedFilter == f['key'];
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ChoiceChip(
              label: Text(f['label']!),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  ref.read(homeFilterProvider.notifier).state = f['key']!;
                }
              },
              selectedColor: AppTheme.douradoPremium,
              backgroundColor: AppTheme.brancoPuro,
              labelStyle: TextStyle(
                color: isSelected
                    ? AppTheme.azulMarinhoProfundo
                    : AppTheme.cinzaCarvao,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected
                      ? AppTheme.douradoPremium
                      : AppTheme.cinzaBorda,
                  width: 1,
                ),
              ),
              showCheckmark: false,
            ),
          );
        }).toList(),
      ),
    );
  }

  // Lista de Campanhas Filtradas
  Widget _buildCampaignList(List<Campanha> campaigns, String filter) {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      itemCount: campaigns.length,
      itemBuilder: (context, index) {
        final campanha = campaigns[index];
        return _CampanhaCardWrapper(campanha: campanha, filter: filter);
      },
    );
  }

  // Tela de estado vazio
  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 80,
            color: AppTheme.cinzaSubtitulo,
          ),
          const SizedBox(height: 16),
          Text(
            'Nenhuma campanha cadastrada',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text(
            'Clique no botão abaixo para criar sua primeira rifa.',
            style: TextStyle(color: AppTheme.cinzaSubtitulo),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 60),
        ],
      ),
    );
  }
}

// Sub-widget Wrapper para renderizar o Card da Campanha e aplicar filtros reativos baseados nas suas vendas
class _CampanhaCardWrapper extends ConsumerWidget {
  final Campanha campanha;
  final String filter;

  const _CampanhaCardWrapper({required this.campanha, required this.filter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Escuta as vendas da campanha reativamente
    final vendas = ref.watch(vendasByCampanhaProvider(campanha.id ?? 0));

    // Aplica o filtro de vendas da campanha para decidir se mostra a campanha
    bool deveMostrar = true;
    if (filter != 'todos') {
      if (filter == 'pagos') {
        deveMostrar = vendas.any((v) => v.pago);
      } else if (filter == 'pendentes') {
        deveMostrar = vendas.any((v) => !v.pago);
      } else if (filter == 'dinheiro') {
        deveMostrar = vendas.any((v) => v.formaPagamento == 'dinheiro');
      } else if (filter == 'pix') {
        deveMostrar = vendas.any((v) => v.formaPagamento == 'pix');
      }
    }

    if (!deveMostrar) {
      return const SizedBox.shrink();
    }

    // Calcula os totais locais da campanha
    final totalCotasVendidas = vendas.fold<int>(
      0,
      (sum, item) => sum + item.qtdPaga,
    );
    final valorTotalPago = vendas
        .where((v) => v.pago)
        .fold<double>(0.0, (sum, item) => sum + item.valorTotal);
    final valorTotalPendente = vendas
        .where((v) => !v.pago)
        .fold<double>(0.0, (sum, item) => sum + item.valorTotal);

    final porcentagemVendida = campanha.totalCotas > 0
        ? (totalCotasVendidas / campanha.totalCotas).clamp(0.0, 1.0)
        : 0.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/campanha/${campanha.id}'),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            campanha.nome,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: AppTheme.azulMarinhoProfundo,
                                  fontSize: 17,
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (campanha.descricao != null &&
                              campanha.descricao!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              campanha.descricao!,
                              style: const TextStyle(
                                color: AppTheme.cinzaSubtitulo,
                                fontSize: 13,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Badge de Status
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: campanha.isAtiva
                            ? AppTheme.sucessoPago.withOpacity(0.1)
                            : AppTheme.cinzaSubtitulo.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        campanha.isAtiva ? 'ATIVA' : 'ENCERRADA',
                        style: TextStyle(
                          color: campanha.isAtiva
                              ? AppTheme.sucessoPago
                              : AppTheme.cinzaSubtitulo,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Progresso das Cotas
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Progresso de vendas',
                      style: TextStyle(
                        color: AppTheme.cinzaCarvao.withOpacity(0.8),
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      '$totalCotasVendidas / ${campanha.totalCotas} cotas',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppTheme.azulMarinhoProfundo,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: porcentagemVendida,
                    backgroundColor: AppTheme.cinzaBorda,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppTheme.douradoPremium,
                    ),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 16),

                // Valores Financeiros
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'VALOR ARRECADADO',
                            style: TextStyle(
                              color: AppTheme.cinzaSubtitulo,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            Formatters.formatCurrency(valorTotalPago),
                            style: const TextStyle(
                              color: AppTheme.sucessoPago,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 32, color: AppTheme.cinzaBorda),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'PENDENTE',
                            style: TextStyle(
                              color: AppTheme.cinzaSubtitulo,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            Formatters.formatCurrency(valorTotalPendente),
                            style: const TextStyle(
                              color: AppTheme.alertaPendente,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
