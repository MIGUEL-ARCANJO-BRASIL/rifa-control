import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/campanha_provider.dart';
import '../theme/app_theme.dart';

class CampanhaFormScreen extends ConsumerStatefulWidget {
  const CampanhaFormScreen({super.key});

  @override
  ConsumerState<CampanhaFormScreen> createState() => _CampanhaFormScreenState();
}

class _CampanhaFormScreenState extends ConsumerState<CampanhaFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  final _descricaoController = TextEditingController();
  final _precoController = TextEditingController();
  final _totalCotasController = TextEditingController();

  bool _isSaving = false;

  @override
  void dispose() {
    _nomeController.dispose();
    _descricaoController.dispose();
    _precoController.dispose();
    _totalCotasController.dispose();
    super.dispose();
  }

  Future<void> _salvarCampanha() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final nome = _nomeController.text.trim();
      final descricao = _descricaoController.text.trim();
      // Extrai o valor numérico do texto formatado pela máscara (ex: "R$ 10,50" → 10.50)
      final precoPorCota = CurrencyInputFormatter.toDouble(_precoController.text) ?? 0.0;
      final totalCotas = InteiroInputFormatter.toInt(_totalCotasController.text.trim()) ?? 0;

      await ref.read(campanhaListProvider.notifier).adicionarCampanha(
            nome: nome,
            descricao: descricao.isEmpty ? null : descricao,
            precoPorCota: precoPorCota,
            totalCotas: totalCotas,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Campanha criada com sucesso!'),
            backgroundColor: AppTheme.sucessoPago,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao salvar campanha: ${e.toString()}'),
            backgroundColor: Colors.redAccent,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nova Campanha'),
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
                Text(
                  'Crie uma Nova Ação',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: AppTheme.azulMarinhoProfundo,
                      ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Preencha as informações da campanha para iniciar as vendas.',
                  style: TextStyle(color: AppTheme.cinzaSubtitulo, fontSize: 14),
                ),
                const SizedBox(height: 24),

                // Campo Nome
                Text(
                  'Nome da Campanha *',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _nomeController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Ex: Rifa Ação Entre Amigos da Paróquia',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Por favor, insira o nome da campanha';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),

                // Campo Descrição
                Text(
                  'Descrição (Opcional)',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _descricaoController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Detalhes sobre o prêmio, fins de arrecadação ou contato.',
                  ),
                ),
                const SizedBox(height: 18),

                // Preço por Cota e Total de Cotas em Linha
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Preço
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Preço por Cota *',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _precoController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              CurrencyInputFormatter(),
                            ],
                            decoration: const InputDecoration(
                              hintText: 'R\$ 0,00',
                              prefixIcon: Icon(Icons.attach_money, color: AppTheme.douradoPremium),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Obrigatório';
                              }
                              final numeric = CurrencyInputFormatter.toDouble(value);
                              if (numeric == null || numeric <= 0) {
                                return 'Valor inválido';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Total de Cotas
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total de Cotas *',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _totalCotasController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              InteiroInputFormatter(),
                            ],
                            decoration: const InputDecoration(
                              hintText: 'Ex: 100',
                              prefixIcon: Icon(Icons.confirmation_number_outlined, color: AppTheme.douradoPremium),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Obrigatório';
                              }
                              final parsed = InteiroInputFormatter.toInt(value);
                              if (parsed == null || parsed <= 0) {
                                return 'Mínimo 1 cota';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                // Botão de Ação
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _salvarCampanha,
                    child: _isSaving
                        ? const CircularProgressIndicator(color: AppTheme.azulMarinhoProfundo)
                        : const Text('SALVAR CAMPANHA'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Máscara de moeda brasileira — estilo calculadora (da direita para esquerda)
// Exemplo: digitar "1" → "0,01" | "100" → "1,00" | "1000" → "10,00"
class CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Extrai apenas os dígitos do novo valor
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');

    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Limita a 10 dígitos para evitar overflow
    final trimmed = digits.length > 10 ? digits.substring(digits.length - 10) : digits;

    // Converte para número e divide por 100 (2 casas decimais)
    final value = int.parse(trimmed);
    final intPart = value ~/ 100;
    final decPart = value % 100;

    // Formata a parte inteira com separador de milhar (ponto)
    final intFormatted = _formatThousands(intPart);

    // Monta a string final com vírgula decimal
    final result = '$intFormatted,${decPart.toString().padLeft(2, '0')}';

    return TextEditingValue(
      text: result,
      selection: TextSelection.collapsed(offset: result.length),
    );
  }

  static String _formatThousands(int value) {
    final str = value.toString();
    final buffer = StringBuffer();
    final start = str.length % 3;
    for (int i = 0; i < str.length; i++) {
      if (i != 0 && (i - start) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return buffer.toString();
  }

  static double? toDouble(String formatted) {
    final clean = formatted
        .replaceAll('.', '')  // remove separador de milhar
        .replaceAll(',', '.'); // converte vírgula decimal para ponto
    return double.tryParse(clean);
  }
}

// Máscara para números inteiros com separador de milhar (ex: 1.000)
class InteiroInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');

    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final value = int.tryParse(digits) ?? 0;
    final str = value.toString();
    final buffer = StringBuffer();
    final start = str.length % 3;
    for (int i = 0; i < str.length; i++) {
      if (i != 0 && (i - start) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }

    final result = buffer.toString();
    return TextEditingValue(
      text: result,
      selection: TextSelection.collapsed(offset: result.length),
    );
  }

  static int? toInt(String formatted) {
    return int.tryParse(formatted.replaceAll('.', ''));
  }
}
