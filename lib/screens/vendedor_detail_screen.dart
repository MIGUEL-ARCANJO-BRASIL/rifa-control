import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/venda.dart';
import '../providers/venda_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class VendedorDetailScreen extends ConsumerStatefulWidget {
  final int campanhaId;
  final int vendaId;

  const VendedorDetailScreen({
    super.key,
    required this.campanhaId,
    required this.vendaId,
  });

  @override
  ConsumerState<VendedorDetailScreen> createState() =>
      _VendedorDetailScreenState();
}

class _VendedorDetailScreenState extends ConsumerState<VendedorDetailScreen> {
  Venda? _venda;

  @override
  void initState() {
    super.initState();
    _carregarVenda();
  }

  void _carregarVenda() {
    final vendas = ref.read(vendasByCampanhaProvider(widget.campanhaId));
    final venda = vendas.where((v) => v.id == widget.vendaId).firstOrNull;
    if (venda != null) {
      setState(() => _venda = venda);
    }
  }

  Color _getPaymentColor(Venda venda) {
    if (venda.statusVenda == 'pendente') return AppTheme.alertaPendente;
    if (venda.statusVenda == 'parcial') return Colors.blue;
    return AppTheme.sucessoPago;
  }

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

  void _mostrarModalPrestarContas() {
    if (_venda == null) return;
    final venda = _venda!;
    int quantidadeAcertada = venda.qtdPendente;
    String formaPagamento = 'pix';
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Prestar Contas'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quantas rifas das ${venda.qtdPendente} pendentes o vendedor ${venda.nomeComprador} está prestando contas?',
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      initialValue: quantidadeAcertada.toString(),
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Quantidade Acertada',
                      ),
                      onChanged: (val) {
                        quantidadeAcertada = int.tryParse(val) ?? 0;
                      },
                    ),
                    const SizedBox(height: 16),
                    const Text('Forma de Pagamento:'),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: formaPagamento,
                      items: const [
                        DropdownMenuItem(value: 'pix', child: Text('PIX')),
                        DropdownMenuItem(
                          value: 'dinheiro',
                          child: Text('Dinheiro'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => formaPagamento = val);
                      },
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isLoading
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: isLoading
                      ? null
                      : () async {
                          if (quantidadeAcertada <= 0 ||
                              quantidadeAcertada > venda.qtdPendente) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Quantidade inválida!'),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                            return;
                          }
                          setState(() => isLoading = true);
                          try {
                            await ref
                                .read(
                                  vendasByCampanhaProvider(
                                    widget.campanhaId,
                                  ).notifier,
                                )
                                .prestarContas(
                                  venda.id!,
                                  quantidadeAcertada,
                                  formaPagamento,
                                );
                            if (context.mounted) {
                              Navigator.of(context).pop();
                              _carregarVenda();
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    e.toString().replaceAll('Exception: ', ''),
                                  ),
                                ),
                              );
                            }
                            setState(() => isLoading = false);
                          }
                        },
                  child: isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Confirmar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final vendas = ref.watch(vendasByCampanhaProvider(widget.campanhaId));
    final venda = vendas.where((v) => v.id == widget.vendaId).firstOrNull;

    if (venda == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detalhes do Vendedor')),
        body: const Center(child: Text('Vendedor não encontrado.')),
      );
    }

    final color = _getPaymentColor(venda);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalhes do Vendedor'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Editar',
            onPressed: () {
              context.push(
                '/campanha/${widget.campanhaId}/vender?vendaId=${venda.id}',
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            tooltip: 'Excluir',
            onPressed: () async {
              final confirmar = await _confirmarExclusao(context);
              if (confirmar == true && context.mounted) {
                await ref
                    .read(vendasByCampanhaProvider(widget.campanhaId).notifier)
                    .deletarVenda(venda.id!);
                if (context.mounted) context.pop();
              }
            },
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
              // Card de Status Principal
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: color.withOpacity(0.3), width: 2),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: color.withOpacity(0.15),
                      child: Icon(
                        venda.statusVenda == 'pago'
                            ? Icons.check_circle
                            : venda.statusVenda == 'parcial'
                            ? Icons.timelapse
                            : Icons.schedule,
                        color: color,
                        size: 40,
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            venda.nomeComprador,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.azulMarinhoProfundo,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            venda.statusVenda.toUpperCase(),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: color,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Card de Informações
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'INFORMAÇÕES',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.cinzaSubtitulo,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildDetailRow(
                        Icons.phone_android,
                        'Celular',
                        Formatters.formatPhone(venda.celular),
                      ),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                        Icons.confirmation_number_outlined,
                        'Rifas',
                        '${venda.quantidade} rifa(s)',
                      ),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                        Icons.monetization_on_outlined,
                        'Valor Total',
                        Formatters.formatCurrency(venda.valorTotal),
                      ),
                      const SizedBox(height: 12),

                      if (venda.observacao != null &&
                          venda.observacao!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _buildDetailRow(
                          Icons.notes_outlined,
                          'Observação',
                          venda.observacao!,
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Card de Acertos
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ACERTOS',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.cinzaSubtitulo,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildAcertoRow(
                        'Pagas no PIX',
                        venda.qtdPix,
                        AppTheme.pixColor,
                        Icons.pix,
                      ),
                      const SizedBox(height: 12),
                      _buildAcertoRow(
                        'Pagas em Dinheiro',
                        venda.qtdDinheiro,
                        AppTheme.dinheiroColor,
                        Icons.payments_outlined,
                      ),
                      const SizedBox(height: 12),
                      _buildAcertoRow(
                        'Pagas no Cartão',
                        venda.qtdCartao,
                        AppTheme.cartaoColor,
                        Icons.credit_card,
                      ),
                      const SizedBox(height: 12),
                      const Divider(color: AppTheme.cinzaBorda),
                      const SizedBox(height: 12),
                      _buildAcertoRow(
                        'Pendentes',
                        venda.qtdPendente,
                        AppTheme.alertaPendente,
                        Icons.warning_amber,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Botões de Ação
              if (!venda.isFullyPaid)
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _mostrarModalPrestarContas,
                    icon: const Icon(Icons.account_balance),
                    label: const Text('PRESTAR CONTAS'),
                  ),
                ),
              if (!venda.isFullyPaid) const SizedBox(height: 12),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppTheme.azulMarinhoProfundo.withOpacity(0.05),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, size: 18, color: AppTheme.cinzaSubtitulo),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.cinzaSubtitulo,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.azulMarinhoProfundo,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAcertoRow(String label, int qtd, Color color, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: AppTheme.cinzaCarvao,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$qtd',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
