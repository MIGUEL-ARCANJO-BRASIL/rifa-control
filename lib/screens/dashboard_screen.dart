import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/campanha.dart';
import '../models/venda.dart';
import '../providers/campanha_provider.dart';
import '../providers/venda_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class DashboardScreen extends ConsumerWidget {
  final int campanhaId;

  const DashboardScreen({super.key, required this.campanhaId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campanhaAsync = ref.watch(singleCampanhaProvider(campanhaId));
    final vendas = ref.watch(vendasByCampanhaProvider(campanhaId));

    return campanhaAsync.when(
      data: (campanha) {
        if (campanha == null) {
          return const Scaffold(
            body: Center(child: Text('Campanha não encontrada.')),
          );
        }
        return _buildDashboardContent(context, ref, campanha, vendas);
      },
      loading: () => const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.douradoPremium),
        ),
      ),
      error: (err, stack) =>
          Scaffold(body: Center(child: Text('Erro ao carregar dados: $err'))),
    );
  }

  Widget _buildDashboardContent(
    BuildContext context,
    WidgetRef ref,
    Campanha campanha,
    List<Venda> vendas,
  ) {
    // 1. Cálculos de Métricas
    final totalCotasVendidas = vendas.fold<int>(
      0,
      (sum, item) => sum + item.qtdPaga,
    );
    final valorArrecadado = vendas.fold<double>(
      0.0,
      (sum, item) => sum + (item.qtdPaga * campanha.precoPorCota),
    );
    final valorPendente = vendas.fold<double>(
      0.0,
      (sum, item) => sum + (item.qtdPendente * campanha.precoPorCota),
    );

    // Vendedores únicos: Set de nomes ou celulares para evitar repetição
    final compradoresUnicos = vendas
        .map((v) => '${v.nomeComprador}_${v.celular}')
        .toSet()
        .length;

    // Progresso das cotas
    final double progressoCotas = campanha.totalCotas > 0
        ? (totalCotasVendidas / campanha.totalCotas).clamp(0.0, 1.0)
        : 0.0;

    // Breakdown por pagamento
    final double pixTotal = vendas.fold(
      0.0,
      (sum, item) => sum + (item.qtdPix * campanha.precoPorCota),
    );
    final double dinheiroTotal = vendas.fold(
      0.0,
      (sum, item) => sum + (item.qtdDinheiro * campanha.precoPorCota),
    );
    final double cartaoTotal = vendas.fold(
      0.0,
      (sum, item) => sum + (item.qtdCartao * campanha.precoPorCota),
    );

    // Soma total de pagamentos processados (para porcentagem do breakdown)
    final double totalProcessado =
        pixTotal + dinheiroTotal + cartaoTotal + valorPendente;

    return Scaffold(
      appBar: AppBar(
        title: Text(campanha.nome),
        actions: [
          if (campanha.isAtiva)
            IconButton(
              icon: const Icon(Icons.lock_outline, color: Colors.orange),
              tooltip: 'Encerrar Campanha',
              onPressed: () => _confirmarEncerramento(context, ref, campanha),
            )
          else
            const Padding(
              padding: EdgeInsets.only(right: 16.0),
              child: Center(
                child: Text(
                  'ENCERRADA',
                  style: TextStyle(
                    color: AppTheme.cinzaSubtitulo,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Barra de Progresso Animada do Objetivo
              _buildProgressSection(
                context,
                totalCotasVendidas,
                campanha.totalCotas,
                progressoCotas,
              ),
              const SizedBox(height: 20),

              // Grade de Métricas Financeiras
              _buildMetricsGrid(
                valorArrecadado,
                totalCotasVendidas,
                compradoresUnicos,
                valorPendente,
              ),
              const SizedBox(height: 24),

              // Botões de Ação Rápida
              _buildActionButtons(context, campanha),
              const SizedBox(height: 24),

              // Breakdown por Forma de Pagamento
              Text(
                'Distribuição de Pagamentos',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              _buildPaymentBreakdown(
                pixTotal,
                dinheiroTotal,
                cartaoTotal,
                valorPendente,
                totalProcessado,
              ),
              const SizedBox(height: 24),

              // Resumo por Período (Dia, Semana, Mês)
              Text(
                'Resumo de Vendas',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              _buildResumoPeriodos(context, vendas, campanha),
              const SizedBox(height: 24),

              // Gráfico de Barras: Registros por dia (últimos 7 dias)
              Text(
                'Volume de Registros (Últimos 7 dias)',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              _buildBarChart(vendas),
              const SizedBox(height: 24),

              // Últimos 5 Registros
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Últimos Registros',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  TextButton(
                    onPressed: () =>
                        context.push('/campanha/${campanha.id}/compradores'),
                    child: const Text(
                      'Ver Todos',
                      style: TextStyle(
                        color: AppTheme.douradoPremium,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _buildRecentSalesList(context, ref, vendas.take(5).toList()),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
      // FAB removido para simplificar a navegação para usuários leigos.
      // As ações agora são botões grandes e explícitos na tela principal.
    );
  }

  // Seção da Barra de Progresso do Objetivo da Campanha
  Widget _buildProgressSection(
    BuildContext context,
    int vendidas,
    int total,
    double progresso,
  ) {
    final porcPercent = (progresso * 100).toStringAsFixed(1);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Meta da Campanha',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppTheme.azulMarinhoProfundo,
                  ),
                ),
                Text(
                  '$porcPercent%',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppTheme.douradoPremium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Custom progress bar representation
            Stack(
              children: [
                Container(
                  height: 12,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppTheme.cinzaBorda,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOut,
                  height: 12,
                  width: MediaQuery.of(context).size.width * 0.8 * progresso,
                  decoration: BoxDecoration(
                    color: AppTheme.douradoPremium,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.confirmation_number_outlined,
                  size: 16,
                  color: AppTheme.cinzaSubtitulo,
                ),
                const SizedBox(width: 6),
                Text(
                  'Você vendeu $vendidas de um total de $total cotas.',
                  style: const TextStyle(
                    color: AppTheme.cinzaSubtitulo,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Grade de 4 cards informativos
  Widget _buildMetricsGrid(
    double arrecadado,
    int cotas,
    int compradores,
    double pendente,
  ) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.4,
      children: [
        _buildMetricCard(
          'Total Arrecadado',
          Formatters.formatCurrency(arrecadado),
          Icons.monetization_on,
          AppTheme.sucessoPago,
        ),
        _buildMetricCard(
          'Cotas Vendidas',
          '$cotas',
          Icons.confirmation_number,
          AppTheme.douradoPremium,
        ),
        _buildMetricCard(
          'Vendedores',
          '$compradores',
          Icons.people_outline,
          AppTheme.azulMarinhoProfundo,
        ),
        _buildMetricCard(
          'Valor Pendente',
          Formatters.formatCurrency(pendente),
          Icons.hourglass_empty,
          AppTheme.alertaPendente,
        ),
      ],
    );
  }

  Widget _buildMetricCard(
    String label,
    String value,
    IconData icon,
    Color accentColor,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.cinzaSubtitulo,
                  ),
                ),
                Icon(icon, size: 18, color: accentColor),
              ],
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.azulMarinhoProfundo,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // Botões de ações da campanha
  Widget _buildActionButtons(BuildContext context, Campanha campanha) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'O que você deseja fazer?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.azulMarinhoProfundo,
          ),
        ),
        const SizedBox(height: 16),
        if (campanha.isAtiva) ...[
          _buildBigButton(
            context,
            title: 'REGISTRAR NOVO VENDEDOR',
            subtitle: 'Clique aqui para registrar um lote para um novo vendedor',
            icon: Icons.add_shopping_cart,
            color: AppTheme.sucessoPago,
            onTap: () => context.push('/campanha/${campanha.id}/vender'),
          ),
          const SizedBox(height: 12),
        ],
        _buildBigButton(
          context,
          title: 'VER VENDEDORES',
          subtitle: 'Lista de todas as pessoas que estão vendendo as rifas',
          icon: Icons.people_alt,
          color: AppTheme.azulMarinhoProfundo,
          onTap: () => context.push('/campanha/${campanha.id}/compradores'),
        ),
        const SizedBox(height: 12),
        _buildBigButton(
          context,
          title: 'EXPORTAR PLANILHA',
          subtitle: 'Baixe um arquivo Excel com os dados',
          icon: Icons.table_chart,
          color: AppTheme.cinzaSubtitulo,
          onTap: () => context.push('/campanha/${campanha.id}/exportar'),
        ),
      ],
    );
  }

  Widget _buildBigButton(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          border: Border.all(color: color.withOpacity(0.3), width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color,
              radius: 28,
              child: Icon(icon, color: Colors.white, size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: color == AppTheme.cinzaSubtitulo
                          ? AppTheme.azulMarinhoProfundo
                          : color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.cinzaCarvao,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: color, size: 20),
          ],
        ),
      ),
    );
  }

  // Painel de Breakdown por Pagamento
  Widget _buildPaymentBreakdown(
    double pix,
    double dinheiro,
    double cartao,
    double pendente,
    double total,
  ) {
    if (total == 0) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Center(
            child: Text(
              'Nenhum pagamento registrado ainda.',
              style: TextStyle(color: AppTheme.cinzaSubtitulo, fontSize: 13),
            ),
          ),
        ),
      );
    }

    final double pixPct = pix / total;
    final double dinPct = dinheiro / total;
    final double carPct = cartao / total;
    final double penPct = pendente / total;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Barra de breakdown dividida proporcionalmente
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 16,
                child: Row(
                  children: [
                    if (pix > 0)
                      Expanded(
                        flex: (pixPct * 100).toInt(),
                        child: Container(color: AppTheme.pixColor),
                      ),
                    if (dinheiro > 0)
                      Expanded(
                        flex: (dinPct * 100).toInt(),
                        child: Container(color: AppTheme.dinheiroColor),
                      ),
                    if (cartao > 0)
                      Expanded(
                        flex: (carPct * 100).toInt(),
                        child: Container(color: AppTheme.cartaoColor),
                      ),
                    if (pendente > 0)
                      Expanded(
                        flex: (penPct * 100).toInt(),
                        child: Container(color: AppTheme.alertaPendente),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Legendas explicativas
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildBreakdownItem('PIX', pix, AppTheme.pixColor),
                _buildBreakdownItem(
                  'Dinheiro',
                  dinheiro,
                  AppTheme.dinheiroColor,
                ),
                _buildBreakdownItem(
                  'Pendente',
                  pendente,
                  AppTheme.alertaPendente,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBreakdownItem(String label, double value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.cinzaSubtitulo,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          Formatters.formatCurrency(value),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppTheme.azulMarinhoProfundo,
          ),
        ),
      ],
    );
  }

  // Helper: verifica se data pertence ao período atual
  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  bool _isThisWeek(DateTime date) {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final weekEnd = weekStart.add(const Duration(days: 6));
    return date.isAfter(weekStart.subtract(const Duration(days: 1))) &&
        date.isBefore(weekEnd.add(const Duration(days: 1)));
  }

  bool _isThisMonth(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month;
  }

  // Seção Resumo por Período
  Widget _buildResumoPeriodos(
    BuildContext context,
    List<Venda> vendas,
    Campanha campanha,
  ) {
    final vendasHoje = vendas.where((v) => _isToday(v.updatedAt)).toList();
    final vendasSemana = vendas.where((v) => _isThisWeek(v.updatedAt)).toList();
    final vendasMes = vendas.where((v) => _isThisMonth(v.updatedAt)).toList();

    double totalArrHoje = 0;
    int cotasHoje = 0;
    for (var v in vendasHoje) {
      cotasHoje += v.quantidade;
      totalArrHoje += v.qtdPaga * campanha.precoPorCota;
    }

    double totalArrSemana = 0;
    int cotasSemana = 0;
    for (var v in vendasSemana) {
      cotasSemana += v.quantidade;
      totalArrSemana += v.qtdPaga * campanha.precoPorCota;
    }

    double totalArrMes = 0;
    int cotasMes = 0;
    for (var v in vendasMes) {
      cotasMes += v.quantidade;
      totalArrMes += v.qtdPaga * campanha.precoPorCota;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildPeriodoRow(
              'Hoje',
              cotasHoje,
              totalArrHoje,
              Icons.today,
              AppTheme.douradoPremium,
            ),
            const Divider(color: AppTheme.cinzaBorda, height: 24),
            _buildPeriodoRow(
              'Esta Semana',
              cotasSemana,
              totalArrSemana,
              Icons.calendar_view_week,
              AppTheme.azulMarinhoProfundo,
            ),
            const Divider(color: AppTheme.cinzaBorda, height: 24),
            _buildPeriodoRow(
              'Este Mês',
              cotasMes,
              totalArrMes,
              Icons.date_range,
              AppTheme.sucessoPago,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodoRow(
    String label,
    int cotas,
    double valor,
    IconData icon,
    Color color,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.cinzaSubtitulo,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$cotas cotas',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.cinzaCarvao,
                ),
              ),
            ],
          ),
        ),
        Text(
          Formatters.formatCurrency(valor),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  // Gráfico de vendas por dia usando fl_chart
  Widget _buildBarChart(List<Venda> vendas) {
    final Map<String, double> vendasPorDia = {};
    final hoje = DateTime.now();

    // Cria as chaves dos últimos 7 dias
    for (int i = 6; i >= 0; i--) {
      final dia = hoje.subtract(Duration(days: i));
      final diaChave = DateFormat('dd/MM').format(dia);
      vendasPorDia[diaChave] = 0.0;
    }

    // Soma o valor total das vendas nas chaves
    for (var venda in vendas) {
      final diaChave = DateFormat('dd/MM').format(venda.dataVenda);
      if (vendasPorDia.containsKey(diaChave)) {
        vendasPorDia[diaChave] = vendasPorDia[diaChave]! + venda.valorTotal;
      }
    }

    final double valorMaximo = vendasPorDia.values.fold(
      10.0,
      (max, val) => val > max ? val : max,
    );
    final listaDias = vendasPorDia.keys.toList();
    final listaValores = vendasPorDia.values.toList();

    return AspectRatio(
      aspectRatio: 1.8,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.only(
            top: 20,
            right: 16,
            left: 8,
            bottom: 8,
          ),
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: valorMaximo * 1.2,
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => AppTheme.azulMarinhoProfundo,
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    return BarTooltipItem(
                      Formatters.formatCurrency(rod.toY),
                      const TextStyle(
                        color: AppTheme.douradoPremium,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    );
                  },
                ),
              ),
              titlesData: FlTitlesData(
                show: true,
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (double value, TitleMeta meta) {
                      final index = value.toInt();
                      if (index >= 0 && index < listaDias.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 6.0),
                          child: Text(
                            listaDias[index],
                            style: const TextStyle(
                              color: AppTheme.cinzaSubtitulo,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        );
                      }
                      return const Text('');
                    },
                  ),
                ),
                leftTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
              ),
              borderData: FlBorderData(show: false),
              gridData: const FlGridData(show: false),
              barGroups: List.generate(listaDias.length, (index) {
                return BarChartGroupData(
                  x: index,
                  barRods: [
                    BarChartRodData(
                      toY: listaValores[index],
                      color: AppTheme.douradoPremium,
                      width: 14,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  // Lista de Últimos Lançamentos (vendas + prestações de contas recentes)
  Widget _buildRecentSalesList(
    BuildContext context,
    WidgetRef ref,
    List<Venda> ultimasVendas,
  ) {
    if (ultimasVendas.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Center(
            child: Text(
              'Nenhum vendedor registrado nesta campanha.',
              style: TextStyle(color: AppTheme.cinzaSubtitulo),
            ),
          ),
        ),
      );
    }

    // Ordena por updatedAt (mais recentes primeiro) para mostrar prestações recentes
    final ordenadas = List<Venda>.from(ultimasVendas)
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: ordenadas.length,
      itemBuilder: (context, index) {
        final venda = ordenadas[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Dismissible(
            key: Key('venda_dash_${venda.id}'),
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
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Registro excluído com sucesso.'),
                    backgroundColor: Colors.black87,
                  ),
                );
              }
            },
            child: Card(
              child: ListTile(
                onTap: () => context.push(
                  '/campanha/$campanhaId/vender?vendaId=${venda.id}',
                ),
                leading: CircleAvatar(
                  backgroundColor: venda.isFullyPaid
                      ? AppTheme.sucessoPago.withOpacity(0.1)
                      : venda.qtdPaga > 0
                          ? Colors.blue.withOpacity(0.1)
                          : AppTheme.alertaPendente.withOpacity(0.1),
                  child: Icon(
                    venda.isFullyPaid
                        ? Icons.check_circle_outline
                        : venda.qtdPaga > 0
                            ? Icons.timelapse
                            : Icons.schedule,
                    color: venda.isFullyPaid
                        ? AppTheme.sucessoPago
                        : venda.qtdPaga > 0
                            ? Colors.blue
                            : AppTheme.alertaPendente,
                  ),
                ),
                title: Text(
                  venda.nomeComprador,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppTheme.azulMarinhoProfundo,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  venda.isFullyPaid
                      ? '${venda.quantidade} cotas'
                      : venda.qtdPaga > 0
                          ? '${venda.qtdPaga}/${venda.quantidade} cotas pagas'
                          : '${venda.quantidade} cotas pendentes',
                  style: TextStyle(
                    color: venda.isFullyPaid
                        ? AppTheme.sucessoPago
                        : venda.qtdPaga > 0
                            ? Colors.blue
                            : AppTheme.alertaPendente,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          Formatters.formatCurrency(venda.valorTotal),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppTheme.azulMarinhoProfundo,
                          ),
                        ),
                        Text(
                          venda.formaPagamento.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.cinzaSubtitulo,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 4),
                    if (!venda.isFullyPaid)
                      SizedBox(
                        width: 32,
                        height: 32,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(
                            Icons.check,
                            color: AppTheme.sucessoPago,
                            size: 20,
                          ),
                          tooltip: 'Marcar como Pago',
                          onPressed: () async {
                            await ref
                                .read(
                                  vendasByCampanhaProvider(campanhaId).notifier,
                                )
                                .marcarComoPago(venda.id!);
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // Modais de Diálogo Auxiliares
  Future<bool?> _confirmarExclusao(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir Venda'),
        content: const Text(
          'Tem certeza que deseja excluir esta venda? As cotas serão devolvidas à campanha.',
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

  void _confirmarEncerramento(
    BuildContext context,
    WidgetRef ref,
    Campanha campanha,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Encerrar Campanha'),
        content: const Text(
          'Deseja encerrar esta campanha? Ao fazer isso, nenhuma nova venda de cota poderá ser realizada.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await ref
                  .read(campanhaListProvider.notifier)
                  .encerrarCampanha(campanha.id!);
              // Recarregar os detalhes da campanha
              ref.invalidate(singleCampanhaProvider(campanha.id!));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Campanha encerrada com sucesso!'),
                    backgroundColor: AppTheme.cinzaCarvao,
                  ),
                );
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.orange),
            child: const Text('Encerrar'),
          ),
        ],
      ),
    );
  }
}
