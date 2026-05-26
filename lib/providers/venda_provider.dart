import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/db_helper.dart';
import '../models/venda.dart';
import '../models/campanha.dart';

class VendaListNotifier extends StateNotifier<List<Venda>> {
  final DbHelper _dbHelper = DbHelper();
  final int campanhaId;

  VendaListNotifier(this.campanhaId) : super([]) {
    carregarVendas();
  }

  Future<void> carregarVendas() async {
    final List<Map<String, dynamic>> maps =
        await _dbHelper.getVendasByCampanha(campanhaId);
    state = maps.map((map) => Venda.fromMap(map)).toList();
  }

  /// Realiza uma nova venda aplicando todas as regras de negócio
  Future<void> adicionarVenda({
    required String nomeComprador,
    required String celular,
    required int quantidade,
    required String formaPagamento,
    String? observacao,
    required bool pago,
  }) async {
    // 1. Obter detalhes da campanha
    final campanhaMap = await _dbHelper.getCampanhaById(campanhaId);
    if (campanhaMap == null) {
      throw Exception('Campanha não encontrada.');
    }
    final campanha = Campanha.fromMap(campanhaMap);

    // Regra 5: Campanha encerrada não aceita novas vendas
    if (campanha.isEncerrada) {
      throw Exception('Esta campanha já está encerrada. Não é possível realizar novas vendas.');
    }

    // 2. Calcular cotas vendidas atualmente para esta campanha
    final totalCotasVendidas =
        await _dbHelper.getSumQuantidadeCotasByCampanha(campanhaId);

    // Regra 3: Não permitir vender mais cotas do que o total da campanha
    if (totalCotasVendidas + quantidade > campanha.totalCotas) {
      final cotasDisponiveis = campanha.totalCotas - totalCotasVendidas;
      throw Exception(
        'Limite de cotas excedido! '
        'Esta campanha possui apenas $cotasDisponiveis cotas disponíveis (Total: ${campanha.totalCotas}, Vendidas: $totalCotasVendidas).',
      );
    }

    // Regra 1: Blocos são atribuídos automaticamente em ordem crescente
    final blocoInicio = totalCotasVendidas + 1;

    // Regra 4: Valor total = quantidade * precoPorCota (calculado automaticamente)
    final valorTotal = quantidade * campanha.precoPorCota;

    final qtdPix = (pago && formaPagamento == 'pix') ? quantidade : 0;
    final qtdDinheiro = (pago && formaPagamento == 'dinheiro') ? quantidade : 0;
    final qtdCartao = (pago && formaPagamento == 'cartao') ? quantidade : 0;

    final agora = DateTime.now();
    final novaVenda = Venda(
      campanhaId: campanhaId,
      nomeComprador: nomeComprador,
      celular: celular,
      quantidade: quantidade,
      valorTotal: valorTotal,
      formaPagamento: formaPagamento,
      observacao: observacao,
      dataVenda: agora,
      blocoInicio: blocoInicio,
      qtdPix: qtdPix,
      qtdDinheiro: qtdDinheiro,
      qtdCartao: qtdCartao,
      updatedAt: agora,
    );

    await _dbHelper.insertVenda(novaVenda.toMap());
    await carregarVendas();
  }

  /// Atualiza uma venda existente
  Future<void> atualizarVenda(Venda venda) async {
    final campanhaMap = await _dbHelper.getCampanhaById(campanhaId);
    if (campanhaMap == null) throw Exception('Campanha não encontrada.');
    final campanha = Campanha.fromMap(campanhaMap);

    // Obter venda antiga para saber a diferença de quantidade
    final vendaAntigaMap = await _dbHelper.getVendaById(venda.id!);
    if (vendaAntigaMap != null) {
      final vendaAntiga = Venda.fromMap(vendaAntigaMap);
      final diferencaQtd = venda.quantidade - vendaAntiga.quantidade;

      if (diferencaQtd > 0) {
        final totalCotasVendidas =
            await _dbHelper.getSumQuantidadeCotasByCampanha(campanhaId);
        if (totalCotasVendidas + diferencaQtd > campanha.totalCotas) {
          throw Exception('Limite de cotas da campanha excedido com esta alteração.');
        }
      }
    }

    // Regra 4: Recalcular valor total caso a quantidade mude
    final valorTotal = venda.quantidade * campanha.precoPorCota;
    final vendaAtualizada = venda.copyWith(
      valorTotal: valorTotal,
      updatedAt: DateTime.now(),
    );

    await _dbHelper.updateVenda(vendaAtualizada.toMap());
    await carregarVendas();
  }

  /// Exclui uma venda
  Future<void> deletarVenda(int id) async {
    await _dbHelper.deleteVenda(id);
    await carregarVendas();
  }

  /// Marca uma venda como paga (Regra 2: Atualiza o dashboard em tempo real)
  Future<void> marcarComoPago(int vendaId) async {
    final vendaMap = await _dbHelper.getVendaById(vendaId);
    if (vendaMap != null) {
      final venda = Venda.fromMap(vendaMap);
      final pPendente = venda.qtdPendente;
      int novoPix = venda.qtdPix;
      int novoDinheiro = venda.qtdDinheiro;
      int novoCartao = venda.qtdCartao;
      
      if (venda.formaPagamento == 'pix') novoPix += pPendente;
      else if (venda.formaPagamento == 'dinheiro') novoDinheiro += pPendente;
      else if (venda.formaPagamento == 'cartao') novoCartao += pPendente;
      else novoDinheiro += pPendente;

      final vendaAtualizada = venda.copyWith(
        qtdPix: novoPix,
        qtdDinheiro: novoDinheiro,
        qtdCartao: novoCartao,
        updatedAt: DateTime.now(),
      );
      await _dbHelper.updateVenda(vendaAtualizada.toMap());
      await carregarVendas();
    }
  }

  /// Realiza o acerto de contas de um Vendedor (Total ou Parcial)
  Future<void> prestarContas(int vendaId, int quantidadeAcertada, String formaPagamento) async {
    final campanhaMap = await _dbHelper.getCampanhaById(campanhaId);
    if (campanhaMap == null) throw Exception('Campanha não encontrada.');

    final vendaMap = await _dbHelper.getVendaById(vendaId);
    if (vendaMap == null) throw Exception('Registro não encontrado.');
    final vendaOriginal = Venda.fromMap(vendaMap);

    if (vendaOriginal.isFullyPaid) {
      throw Exception('Este lote já está pago/acertado.');
    }

    if (quantidadeAcertada <= 0 || quantidadeAcertada > vendaOriginal.qtdPendente) {
      throw Exception('Quantidade inválida para prestar contas. Restam ${vendaOriginal.qtdPendente} rifas pendentes.');
    }

    int novoPix = vendaOriginal.qtdPix;
    int novoDinheiro = vendaOriginal.qtdDinheiro;
    int novoCartao = vendaOriginal.qtdCartao;

    if (formaPagamento == 'pix') novoPix += quantidadeAcertada;
    else if (formaPagamento == 'dinheiro') novoDinheiro += quantidadeAcertada;
    else if (formaPagamento == 'cartao') novoCartao += quantidadeAcertada;
    else novoDinheiro += quantidadeAcertada; // fallback

    final agora = DateTime.now();
    final vendaAtualizada = vendaOriginal.copyWith(
      qtdPix: novoPix,
      qtdDinheiro: novoDinheiro,
      qtdCartao: novoCartao,
      formaPagamento: formaPagamento, // guarda o último pagamento
      dataVenda: agora,
      updatedAt: agora,
    );

    await _dbHelper.updateVenda(vendaAtualizada.toMap());
    await carregarVendas();
  }
}

// O provider de Vendas por campanha
final vendasByCampanhaProvider = StateNotifierProvider.family<
    VendaListNotifier, List<Venda>, int>((ref, campanhaId) {
  return VendaListNotifier(campanhaId);
});
