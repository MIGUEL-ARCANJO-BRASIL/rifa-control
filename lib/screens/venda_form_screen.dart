import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/campanha.dart';
import '../models/venda.dart';
import '../providers/campanha_provider.dart';
import '../providers/venda_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class VendaFormScreen extends ConsumerStatefulWidget {
  final int campanhaId;
  final int? vendaId;

  const VendaFormScreen({super.key, required this.campanhaId, this.vendaId});

  @override
  ConsumerState<VendaFormScreen> createState() => _VendaFormScreenState();
}

class _VendaFormScreenState extends ConsumerState<VendaFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  final _celularController = TextEditingController();
  final _quantidadeController = TextEditingController(text: '1');
  final _observacaoController = TextEditingController();

  String _formaPagamento = 'pendente'; // Padrão
  bool _pago = false; // Padrão
  bool _isSaving = false;
  Venda? _vendaExistente;
  Campanha? _campanha;

  @override
  void initState() {
    super.initState();
    _carregarDadosIniciais();
  }

  Future<void> _carregarDadosIniciais() async {
    // Carregar detalhes da campanha
    final campanhaVal = await ref.read(
      singleCampanhaProvider(widget.campanhaId).future,
    );
    setState(() {
      _campanha = campanhaVal;
    });

    if (widget.vendaId != null) {
      // Carregar venda existente se for modo edição
      final vendas = ref.read(vendasByCampanhaProvider(widget.campanhaId));
      final venda = vendas.firstWhere((v) => v.id == widget.vendaId);

      setState(() {
        _vendaExistente = venda;
        _nomeController.text = venda.nomeComprador;
        _celularController.text = TelefoneInputFormatter.formatText(
          venda.celular,
        );
        _quantidadeController.text = venda.quantidade.toString();
        _observacaoController.text = venda.observacao ?? '';
        _formaPagamento = venda.formaPagamento;
        _pago = venda.pago;
      });
    }
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _celularController.dispose();
    _quantidadeController.dispose();
    _observacaoController.dispose();
    super.dispose();
  }

  Future<void> _salvarVenda() async {
    if (!_formKey.currentState!.validate()) return;
    if (_campanha == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final nome = _nomeController.text.trim();
      // Remove caracteres não-numéricos do celular para salvar no banco limpo
      final celularClean = _celularController.text.replaceAll(
        RegExp(r'\D'),
        '',
      );
      final quantidade = int.parse(_quantidadeController.text.trim());
      final observacao = _observacaoController.text.trim();

      if (widget.vendaId == null) {
        // Nova Venda (regras de negócio aplicadas no provider)
        await ref
            .read(vendasByCampanhaProvider(widget.campanhaId).notifier)
            .adicionarVenda(
              nomeComprador: nome,
              celular: celularClean,
              quantidade: quantidade,
              formaPagamento: _formaPagamento,
              observacao: observacao.isEmpty ? null : observacao,
              pago: _pago,
            );
      } else {
        // Edição de Venda
        // Lógica de edição: recalcula qtds se o status "_pago" for alterado para true no form
        int qtdPix = _vendaExistente!.qtdPix;
        int qtdDinheiro = _vendaExistente!.qtdDinheiro;
        int qtdCartao = _vendaExistente!.qtdCartao;

        if (_pago && !_vendaExistente!.isFullyPaid) {
          if (_formaPagamento == 'pix')
            qtdPix += _vendaExistente!.qtdPendente;
          else if (_formaPagamento == 'dinheiro')
            qtdDinheiro += _vendaExistente!.qtdPendente;
          else if (_formaPagamento == 'cartao')
            qtdCartao += _vendaExistente!.qtdPendente;
        }

        final vendaAtualizada = _vendaExistente!.copyWith(
          nomeComprador: nome,
          celular: celularClean,
          quantidade: quantidade,
          formaPagamento: _formaPagamento,
          observacao: observacao.isEmpty ? null : observacao,
          qtdPix: qtdPix,
          qtdDinheiro: qtdDinheiro,
          qtdCartao: qtdCartao,
        );

        await ref
            .read(vendasByCampanhaProvider(widget.campanhaId).notifier)
            .atualizarVenda(vendaAtualizada);
      }

      // Invalida para atualizar dashboard e Home
      ref.invalidate(singleCampanhaProvider(widget.campanhaId));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.vendaId == null
                  ? 'Vendedor registrado com sucesso!'
                  : 'Registro atualizado!',
            ),
            backgroundColor: AppTheme.sucessoPago,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Ops! Algo deu errado'),
            content: Text(e.toString().replaceAll('Exception:', '').trim()),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Entendido'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  // Preço calculado reativamente na UI
  double get _calcularTotalUI {
    if (_campanha == null) return 0.0;
    final qtd = int.tryParse(_quantidadeController.text) ?? 0;
    return qtd * _campanha!.precoPorCota;
  }

  @override
  Widget build(BuildContext context) {
    if (_campanha == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.douradoPremium),
        ),
      );
    }

    final totalText = Formatters.formatCurrency(_calcularTotalUI);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.vendaId == null ? 'Registrar Vendedor' : 'Editar Registro',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Indicador do total atualizado em tempo real
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: AppTheme.azulMarinhoProfundo,
                    borderRadius: AppTheme.borderRadius,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'VALOR TOTAL',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Rifas no carrinho',
                            style: TextStyle(color: Colors.white, fontSize: 13),
                          ),
                        ],
                      ),
                      Text(
                        totalText,
                        style: const TextStyle(
                          color: AppTheme.douradoPremium,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Nome do Comprador
                Text(
                  'Nome Completo do Vendedor *',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _nomeController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'Ex: José Silva Pereira',
                    prefixIcon: Icon(
                      Icons.person,
                      color: AppTheme.douradoPremium,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Por favor, insira o nome do vendedor';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),

                // Telefone Celular
                Text(
                  'Celular *',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _celularController,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [TelefoneInputFormatter()],
                  decoration: const InputDecoration(
                    hintText: '(11) 99999-9999',
                    prefixIcon: Icon(
                      Icons.phone_android,
                      color: AppTheme.douradoPremium,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Por favor, insira o número de celular';
                    }
                    final clean = value.replaceAll(RegExp(r'\D'), '');
                    if (clean.length < 10 || clean.length > 11) {
                      return 'Celular inválido (deve conter DDD)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),

                // Quantidade de Rifas
                Text(
                  'Quantidade de Rifas *',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _quantidadeController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (val) {
                    setState(() {}); // Força recalculação do total reativo
                  },
                  decoration: const InputDecoration(
                    hintText: 'Quantidade',
                    prefixIcon: Icon(
                      Icons.confirmation_number,
                      color: AppTheme.douradoPremium,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Obrigatório';
                    }
                    final parsed = int.tryParse(value);
                    if (parsed == null || parsed <= 0) {
                      return 'Mínimo de 1 rifa';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                // Pago? (Alternador de Status)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Status do Pagamento',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppTheme.azulMarinhoProfundo,
                          ),
                        ),
                        Text(
                          'Marque se o valor já foi recebido',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.cinzaSubtitulo,
                          ),
                        ),
                      ],
                    ),
                    Switch(
                      value: _pago,
                      onChanged: (val) {
                        setState(() {
                          _pago = val;
                          if (!_pago) {
                            _formaPagamento = 'pendente';
                          } else if (_formaPagamento == 'pendente') {
                            _formaPagamento = 'pix';
                          }
                        });
                      },
                      activeColor: AppTheme.douradoPremium,
                      activeTrackColor: AppTheme.douradoPremium.withOpacity(
                        0.4,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Forma de Pagamento
                if (_pago) ...[
                  Text(
                    'Forma de Pagamento *',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 10),
                  _buildPaymentMethodSelector(),
                  const SizedBox(height: 24),
                ],

                // Observações
                Text(
                  'Observações (Opcional)',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _observacaoController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'Ex: Deixou pago e solicitou recibo via whats.',
                  ),
                ),
                const SizedBox(height: 32),

                // Botão de Envio
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _salvarVenda,
                    child: _isSaving
                        ? const CircularProgressIndicator(
                            color: AppTheme.azulMarinhoProfundo,
                          )
                        : Text(
                            widget.vendaId == null
                                ? 'CONFIRMAR REGISTRO'
                                : 'ATUALIZAR REGISTRO',
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Chips customizados com ícones e cores premium
  Widget _buildPaymentMethodSelector() {
    final List<Map<String, dynamic>> metodos = [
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
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: metodos.map((metodo) {
        final isSelected = _formaPagamento == metodo['key'];
        final color = metodo['color'] as Color;

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: InkWell(
              onTap: () {
                setState(() {
                  _formaPagamento = metodo['key']!;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? color.withOpacity(0.12)
                      : AppTheme.brancoPuro,
                  borderRadius: AppTheme.borderRadius,
                  border: Border.all(
                    color: isSelected ? color : AppTheme.cinzaBorda,
                    width: isSelected ? 1.8 : 0.8,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      metodo['icon'] as IconData,
                      color: isSelected ? color : AppTheme.cinzaSubtitulo,
                      size: 20,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      metodo['label'] as String,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isSelected ? color : AppTheme.cinzaCarvao,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// FORMATTER CUSTOMIZADO DE TELEFONE BRASILEIRO (Sem pacotes adicionais)
class TelefoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (text.length > 11) {
      return oldValue;
    }

    var formatted = '';
    if (text.isNotEmpty) {
      formatted += '(${text.substring(0, text.length < 2 ? text.length : 2)}';
    }
    if (text.length > 2) {
      formatted += ') ${text.substring(2, text.length < 7 ? text.length : 7)}';
    }
    if (text.length > 7) {
      formatted += '-${text.substring(7)}';
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  static String formatText(String phone) {
    final clean = phone.replaceAll(RegExp(r'\D'), '');
    if (clean.length == 11) {
      return '(${clean.substring(0, 2)}) ${clean.substring(2, 7)}-${clean.substring(7)}';
    } else if (clean.length == 10) {
      return '(${clean.substring(0, 2)}) ${clean.substring(2, 6)}-${clean.substring(6)}';
    }
    return phone;
  }
}
