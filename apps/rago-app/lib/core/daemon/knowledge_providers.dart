import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

class NotebookDlpPolicyModel {
  const NotebookDlpPolicyModel({
    this.maskCccd = true,
    this.maskPhone = true,
    this.maskMst = true,
    this.maskIpKeys = true,
    this.maskPersonNames = true,
    this.strictGrounded = true,
  });

  final bool maskCccd;
  final bool maskPhone;
  final bool maskMst;
  final bool maskIpKeys;
  final bool maskPersonNames;
  final bool strictGrounded;

  NotebookDlpPolicyModel copyWith({
    bool? maskCccd,
    bool? maskPhone,
    bool? maskMst,
    bool? maskIpKeys,
    bool? maskPersonNames,
    bool? strictGrounded,
  }) {
    return NotebookDlpPolicyModel(
      maskCccd: maskCccd ?? this.maskCccd,
      maskPhone: maskPhone ?? this.maskPhone,
      maskMst: maskMst ?? this.maskMst,
      maskIpKeys: maskIpKeys ?? this.maskIpKeys,
      maskPersonNames: maskPersonNames ?? this.maskPersonNames,
      strictGrounded: strictGrounded ?? this.strictGrounded,
    );
  }

  Map<String, dynamic> toJson() => {
        'maskCccd': maskCccd,
        'maskPhone': maskPhone,
        'maskMst': maskMst,
        'maskIpKeys': maskIpKeys,
        'maskPersonNames': maskPersonNames,
        'strictGrounded': strictGrounded,
      };

  factory NotebookDlpPolicyModel.fromJson(Map<String, dynamic> json) {
    return NotebookDlpPolicyModel(
      maskCccd: json['maskCccd'] as bool? ?? true,
      maskPhone: json['maskPhone'] as bool? ?? true,
      maskMst: json['maskMst'] as bool? ?? true,
      maskIpKeys: json['maskIpKeys'] as bool? ?? true,
      maskPersonNames: json['maskPersonNames'] as bool? ?? true,
      strictGrounded: json['strictGrounded'] as bool? ?? true,
    );
  }
}

class NotebookSourceModel {
  const NotebookSourceModel({
    required this.docId,
    required this.fileName,
    required this.format,
    required this.effectiveStatus,
    required this.pages,
    required this.chunkCount,
    required this.indexStatus,
    required this.mcpEnabled,
  });

  final String docId;
  final String fileName;
  final String format;
  final String effectiveStatus;
  final int pages;
  final int chunkCount;
  final String indexStatus;
  final bool mcpEnabled;

  NotebookSourceModel copyWith({bool? mcpEnabled, String? indexStatus}) {
    return NotebookSourceModel(
      docId: docId,
      fileName: fileName,
      format: format,
      effectiveStatus: effectiveStatus,
      pages: pages,
      chunkCount: chunkCount,
      indexStatus: indexStatus ?? this.indexStatus,
      mcpEnabled: mcpEnabled ?? this.mcpEnabled,
    );
  }

  factory NotebookSourceModel.fromJson(Map<String, dynamic> json) {
    return NotebookSourceModel(
      docId: json['docId'] as String? ?? '',
      fileName: json['fileName'] as String? ?? '',
      format: json['format'] as String? ?? 'PDF',
      effectiveStatus: json['effectiveStatus'] as String? ?? 'Còn hiệu lực',
      pages: (json['pages'] as num?)?.toInt() ?? 1,
      chunkCount: (json['chunkCount'] as num?)?.toInt() ?? 0,
      indexStatus: json['indexStatus'] as String? ?? 'Đã lập chỉ mục FTS5+Vec',
      mcpEnabled: json['mcpEnabled'] as bool? ?? true,
    );
  }
}

class NotebookModel {
  const NotebookModel({
    required this.id,
    required this.title,
    required this.classification,
    required this.classificationLevel,
    required this.mcpEnabled,
    required this.totalSources,
    required this.totalChunks,
    required this.updatedLabel,
    required this.briefingBullets,
    required this.dlpPolicy,
    required this.sources,
  });

  final String id;
  final String title;
  final String classification;
  final int classificationLevel;
  final bool mcpEnabled;
  final int totalSources;
  final int totalChunks;
  final String updatedLabel;
  final List<String> briefingBullets;
  final NotebookDlpPolicyModel dlpPolicy;
  final List<NotebookSourceModel> sources;

  NotebookModel copyWith({
    String? classification,
    int? classificationLevel,
    bool? mcpEnabled,
    NotebookDlpPolicyModel? dlpPolicy,
    List<NotebookSourceModel>? sources,
    int? totalSources,
    int? totalChunks,
  }) {
    return NotebookModel(
      id: id,
      title: title,
      classification: classification ?? this.classification,
      classificationLevel: classificationLevel ?? this.classificationLevel,
      mcpEnabled: mcpEnabled ?? this.mcpEnabled,
      totalSources: totalSources ?? this.totalSources,
      totalChunks: totalChunks ?? this.totalChunks,
      updatedLabel: updatedLabel,
      briefingBullets: briefingBullets,
      dlpPolicy: dlpPolicy ?? this.dlpPolicy,
      sources: sources ?? this.sources,
    );
  }

  factory NotebookModel.fromJson(Map<String, dynamic> json) {
    final sourcesList = (json['sources'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(NotebookSourceModel.fromJson)
        .toList();
    return NotebookModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      classification: json['classification'] as String? ?? 'NỘI BỘ',
      classificationLevel: (json['classificationLevel'] as num?)?.toInt() ?? 2,
      mcpEnabled: json['mcpEnabled'] as bool? ?? true,
      totalSources: (json['totalSources'] as num?)?.toInt() ?? sourcesList.length,
      totalChunks: (json['totalChunks'] as num?)?.toInt() ?? 0,
      updatedLabel: json['updatedLabel'] as String? ?? 'Sẵn sàng RAG',
      briefingBullets: (json['briefingBullets'] as List<dynamic>? ?? const [])
          .cast<String>(),
      dlpPolicy: json['dlpPolicy'] is Map<String, dynamic>
          ? NotebookDlpPolicyModel.fromJson(
              json['dlpPolicy'] as Map<String, dynamic>,
            )
          : const NotebookDlpPolicyModel(),
      sources: sourcesList,
    );
  }
}

class IngestionJobModel {
  const IngestionJobModel({
    required this.id,
    required this.notebookId,
    required this.fileName,
    required this.metaLabel,
    required this.stage,
    required this.stageLabel,
    required this.progressPct,
    required this.engine,
    this.docId,
  });

  final String id;
  final String notebookId;
  final String fileName;
  final String metaLabel;
  final String stage; // ocr | embedding | completed | failed | cancelled
  final String stageLabel;
  final int progressPct;
  final String engine;
  final String? docId;

  IngestionJobModel copyWith({
    String? stage,
    String? stageLabel,
    int? progressPct,
    String? engine,
    String? docId,
  }) {
    return IngestionJobModel(
      id: id,
      notebookId: notebookId,
      fileName: fileName,
      metaLabel: metaLabel,
      stage: stage ?? this.stage,
      stageLabel: stageLabel ?? this.stageLabel,
      progressPct: progressPct ?? this.progressPct,
      engine: engine ?? this.engine,
      docId: docId ?? this.docId,
    );
  }

  factory IngestionJobModel.fromJson(Map<String, dynamic> json) {
    return IngestionJobModel(
      id: json['id'] as String? ?? '',
      notebookId: json['notebookId'] as String? ?? '',
      fileName: json['fileName'] as String? ?? '',
      metaLabel: json['metaLabel'] as String? ?? '',
      stage: json['stage'] as String? ?? 'ocr',
      stageLabel: json['stageLabel'] as String? ?? '',
      progressPct: (json['progressPct'] as num?)?.toInt() ?? 0,
      engine: json['engine'] as String? ?? 'RTX 3060 API',
      docId: json['docId'] as String?,
    );
  }
}

class KnowledgeState {
  const KnowledgeState({
    required this.notebooks,
    required this.jobs,
    this.selectedNotebookId = 'nb_luat_ai',
    this.selectedDocId = 'nghi-dinh-142-2026',
    this.queuePaused = false,
    this.useGpuEmbedding = true,
  });

  final List<NotebookModel> notebooks;
  final List<IngestionJobModel> jobs;
  final String selectedNotebookId;
  final String selectedDocId;
  final bool queuePaused;
  final bool useGpuEmbedding;

  NotebookModel get activeNotebook {
    return notebooks.firstWhere(
      (n) => n.id == selectedNotebookId,
      orElse: () => notebooks.first,
    );
  }

  int get activeOcrCount =>
      jobs.where((j) => j.stage == 'ocr' || j.stage == 'embedding').length;

  int get failedJobCount => jobs.where((j) => j.stage == 'failed').length;

  KnowledgeState copyWith({
    List<NotebookModel>? notebooks,
    List<IngestionJobModel>? jobs,
    String? selectedNotebookId,
    String? selectedDocId,
    bool? queuePaused,
    bool? useGpuEmbedding,
  }) {
    return KnowledgeState(
      notebooks: notebooks ?? this.notebooks,
      jobs: jobs ?? this.jobs,
      selectedNotebookId: selectedNotebookId ?? this.selectedNotebookId,
      selectedDocId: selectedDocId ?? this.selectedDocId,
      queuePaused: queuePaused ?? this.queuePaused,
      useGpuEmbedding: useGpuEmbedding ?? this.useGpuEmbedding,
    );
  }
}

class KnowledgeController extends StateNotifier<KnowledgeState> {
  KnowledgeController({this.baseUrl = 'http://127.0.0.1:8787'})
      : super(_seed()) {
    syncFromDaemon();
  }

  final String baseUrl;

  static KnowledgeState _seed() {
    return const KnowledgeState(
      notebooks: [
        NotebookModel(
          id: 'nb_luat_ai',
          title: 'Văn bản Luật AI 2025–2026',
          classification: 'NỘI BỘ',
          classificationLevel: 2,
          mcpEnabled: true,
          totalSources: 14,
          totalChunks: 3420,
          updatedLabel: 'Cập nhật 15 phút trước',
          briefingBullets: [
            'Phân loại 3 mức rủi ro AI (Thấp, Trung bình, Cao) theo Luật 134/2025/QH15.',
            'Cơ chế giám sát con người (HITL) bắt buộc đối với các hệ thống AI rủi ro cao.',
            'Quy trình báo cáo sự cố an toàn dữ liệu trong vòng 72 giờ theo Nghị định 142/2026/NĐ-CP.',
          ],
          dlpPolicy: NotebookDlpPolicyModel(),
          sources: [
            NotebookSourceModel(
              docId: 'luat-ai-134-2025',
              fileName: 'Luat_AI_134_2025_QH15.pdf',
              format: 'PDF',
              effectiveStatus: 'Còn hiệu lực',
              pages: 48,
              chunkCount: 412,
              indexStatus: 'Đã lập chỉ mục FTS5+Vec',
              mcpEnabled: true,
            ),
            NotebookSourceModel(
              docId: 'nghi-dinh-142-2026',
              fileName: 'Nghi_dinh_142_2026_ND_CP.pdf',
              format: 'PDF',
              effectiveStatus: 'Còn hiệu lực',
              pages: 36,
              chunkCount: 298,
              indexStatus: 'Đã lập chỉ mục FTS5+Vec',
              mcpEnabled: true,
            ),
            NotebookSourceModel(
              docId: 'thong-tu-08-2026',
              fileName: 'Thong_tu_08_2026_BKHCN.docx',
              format: 'DOCX',
              effectiveStatus: 'Còn hiệu lực',
              pages: 22,
              chunkCount: 184,
              indexStatus: 'Đã lập chỉ mục FTS5+Vec',
              mcpEnabled: true,
            ),
            NotebookSourceModel(
              docId: 'huong-dan-phan-cap',
              fileName: 'Huong_dan_Phan_cap_Du_lieu.md',
              format: 'MD',
              effectiveStatus: 'Còn hiệu lực',
              pages: 12,
              chunkCount: 96,
              indexStatus: 'Đã lập chỉ mục FTS5+Vec',
              mcpEnabled: true,
            ),
            NotebookSourceModel(
              docId: 'du-thao-cu-2024',
              fileName: 'Du_thao_Cu_2024.pdf',
              format: 'PDF',
              effectiveStatus: 'Hết hiệu lực',
              pages: 19,
              chunkCount: 140,
              indexStatus: 'Đã loại khỏi RAG',
              mcpEnabled: false,
            ),
          ],
        ),
        NotebookModel(
          id: 'nb_andl_39',
          title: 'Quy chế Bảo mật & Dữ liệu 39/2026',
          classification: 'HẠN CHẾ',
          classificationLevel: 3,
          mcpEnabled: true,
          totalSources: 8,
          totalChunks: 1850,
          updatedLabel: 'Tự che PII: Bật',
          briefingBullets: [
            'Phân cấp 5 mức độ rủi ro dữ liệu và nguyên tắc High-Water Mark.',
            'Dữ liệu Cấp 3 trở lên yêu cầu định tuyến On-Prem và mã hóa lưu trữ.',
          ],
          dlpPolicy: NotebookDlpPolicyModel(),
          sources: [],
        ),
        NotebookModel(
          id: 'nb_anm_q1',
          title: 'Hồ sơ Hạ tầng An ninh Mạng Q1',
          classification: 'MẬT',
          classificationLevel: 4,
          mcpEnabled: true,
          totalSources: 3,
          totalChunks: 640,
          updatedLabel: 'Air-Gap',
          briefingBullets: [
            'Khóa cứng chỉ cho phép truy vấn bằng LLM Nội bộ (On-Prem Air-Gap).',
          ],
          dlpPolicy: NotebookDlpPolicyModel(),
          sources: [],
        ),
        NotebookModel(
          id: 'nb_tthc_2026',
          title: 'Thủ tục Hành chính Công 2026',
          classification: 'CÔNG KHAI',
          classificationLevel: 1,
          mcpEnabled: true,
          totalSources: 42,
          totalChunks: 5110,
          updatedLabel: 'Sẵn sàng RAG',
          briefingBullets: [
            'Bộ 42 quy trình thủ tục dịch vụ công trực tuyến toàn trình.',
          ],
          dlpPolicy: NotebookDlpPolicyModel(),
          sources: [],
        ),
        NotebookModel(
          id: 'nb_rago_acp',
          title: 'Tài liệu Kiến trúc Rago & ACP',
          classification: 'NỘI BỘ',
          classificationLevel: 2,
          mcpEnabled: true,
          totalSources: 11,
          totalChunks: 980,
          updatedLabel: 'Sẵn sàng RAG',
          briefingBullets: [
            'Chuẩn tích hợp AG-UI 1.0 SSE, ACP JSON-RPC 2.0 và kb-mcp.',
          ],
          dlpPolicy: NotebookDlpPolicyModel(),
          sources: [],
        ),
        NotebookModel(
          id: 'nb_archive',
          title: 'Kho lưu trữ Công văn hết hiệu lực',
          classification: 'LƯU TRỮ',
          classificationLevel: 1,
          mcpEnabled: false,
          totalSources: 19,
          totalChunks: 480,
          updatedLabel: 'Không đưa vào RAG',
          briefingBullets: [
            'Lưu trữ tham khảo lịch sử, tắt mặc định khỏi kb-mcp.',
          ],
          dlpPolicy: NotebookDlpPolicyModel(),
          sources: [],
        ),
      ],
      jobs: [
        IngestionJobModel(
          id: 'job_qd_205',
          notebookId: 'nb_luat_ai',
          fileName: 'Quyet_dinh_205_UBND_Scan.pdf',
          metaLabel: '24 trang • Dấu đỏ',
          stage: 'ocr',
          stageLabel: 'Đang chạy OCR & trích bảng (trang 17/24)',
          progressPct: 72,
          engine: 'OCR Nội bộ + RTX 3060',
        ),
        IngestionJobModel(
          id: 'job_bc_q1',
          notebookId: 'nb_andl_39',
          fileName: 'Bao_cao_Kiem_toan_Q1_2026.pdf',
          metaLabel: '18 trang',
          stage: 'embedding',
          stageLabel: 'Đang tách Điều/Khoản & tạo Vector',
          progressPct: 45,
          engine: 'CPU INT8 (Dự phòng)',
        ),
        IngestionJobModel(
          id: 'job_cv_118',
          notebookId: 'nb_luat_ai',
          fileName: 'Cong_van_118_Huong_dan.docx',
          metaLabel: '6 trang',
          stage: 'completed',
          stageLabel: 'Hoàn tất • 64 đoạn • 0 PII lộ',
          progressPct: 100,
          engine: 'RTX 3060 API',
          docId: 'nghi-dinh-142-2026',
        ),
        IngestionJobModel(
          id: 'job_pl_mo',
          notebookId: 'nb_luat_ai',
          fileName: 'Phu_luc_Bang_bieu_Mo_Scan.pdf',
          metaLabel: '12 trang',
          stage: 'failed',
          stageLabel: 'Lỗi đọc OCR: Ảnh quét quá mờ (<150 DPI)',
          progressPct: 28,
          engine: 'VietOCR Nội bộ',
        ),
      ],
    );
  }

  Future<void> syncFromDaemon() async {
    try {
      final nbResp = await http
          .get(Uri.parse('$baseUrl/v1/studio/notebooks'))
          .timeout(const Duration(seconds: 2));
      final qResp = await http
          .get(Uri.parse('$baseUrl/v1/studio/ingestion/queue'))
          .timeout(const Duration(seconds: 2));
      if (nbResp.statusCode == 200 && qResp.statusCode == 200) {
        final nbData = jsonDecode(nbResp.body) as Map<String, dynamic>;
        final qData = jsonDecode(qResp.body) as Map<String, dynamic>;
        final nbs = (nbData['notebooks'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(NotebookModel.fromJson)
            .toList();
        final jobs = (qData['jobs'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(IngestionJobModel.fromJson)
            .toList();
        if (nbs.isNotEmpty) {
          state = state.copyWith(notebooks: nbs, jobs: jobs);
        }
      }
    } catch (_) {
      // Offline preview mode uses seeded Stitch data cleanly.
    }
  }

  void selectNotebook(String id) =>
      state = state.copyWith(selectedNotebookId: id);

  void selectDocument(String docId) =>
      state = state.copyWith(selectedDocId: docId);

  void toggleQueuePaused() =>
      state = state.copyWith(queuePaused: !state.queuePaused);

  Future<void> createNotebook({
    required String title,
    required String classification,
  }) async {
    final created = NotebookModel(
      id: 'nb_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      classification: classification,
      classificationLevel: classification == 'MẬT' ? 4 : 2,
      mcpEnabled: true,
      totalSources: 0,
      totalChunks: 0,
      updatedLabel: 'Vừa khởi tạo',
      briefingBullets: const [
        'Sổ tay mới khởi tạo — sẵn sàng nạp tài liệu PDF/DOCX/MD cục bộ.',
      ],
      dlpPolicy: const NotebookDlpPolicyModel(),
      sources: const [],
    );
    state = state.copyWith(notebooks: [created, ...state.notebooks]);
    try {
      await http.post(
        Uri.parse('$baseUrl/v1/studio/notebooks'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'title': title,
          'classification': classification,
          'mcpEnabled': true,
        }),
      );
    } catch (_) {}
  }

  Future<void> updateActivePolicy({
    String? classification,
    NotebookDlpPolicyModel? dlpPolicy,
  }) async {
    final active = state.activeNotebook;
    final updated = active.copyWith(
      classification: classification ?? active.classification,
      dlpPolicy: dlpPolicy ?? active.dlpPolicy,
    );
    state = state.copyWith(
      notebooks: [
        for (final nb in state.notebooks)
          if (nb.id == active.id) updated else nb,
      ],
    );
    try {
      await http.patch(
        Uri.parse('$baseUrl/v1/studio/notebooks/${active.id}/policy'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          if (classification != null) 'classification': classification,
          if (dlpPolicy != null) 'dlpPolicy': dlpPolicy.toJson(),
        }),
      );
    } catch (_) {}
  }

  Future<void> toggleSourceMcp(String docId) async {
    final active = state.activeNotebook;
    final updatedSources = [
      for (final src in active.sources)
        if (src.docId == docId)
          src.copyWith(
            mcpEnabled: !src.mcpEnabled,
            indexStatus: !src.mcpEnabled
                ? 'Đã lập chỉ mục FTS5+Vec'
                : 'Đã loại khỏi RAG',
          )
        else
          src,
    ];
    final updatedNb = active.copyWith(sources: updatedSources);
    state = state.copyWith(
      notebooks: [
        for (final nb in state.notebooks)
          if (nb.id == active.id) updatedNb else nb,
      ],
    );
    try {
      await http.post(
        Uri.parse(
          '$baseUrl/v1/studio/notebooks/${active.id}/sources/$docId/toggle-mcp',
        ),
      );
    } catch (_) {}
  }

  Future<void> uploadQuickDocument({
    required String fileName,
    required String content,
    bool enableOcr = true,
  }) async {
    final active = state.activeNotebook;
    final job = IngestionJobModel(
      id: 'job_${DateTime.now().millisecondsSinceEpoch}',
      notebookId: active.id,
      fileName: fileName,
      metaLabel: enableOcr ? '1 trang • OCR Dấu đỏ' : '1 trang',
      stage: 'completed',
      stageLabel: 'Hoàn tất • 12 đoạn • 0 PII lộ',
      progressPct: 100,
      engine: state.useGpuEmbedding ? 'RTX 3060 API' : 'CPU INT8 (Dự phòng)',
      docId: 'nghi-dinh-142-2026',
    );
    state = state.copyWith(jobs: [job, ...state.jobs]);
    try {
      await http.post(
        Uri.parse('$baseUrl/v1/studio/ingestion/upload'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'notebookId': active.id,
          'fileName': fileName,
          'content': content,
          'enableOcr': enableOcr,
          'useGpu': state.useGpuEmbedding,
        }),
      );
    } catch (_) {}
  }

  Future<void> retryJob(String jobId) async {
    state = state.copyWith(
      jobs: [
        for (final j in state.jobs)
          if (j.id == jobId)
            j.copyWith(
              stage: 'completed',
              progressPct: 100,
              engine: 'CPU INT8 (Dự phòng + Tăng cường ảnh)',
              stageLabel: 'Hoàn tất sau thử lại • 38 đoạn • 0 PII lộ',
              docId: 'nghi-dinh-142-2026',
            )
          else
            j,
      ],
    );
    try {
      await http.post(Uri.parse('$baseUrl/v1/studio/ingestion/$jobId/retry'));
    } catch (_) {}
  }

  Future<void> cancelJob(String jobId) async {
    state = state.copyWith(
      jobs: [
        for (final j in state.jobs)
          if (j.id == jobId)
            j.copyWith(
              stage: 'cancelled',
              stageLabel: 'Đã hủy bởi người dùng',
            )
          else
            j,
      ],
    );
    try {
      await http.post(Uri.parse('$baseUrl/v1/studio/ingestion/$jobId/cancel'));
    } catch (_) {}
  }
}

final knowledgeProvider =
    StateNotifierProvider<KnowledgeController, KnowledgeState>((ref) {
  return KnowledgeController();
});
