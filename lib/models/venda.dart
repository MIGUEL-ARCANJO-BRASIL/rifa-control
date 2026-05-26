class Venda {
  final int? id;
  final int campanhaId;
  final String nomeComprador;
  final String celular;
  final int quantidade;
  final double valorTotal;
  final String formaPagamento; // 'pix' | 'dinheiro' | 'cartao' | 'pendente'
  final String? observacao;
  final DateTime dataVenda;
  final int blocoInicio;

  // Novas colunas para rastrear acertos parciais
  final int qtdPix;
  final int qtdDinheiro;
  final int qtdCartao;
  final DateTime updatedAt;

  Venda({
    this.id,
    required this.campanhaId,
    required this.nomeComprador,
    required this.celular,
    required this.quantidade,
    required this.valorTotal,
    required this.formaPagamento,
    this.observacao,
    required this.dataVenda,
    required this.blocoInicio,
    this.qtdPix = 0,
    this.qtdDinheiro = 0,
    this.qtdCartao = 0,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? dataVenda;

  // Getters computados
  int get qtdPaga => qtdPix + qtdDinheiro + qtdCartao;
  int get qtdPendente => quantidade - qtdPaga;
  bool get isFullyPaid => qtdPaga >= quantidade;
  bool get pago => isFullyPaid; // Retrocompatibilidade

  String get statusVenda {
    if (qtdPaga == 0) return 'pendente';
    if (qtdPaga >= quantidade) return 'pago';
    return 'parcial';
  }

  /// Formata de forma legível os blocos comprados. Ex: "#001 - #005"
  String get blocoTexto {
    final fim = blocoInicio + quantidade - 1;
    final startStr = blocoInicio.toString().padLeft(3, '0');
    if (quantidade <= 1) {
      return '#$startStr';
    } else {
      final endStr = fim.toString().padLeft(3, '0');
      return '#$startStr - #$endStr';
    }
  }

  Venda copyWith({
    int? id,
    int? campanhaId,
    String? nomeComprador,
    String? celular,
    int? quantidade,
    double? valorTotal,
    String? formaPagamento,
    String? observacao,
    DateTime? dataVenda,
    int? blocoInicio,
    int? qtdPix,
    int? qtdDinheiro,
    int? qtdCartao,
    DateTime? updatedAt,
  }) {
    return Venda(
      id: id ?? this.id,
      campanhaId: campanhaId ?? this.campanhaId,
      nomeComprador: nomeComprador ?? this.nomeComprador,
      celular: celular ?? this.celular,
      quantidade: quantidade ?? this.quantidade,
      valorTotal: valorTotal ?? this.valorTotal,
      formaPagamento: formaPagamento ?? this.formaPagamento,
      observacao: observacao ?? this.observacao,
      dataVenda: dataVenda ?? this.dataVenda,
      blocoInicio: blocoInicio ?? this.blocoInicio,
      qtdPix: qtdPix ?? this.qtdPix,
      qtdDinheiro: qtdDinheiro ?? this.qtdDinheiro,
      qtdCartao: qtdCartao ?? this.qtdCartao,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'campanhaId': campanhaId,
      'nomeComprador': nomeComprador,
      'celular': celular,
      'quantidade': quantidade,
      'valorTotal': valorTotal,
      'formaPagamento': formaPagamento,
      'observacao': observacao,
      'dataVenda': dataVenda.toIso8601String(),
      'pago': isFullyPaid
          ? 1
          : 0, // Grava para manter a estrutura anterior compatível
      'blocoInicio': blocoInicio,
      'qtdPix': qtdPix,
      'qtdDinheiro': qtdDinheiro,
      'qtdCartao': qtdCartao,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Venda.fromMap(Map<String, dynamic> map) {
    // Para casos legados onde a venda estava paga e não tinha qtdPix salva
    int parseQtdPix = map['qtdPix'] ?? 0;
    int parseQtdDinheiro = map['qtdDinheiro'] ?? 0;
    int parseQtdCartao = map['qtdCartao'] ?? 0;

    // Se o banco for legado (antes da versão 2) e o registro estava pago
    if (map['pago'] == 1 &&
        parseQtdPix == 0 &&
        parseQtdDinheiro == 0 &&
        parseQtdCartao == 0) {
      if (map['formaPagamento'] == 'pix')
        parseQtdPix = map['quantidade'] as int;
      else if (map['formaPagamento'] == 'dinheiro')
        parseQtdDinheiro = map['quantidade'] as int;
      else if (map['formaPagamento'] == 'cartao')
        parseQtdCartao = map['quantidade'] as int;
      else
        parseQtdDinheiro = map['quantidade'] as int; // fallback
    }

    return Venda(
      id: map['id'] as int?,
      campanhaId: map['campanhaId'] as int,
      nomeComprador: map['nomeComprador'] as String,
      celular: map['celular'] as String,
      quantidade: map['quantidade'] as int,
      valorTotal: (map['valorTotal'] as num).toDouble(),
      formaPagamento: map['formaPagamento'] as String,
      observacao: map['observacao'] as String?,
      dataVenda: DateTime.parse(map['dataVenda'] as String),
      blocoInicio: map['blocoInicio'] as int,
      qtdPix: parseQtdPix,
      qtdDinheiro: parseQtdDinheiro,
      qtdCartao: parseQtdCartao,
      updatedAt: map['updatedAt'] != null
          ? DateTime.parse(map['updatedAt'] as String)
          : null,
    );
  }
}
