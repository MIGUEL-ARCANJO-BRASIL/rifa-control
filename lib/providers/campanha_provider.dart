import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/db_helper.dart';
import '../models/campanha.dart';

class CampanhaListNotifier extends StateNotifier<List<Campanha>> {
  final DbHelper _dbHelper = DbHelper();

  CampanhaListNotifier() : super([]) {
    carregarCampanhas();
  }

  Future<void> carregarCampanhas() async {
    final List<Map<String, dynamic>> maps = await _dbHelper.getCampanhas();
    state = maps.map((map) => Campanha.fromMap(map)).toList();
  }

  Future<int> adicionarCampanha({
    required String nome,
    String? descricao,
    required double precoPorCota,
    required int totalCotas,
  }) async {
    final novaCampanha = Campanha(
      nome: nome,
      descricao: descricao,
      precoPorCota: precoPorCota,
      totalCotas: totalCotas,
      dataCriacao: DateTime.now(),
      status: 'ativa',
    );

    final idInserted = await _dbHelper.insertCampanha(novaCampanha.toMap());
    await carregarCampanhas();
    return idInserted;
  }

  Future<void> atualizarCampanha(Campanha campanha) async {
    await _dbHelper.updateCampanha(campanha.toMap());
    await carregarCampanhas();
  }

  Future<void> deletarCampanha(int id) async {
    await _dbHelper.deleteCampanha(id);
    await carregarCampanhas();
  }

  Future<void> encerrarCampanha(int id) async {
    final campanhaMap = await _dbHelper.getCampanhaById(id);
    if (campanhaMap != null) {
      final campanha = Campanha.fromMap(campanhaMap);
      final campanhaAtualizada = campanha.copyWith(
        status: 'encerrada',
        dataEncerramento: DateTime.now(),
      );
      await _dbHelper.updateCampanha(campanhaAtualizada.toMap());
      await carregarCampanhas();
    }
  }
}

// Providers
final campanhaListProvider =
    StateNotifierProvider<CampanhaListNotifier, List<Campanha>>((ref) {
  return CampanhaListNotifier();
});

final singleCampanhaProvider =
    FutureProvider.family<Campanha?, int>((ref, id) async {
  final dbHelper = DbHelper();
  final map = await dbHelper.getCampanhaById(id);
  if (map != null) {
    return Campanha.fromMap(map);
  }
  return null;
});
