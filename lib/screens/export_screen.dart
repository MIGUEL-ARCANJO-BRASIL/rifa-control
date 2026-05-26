import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path/path.dart' as p;
import 'dart:io';
import '../models/campanha.dart';
import '../models/venda.dart';
import '../providers/campanha_provider.dart';
import '../providers/venda_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class ExportScreen extends ConsumerStatefulWidget {
  final int campanhaId;

  const ExportScreen({super.key, required this.campanhaId});

  @override
  ConsumerState<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends ConsumerState<ExportScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isExporting = false;
  Campanha? _campanha;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _carregarCampanha();
  }

  Future<void> _carregarCampanha() async {
    final campanhaVal = await ref.read(singleCampanhaProvider(widget.campanhaId).future);
    setState(() {
      _campanha = campanhaVal;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Lógica offline de geração de Planilha Excel multi-abas e compartilhamento
  Future<void> _exportarPlanilha(List<Venda> vendas) async {
    if (_campanha == null) return;

    setState(() {
      _isExporting = true;
    });

    try {
      // 1. Instanciar o Excel
      final excel = Excel.createExcel();
      
      // Renomear a aba inicial padrão
      excel.rename('Sheet1', 'Resumo');
      
      final Sheet sheetResumo = excel['Resumo'];
      final Sheet sheetCompradores = excel['Vendedores'];
      final Sheet sheetPendencias = excel['Pendencias'];

      // Estilos
      final headerStyle = CellStyle(
        backgroundColorHex: ExcelColor.fromHexString('#0F172A'), // azulMarinhoProfundo
        fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
        bold: true,
        horizontalAlign: HorizontalAlign.Center,
      );

      final rowStyle = CellStyle(
        horizontalAlign: HorizontalAlign.Left,
      );
      
      final rowStyleDestaque = CellStyle(
        backgroundColorHex: ExcelColor.fromHexString('#F9F9FF'), // superficesClaras
        horizontalAlign: HorizontalAlign.Left,
      );

      // ==========================================
      // Aba 1: Resumo
      // ==========================================
      sheetResumo.setColumnWidth(0, 25.0);
      sheetResumo.setColumnWidth(1, 40.0);
      
      sheetResumo.appendRow([TextCellValue('METADADO'), TextCellValue('VALOR')]);
      sheetResumo.cell(CellIndex.indexByString("A1")).cellStyle = headerStyle;
      sheetResumo.cell(CellIndex.indexByString("B1")).cellStyle = headerStyle;

      sheetResumo.appendRow([TextCellValue('Nome da Campanha'), TextCellValue(_campanha!.nome)]);
      sheetResumo.appendRow([TextCellValue('Descrição'), TextCellValue(_campanha!.descricao ?? '')]);
      sheetResumo.appendRow([TextCellValue('Preço por Cota'), DoubleCellValue(_campanha!.precoPorCota)]);
      sheetResumo.appendRow([TextCellValue('Total de Cotas'), IntCellValue(_campanha!.totalCotas)]);
      
      final totalCotasVendidas = vendas.fold<int>(0, (sum, item) => sum + item.qtdPaga);
      sheetResumo.appendRow([TextCellValue('Cotas Vendidas'), IntCellValue(totalCotasVendidas)]);
      
      final valorArrecadado = vendas.fold<double>(0.0, (sum, item) => sum + (item.qtdPaga * _campanha!.precoPorCota));
      sheetResumo.appendRow([TextCellValue('Valor Arrecadado (R\$)'), DoubleCellValue(valorArrecadado)]);
      
      final valorPendente = vendas.fold<double>(0.0, (sum, item) => sum + (item.qtdPendente * _campanha!.precoPorCota));
      sheetResumo.appendRow([TextCellValue('Valor Pendente (R\$)'), DoubleCellValue(valorPendente)]);
      
      sheetResumo.appendRow([TextCellValue('Status da Campanha'), TextCellValue(_campanha!.status.toUpperCase())]);
      sheetResumo.appendRow([TextCellValue('Data de Geração'), TextCellValue(Formatters.formatDateTime(DateTime.now()))]);

      // Aplica estilo em todas as linhas do resumo
      for (int i = 1; i <= 9; i++) {
        sheetResumo.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: i)).cellStyle = rowStyleDestaque;
        sheetResumo.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: i)).cellStyle = rowStyle;
      }

      // ==========================================
      // Aba 2: Vendedores (Lista Geral)
      // ==========================================
      final colsCompradores = ['Vendedor', 'Celular', 'Qtd Total', 'Qtd Pix', 'Qtd Dinheiro', 'Qtd Cartão', 'Qtd Pendente', 'Valor Devido (R\$)', 'Status', 'Data da Venda'];
      sheetCompradores.appendRow(colsCompradores.map((c) => TextCellValue(c)).toList());
      
      // Larguras
      sheetCompradores.setColumnWidth(0, 30.0);
      sheetCompradores.setColumnWidth(1, 18.0);
      sheetCompradores.setColumnWidth(2, 12.0);
      sheetCompradores.setColumnWidth(3, 12.0);
      sheetCompradores.setColumnWidth(4, 12.0);
      sheetCompradores.setColumnWidth(5, 12.0);
      sheetCompradores.setColumnWidth(6, 12.0);
      sheetCompradores.setColumnWidth(7, 18.0);
      sheetCompradores.setColumnWidth(8, 15.0);
      sheetCompradores.setColumnWidth(9, 15.0);

      // Estilo Cabeçalho
      for (int i = 0; i < colsCompradores.length; i++) {
        sheetCompradores.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0)).cellStyle = headerStyle;
      }

      int rowIndex = 1;
      for (var venda in vendas) {
        sheetCompradores.appendRow([
          TextCellValue(venda.nomeComprador),
          TextCellValue(Formatters.formatPhone(venda.celular)),
          IntCellValue(venda.quantidade),
          IntCellValue(venda.qtdPix),
          IntCellValue(venda.qtdDinheiro),
          IntCellValue(venda.qtdCartao),
          IntCellValue(venda.qtdPendente),
          DoubleCellValue(venda.qtdPendente * _campanha!.precoPorCota),
          TextCellValue(venda.statusVenda.toUpperCase()),
          TextCellValue(Formatters.formatDate(venda.dataVenda)),
        ]);

        // Cores intercaladas (Zebrado) e destaque para status
        final currentStyle = (rowIndex % 2 == 0) ? rowStyle : rowStyleDestaque;
        for (int i = 0; i < colsCompradores.length; i++) {
          var cell = sheetCompradores.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: rowIndex));
          cell.cellStyle = currentStyle;
          
          // Destaque condicional no Status
          if (i == 8) {
            cell.cellStyle = CellStyle(
              backgroundColorHex: venda.isFullyPaid ? ExcelColor.fromHexString('#10B981') : (venda.qtdPaga > 0 ? ExcelColor.fromHexString('#3B82F6') : ExcelColor.fromHexString('#F59E0B')),
              fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
              bold: true,
              horizontalAlign: HorizontalAlign.Center,
            );
          }
        }
        rowIndex++;
      }

      // ==========================================
      // Aba 3: Pendências (Lista de Não Pagos)
      // ==========================================
      final colsPendencias = ['Vendedor Pendente', 'Celular', 'Qtd Pendente', 'Valor Devido (R\$)', 'Último Pgto', 'Data da Reserva', 'Observação'];
      sheetPendencias.appendRow(colsPendencias.map((c) => TextCellValue(c)).toList());

      // Larguras
      sheetPendencias.setColumnWidth(0, 30.0);
      sheetPendencias.setColumnWidth(1, 18.0);
      sheetPendencias.setColumnWidth(2, 12.0);
      sheetPendencias.setColumnWidth(3, 20.0);
      sheetPendencias.setColumnWidth(4, 18.0);
      sheetPendencias.setColumnWidth(5, 18.0);
      sheetPendencias.setColumnWidth(6, 15.0);
      sheetPendencias.setColumnWidth(7, 30.0);

      final pendenciasHeaderStyle = CellStyle(
        backgroundColorHex: ExcelColor.fromHexString('#F59E0B'), // alertaPendente
        fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
        bold: true,
        horizontalAlign: HorizontalAlign.Center,
      );

      for (int i = 0; i < colsPendencias.length; i++) {
        sheetPendencias.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0)).cellStyle = pendenciasHeaderStyle;
      }

      final pendentes = vendas.where((v) => v.qtdPendente > 0).toList();
      int pendRowIndex = 1;
      for (var venda in pendentes) {
        sheetPendencias.appendRow([
          TextCellValue(venda.nomeComprador),
          TextCellValue(Formatters.formatPhone(venda.celular)),
          IntCellValue(venda.qtdPendente),
          DoubleCellValue(venda.qtdPendente * _campanha!.precoPorCota),
          TextCellValue(venda.formaPagamento.toUpperCase()),
          TextCellValue(Formatters.formatDate(venda.dataVenda)),
          TextCellValue(venda.observacao ?? ''),
        ]);

        final currentStyle = (pendRowIndex % 2 == 0) ? rowStyle : rowStyleDestaque;
        for (int i = 0; i < colsPendencias.length; i++) {
          sheetPendencias.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: pendRowIndex)).cellStyle = currentStyle;
        }
        pendRowIndex++;
      }

      // 2. Codificar bytes da planilha
      final List<int>? fileBytes = excel.save();
      if (fileBytes == null) throw Exception('Falha ao gerar os bytes do Excel.');

      // 3. Salvar temporariamente no disco local
      final tempDir = await getTemporaryDirectory();
      // Substitui caracteres especiais no nome da campanha para segurança de arquivo
      final nomeCampanhaLimpo = _campanha!.nome.replaceAll(RegExp(r'[^\w\s]+'), '').replaceAll(' ', '_');
      final String filePath = p.join(tempDir.path, 'Rifa_${nomeCampanhaLimpo}_Planilha.xlsx');
      
      final file = File(filePath);
      await file.writeAsBytes(fileBytes, flush: true);

      // 4. Acionar o share_plus offline nativo
      await Share.shareXFiles(
        [XFile(filePath)],
        text: 'Olá! Segue a planilha consolidada de vendedores da campanha "${_campanha!.nome}". Gerado via RifaControl.',
      );

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao exportar planilha: ${e.toString()}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vendas = ref.watch(vendasByCampanhaProvider(widget.campanhaId));

    if (_campanha == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppTheme.douradoPremium)),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Exportar Planilha'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.douradoPremium,
          labelColor: AppTheme.azulMarinhoProfundo,
          unselectedLabelColor: AppTheme.cinzaSubtitulo,
          tabs: const [
            Tab(text: 'Resumo'),
            Tab(text: 'Vendedores'),
            Tab(text: 'Pendências'),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Preview do Conteúdo por Abas
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildPreviewResumo(vendas),
                  _buildPreviewCompradores(vendas),
                  _buildPreviewPendencias(vendas),
                ],
              ),
            ),

            // Painel Inferior de Exportação
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: AppTheme.brancoPuro,
                border: const Border(top: BorderSide(color: AppTheme.cinzaBorda, width: 0.8)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${vendas.length} vendedores registrados',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.azulMarinhoProfundo),
                        ),
                        Text(
                          '${vendas.where((v) => v.qtdPendente > 0).length} pagamentos pendentes',
                          style: const TextStyle(fontSize: 11, color: AppTheme.cinzaSubtitulo),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _isExporting ? null : () => _exportarPlanilha(vendas),
                      icon: _isExporting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: AppTheme.azulMarinhoProfundo, strokeWidth: 2),
                            )
                          : const Icon(Icons.share, size: 18, color: AppTheme.azulMarinhoProfundo),
                      label: Text(_isExporting ? 'EXPORTANDO...' : 'COMPARTILHAR .XLSX'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Aba 1: Preview Resumo
  Widget _buildPreviewResumo(List<Venda> vendas) {
    final totalCotasVendidas = vendas.fold<int>(0, (sum, item) => sum + item.qtdPaga);
    final valorArrecadado = vendas.fold<double>(0.0, (sum, item) => sum + (item.qtdPaga * _campanha!.precoPorCota));
    final valorPendente = vendas.fold<double>(0.0, (sum, item) => sum + (item.qtdPendente * _campanha!.precoPorCota));

    final List<Map<String, String>> dados = [
      {'key': 'Campanha', 'val': _campanha!.nome},
      {'key': 'Preço por Cota', 'val': Formatters.formatCurrency(_campanha!.precoPorCota)},
      {'key': 'Meta de Cotas', 'val': '${_campanha!.totalCotas} cotas'},
      {'key': 'Cotas Vendidas', 'val': '$totalCotasVendidas cotas'},
      {'key': 'Valor Arrecadado', 'val': Formatters.formatCurrency(valorArrecadado)},
      {'key': 'Valor Pendente', 'val': Formatters.formatCurrency(valorPendente)},
      {'key': 'Status', 'val': _campanha!.status.toUpperCase()},
    ];

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16.0),
      itemCount: dados.length,
      separatorBuilder: (context, idx) => const Divider(color: AppTheme.cinzaBorda, height: 1),
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                dados[index]['key']!,
                style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.cinzaSubtitulo, fontSize: 13),
              ),
              Flexible(
                child: Text(
                  dados[index]['val']!,
                  style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.azulMarinhoProfundo, fontSize: 13),
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Aba 2: Preview Vendedores
  Widget _buildPreviewCompradores(List<Venda> vendas) {
    if (vendas.isEmpty) {
      return _buildEmptyPreview('Nenhum vendedor registrado para pré-visualizar.');
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16.0),
      itemCount: vendas.length,
      itemBuilder: (context, index) {
        final venda = vendas[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8.0),
          child: ListTile(
            title: Text(venda.nomeComprador, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            subtitle: Text('Bloco: ${venda.blocoTexto} • Qtd: ${venda.quantidade}', style: const TextStyle(fontSize: 12)),
            trailing: Text(
              Formatters.formatCurrency(venda.qtdPaga * _campanha!.precoPorCota),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: venda.isFullyPaid ? AppTheme.sucessoPago : 
                       venda.qtdPaga > 0 ? Colors.blue : AppTheme.alertaPendente,
              ),
            ),
          ),
        );
      },
    );
  }

  // Aba 3: Preview Pendências
  Widget _buildPreviewPendencias(List<Venda> vendas) {
    final pendentes = vendas.where((v) => v.qtdPendente > 0).toList();
    if (pendentes.isEmpty) {
      return _buildEmptyPreview('Excelente! Zero pendências financeiras registradas.');
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16.0),
      itemCount: pendentes.length,
      itemBuilder: (context, index) {
        final venda = pendentes[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8.0),
          child: ListTile(
            title: Text(venda.nomeComprador, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            subtitle: Text('Contato: ${Formatters.formatPhone(venda.celular)}', style: const TextStyle(fontSize: 12)),
            trailing: Text(
              Formatters.formatCurrency(venda.qtdPendente * _campanha!.precoPorCota),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppTheme.alertaPendente,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyPreview(String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.playlist_add_check_outlined, size: 64, color: AppTheme.cinzaSubtitulo),
            const SizedBox(height: 12),
            Text(
              text,
              style: const TextStyle(color: AppTheme.cinzaSubtitulo, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
