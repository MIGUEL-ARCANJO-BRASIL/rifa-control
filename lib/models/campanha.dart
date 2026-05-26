class Campanha {
  final int? id;
  final String nome;
  final String? descricao;
  final double precoPorCota;
  final int totalCotas;
  final DateTime dataCriacao;
  final DateTime? dataEncerramento;
  final String status; // 'ativa' | 'encerrada'

  Campanha({
    this.id,
    required this.nome,
    this.descricao,
    required this.precoPorCota,
    required this.totalCotas,
    required this.dataCriacao,
    this.dataEncerramento,
    this.status = 'ativa',
  });

  bool get isAtiva => status == 'ativa';
  bool get isEncerrada => status == 'encerrada';

  Campanha copyWith({
    int? id,
    String? nome,
    String? descricao,
    double? precoPorCota,
    int? totalCotas,
    DateTime? dataCriacao,
    DateTime? dataEncerramento,
    String? status,
  }) {
    return Campanha(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      descricao: descricao ?? this.descricao,
      precoPorCota: precoPorCota ?? this.precoPorCota,
      totalCotas: totalCotas ?? this.totalCotas,
      dataCriacao: dataCriacao ?? this.dataCriacao,
      dataEncerramento: dataEncerramento ?? this.dataEncerramento,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nome': nome,
      'descricao': descricao,
      'precoPorCota': precoPorCota,
      'totalCotas': totalCotas,
      'dataCriacao': dataCriacao.toIso8601String(),
      'dataEncerramento': dataEncerramento?.toIso8601String(),
      'status': status,
    };
  }

  factory Campanha.fromMap(Map<String, dynamic> map) {
    return Campanha(
      id: map['id'] as int?,
      nome: map['nome'] as String,
      descricao: map['descricao'] as String?,
      precoPorCota: (map['precoPorCota'] as num).toDouble(),
      totalCotas: map['totalCotas'] as int,
      dataCriacao: DateTime.parse(map['dataCriacao'] as String),
      dataEncerramento: map['dataEncerramento'] != null
          ? DateTime.parse(map['dataEncerramento'] as String)
          : null,
      status: map['status'] as String,
    );
  }
}
